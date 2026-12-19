import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:kgmusic/core/downloads/download_audio_container.dart';
import 'package:kgmusic/core/downloads/download_models.dart';

typedef TransferProgress = ({
  int bytes,
  int? total,
  String? etag,
  String identity,
});

typedef CompletedTransfer = ({int size, String extension, String digest});

class TransferCancelled implements Exception {
  const TransferCancelled();
}

class LinkUnavailable implements Exception {
  const LinkUnavailable();
}

class DownloadControl {
  bool _cancelled = false;
  void Function()? _abort;

  void check() {
    if (_cancelled) throw const TransferCancelled();
  }

  void attach(void Function()? abort) {
    check();
    _abort = abort;
  }

  void cancel() {
    _cancelled = true;
    _abort?.call();
  }
}

/// Native IO only; this client never receives the authenticated SDK's cookies.
class DownloadTransfer {
  const DownloadTransfer({this.allowLoopback = false});

  final bool allowLoopback;
  static const _timeout = Duration(seconds: 30);
  static const _maxBytes = 2 * 1024 * 1024 * 1024;
  static final _range = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$');
  static final _strongTag = RegExp(r'^"[^"\r\n]+"$');

  static final _legacyCdnSource = RegExp(
    r'^http://fs\.youthandroid2?\.kugou\.com(?=[/?#]|$)',
  );

  /// Only tracker-supplied URLs on these CDN hosts can be upgraded. Do not
  /// rewrite redirects or send a modified signed request target.
  static Uri? parseSource(String source) {
    if (!_legacyCdnSource.hasMatch(source)) return Uri.tryParse(source);
    final upgraded = 'https${source.substring(4)}';
    final uri = Uri.tryParse(upgraded);
    return uri?.toString() == upgraded ? uri : null;
  }

  Future<CompletedTransfer> receive({
    required Uri uri,
    required File part,
    required DownloadControl control,
    required TransferProgress? previous,
    required Future<void> Function(TransferProgress) progress,
  }) async {
    final client = HttpClient()
      ..autoUncompress = false
      ..connectionTimeout = _timeout;
    try {
      if (!_safe(uri)) {
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      await part.parent.create(recursive: true);
      final partial = await part.exists() ? await part.length() : 0;
      // Bytes past the durable checkpoint may belong to an interrupted
      // write. A checkpoint whose bytes are missing isn't usable either.
      final saved = previous;
      final checkpoint = saved?.bytes ?? 0;
      final canResume =
          checkpoint > 0 &&
          partial >= checkpoint &&
          saved?.etag != null &&
          _strongTag.hasMatch(saved!.etag!) &&
          (saved.total == null || checkpoint < saved.total!);
      return await _receive(
        client,
        uri: uri,
        part: part,
        saved: canResume ? saved : null,
        control: control,
        progress: progress,
      );
    } on TransferCancelled {
      rethrow;
    } on FileSystemException {
      throw const DownloadFailure(DownloadProblem.storage);
    } on SocketException {
      control.check();
      throw const DownloadFailure(DownloadProblem.network);
    } on TimeoutException {
      control.check();
      throw const DownloadFailure(DownloadProblem.network);
    } on HttpException {
      control.check();
      throw const DownloadFailure(DownloadProblem.network);
    } on HandshakeException {
      control.check();
      throw const DownloadFailure(DownloadProblem.network);
    } finally {
      client.close(force: true);
    }
  }

  Future<CompletedTransfer> _receive(
    HttpClient client, {
    required Uri uri,
    required File part,
    required TransferProgress? saved,
    required DownloadControl control,
    required Future<void> Function(TransferProgress) progress,
  }) async {
    var current = uri;
    var checkpoint = saved;
    for (var hop = 0; hop < 7; hop++) {
      control.check();
      if (!_safe(current)) {
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      // Validators are scoped to a selected representation of this exact
      // request target, including query. Redirect targets prove themselves.
      final identity = resourceIdentity(current);
      final matching = checkpoint?.identity == identity ? checkpoint : null;
      final start = matching?.bytes ?? 0;
      final request = await client.getUrl(current).timeout(_timeout);
      control.attach(() {
        request.abort(const TransferCancelled());
        client.close(force: true);
      });
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (start > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
        request.headers.set('if-range', matching!.etag!);
      }
      final response = await request.close().timeout(_timeout);
      control.check();
      final status = response.statusCode;
      if (const [301, 302, 303, 307, 308].contains(status)) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.listen(null).cancel();
        if (location == null) break;
        current = current.resolve(location);
        continue;
      }
      if (const [401, 403, 404, 410].contains(status)) {
        await response.listen(null).cancel();
        throw const LinkUnavailable();
      }
      final rawTag = response.headers.value(HttpHeaders.etagHeader);
      final etag = rawTag != null && _strongTag.hasMatch(rawTag)
          ? rawTag
          : null;
      final rawRange = response.headers.value(HttpHeaders.contentRangeHeader);
      final range = rawRange == null ? null : _range.firstMatch(rawRange);
      final rangeTotal = range == null ? null : int.tryParse(range[3]!);
      final hasValidRange =
          start > 0 &&
          status == HttpStatus.partialContent &&
          etag == matching!.etag &&
          range != null &&
          rangeTotal != null &&
          rangeTotal > start &&
          int.tryParse(range[1]!) == start &&
          int.tryParse(range[2]!) == rangeTotal - 1 &&
          (matching.total == null || matching.total == rangeTotal);
      if (start > 0 &&
          (status == HttpStatus.requestedRangeNotSatisfiable ||
              status == HttpStatus.partialContent && !hasValidRange)) {
        // A bad or stale partial is never promoted or appended to.
        await response.listen(null).cancel();
        checkpoint = null;
        continue;
      }
      if (status != HttpStatus.ok && !hasValidRange) {
        await response.listen(null).cancel();
        throw DownloadFailure(
          status == 429 || status >= 500
              ? DownloadProblem.network
              : DownloadProblem.invalidResponse,
        );
      }
      final encoding = response.headers.value(
        HttpHeaders.contentEncodingHeader,
      );
      if (encoding != null && encoding.toLowerCase() != 'identity') {
        await response.listen(null).cancel();
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      final bytes = response.contentLength;
      final total = hasValidRange
          ? rangeTotal
          : bytes >= 0
          ? bytes
          : null;
      if (total != null &&
          (total <= 0 ||
              total > _maxBytes ||
              hasValidRange && bytes >= 0 && bytes != total - start)) {
        await response.listen(null).cancel();
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      return _write(
        response,
        part,
        identity: identity,
        initialBytes: hasValidRange ? start : 0,
        total: total,
        etag: etag,
        control: control,
        progress: progress,
      );
    }
    throw const DownloadFailure(DownloadProblem.invalidResponse);
  }

  Future<CompletedTransfer> _write(
    HttpClientResponse response,
    File part, {
    required String identity,
    required int initialBytes,
    required int? total,
    required String? etag,
    required DownloadControl control,
    required Future<void> Function(TransferProgress) progress,
  }) async {
    var received = initialBytes;
    var checkpoint = received;
    final clock = Stopwatch()..start();
    TransferProgress snapshot() =>
        (bytes: received, total: total, etag: etag, identity: identity);
    final file = await part.open(
      mode: initialBytes == 0 ? FileMode.write : FileMode.append,
    );
    try {
      if (initialBytes > 0) {
        await file.truncate(initialBytes);
        await file.setPosition(initialBytes);
      }
      await file.flush();
      await progress(snapshot());
      await for (final chunk in response.timeout(_timeout)) {
        control.check();
        received += chunk.length;
        if (received > _maxBytes || total != null && received > total) {
          throw const DownloadFailure(DownloadProblem.invalidResponse);
        }
        await file.writeFrom(chunk);
        if (received - checkpoint >= 512 * 1024 ||
            clock.elapsedMilliseconds >= 350) {
          await file.flush();
          await progress(snapshot());
          checkpoint = received;
          clock.reset();
        }
      }
      await file.flush();
    } finally {
      await file.close();
    }
    control.check();
    if (received == 0 || total != null && received != total) {
      throw const DownloadFailure(DownloadProblem.invalidResponse);
    }
    final result = await inspect(part, check: control.check);
    await progress(snapshot());
    control.check();
    return result;
  }

  static Future<CompletedTransfer> inspect(
    File file, {
    void Function()? check,
  }) async {
    final input = await file.open();
    final int size;
    final String extension;
    try {
      size = await input.length();
      if (size < 12 || size > _maxBytes) {
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      extension = await inspectAudioContainer(input, size, check: check);
    } finally {
      await input.close();
    }
    final digest = await sha256
        .bind(
          file.openRead().map((chunk) {
            check?.call();
            return chunk;
          }),
        )
        .first;
    return (size: size, extension: extension, digest: digest.toString());
  }

  bool _safe(Uri uri) =>
      uri.hasAuthority &&
      uri.userInfo.isEmpty &&
      (uri.scheme == 'https' ||
          allowLoopback &&
              uri.scheme == 'http' &&
              ['127.0.0.1', 'localhost', '::1'].contains(uri.host));

  /// Versioned to invalidate old fingerprints that did not include the query.
  /// Only the digest is persisted, not the signed URL.
  static String resourceIdentity(Uri uri) => sha256
      .convert(utf8.encode('kg-transfer:v2:${uri.removeFragment()}'))
      .toString();
}
