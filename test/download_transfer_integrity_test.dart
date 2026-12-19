import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/downloads/download_transfer.dart';

void main() {
  const transfer = DownloadTransfer();
  late Directory temp;
  late HttpServer server;
  late Uri endpoint;
  late File part;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('kg-transfer-integrity-');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    endpoint = Uri.parse('http://127.0.0.1:${server.port}/audio');
    part = File('${temp.path}/download.part');
  });
  tearDown(() async {
    await server.close(force: true);
    await temp.delete(recursive: true);
  });

  Future<CompletedTransfer> receive(
    Uri uri, {
    TransferProgress? previous,
    Future<void> Function(TransferProgress)? progress,
  }) => transfer.receive(
    uri: uri,
    part: part,
    control: DownloadControl(),
    previous: previous,
    progress: progress ?? (_) async {},
  );

  test('source parsing preserves HTTP and HTTPS CDN request targets', () {
    const target = '/file%2Ftake.mp3?quality=320&key=a%2Bb&key=second&empty=';
    for (final host in [
      'fs.youthandroid.kugou.com',
      'fs.youthandroid2.kugou.com',
      'audio.example.com:8080',
    ]) {
      for (final scheme in ['http', 'https']) {
        final url = '$scheme://$host$target';
        expect(DownloadTransfer.parseSource(url).toString(), url);
      }
    }
  });

  test('source parsing rejects targets that Dart would rewrite', () {
    expect(
      DownloadTransfer.parseSource('http://fs.youthandroid.kugou.com/%61.mp3'),
      isNull,
    );
  });

  test('the default transfer downloads HTTP audio', () async {
    final audio = _wav(5);
    server.listen((request) => _send(request, audio));
    final result = await receive(endpoint);
    expect(await part.readAsBytes(), audio);
    expect(result.extension, 'wav');
    expect(result.digest, sha256.convert(audio).toString());
  });

  test('HTTP redirects preserve the upstream scheme and query', () async {
    final audio = _wav(7);
    final target = endpoint.replace(
      path: '/signed',
      query: 'key=a%2Bb&key=second&empty=',
    );
    final seen = <String>[];
    server.listen((request) async {
      seen.add(request.uri.toString());
      if (request.uri.path == '/audio') {
        request.response
          ..statusCode = HttpStatus.found
          ..headers.set('location', target.toString());
        await request.response.close();
      } else {
        await _send(request, audio);
      }
    });
    final result = await receive(endpoint);
    expect(seen, ['/audio', '/signed?key=a%2Bb&key=second&empty=']);
    expect(await part.readAsBytes(), audio);
    expect(result.extension, 'wav');
  });

  test('unsupported schemes and embedded credentials are rejected', () async {
    for (final uri in [
      Uri.parse('file:///audio.wav'),
      Uri.parse('ftp://example.com/audio.wav'),
      endpoint.replace(userInfo: 'user:password'),
      Uri.parse('http:///audio.wav'),
    ]) {
      await expectLater(
        receive(uri),
        throwsA(
          isA<DownloadFailure>().having(
            (error) => error.problem,
            'problem',
            DownloadProblem.invalidResponse,
          ),
        ),
      );
    }
    expect(await part.exists(), isFalse);
  });

  test('redirects to unsupported schemes are rejected', () async {
    server.listen((request) async {
      request.response
        ..statusCode = HttpStatus.found
        ..headers.set('location', 'ftp://example.com/audio.wav');
      await request.response.close();
    });
    await expectLater(
      receive(endpoint),
      throwsA(
        isA<DownloadFailure>().having(
          (error) => error.problem,
          'problem',
          DownloadProblem.invalidResponse,
        ),
      ),
    );
    expect(await part.exists(), isFalse);
  });

  test(
    'a full request target delimits ETag reuse, including the query',
    () async {
      final first = endpoint.replace(query: 'track=A');
      final second = endpoint.replace(query: 'track=B');
      final original = _wav(3);
      final replacement = _wav(11);
      const split = 60;
      final seen = <String?>[];
      await part.writeAsBytes(original.sublist(0, split));
      server.listen((req) async {
        seen.add(req.headers.value(HttpHeaders.rangeHeader));
        await _send(req, replacement);
      });
      final result = await receive(
        second,
        previous: _checkpoint(first, bytes: split, total: original.length),
      );
      expect(seen, [null]);
      expect(await part.readAsBytes(), replacement);
      expect(result.digest, sha256.convert(replacement).toString());
    },
  );

  test(
    'discard bytes beyond the durable checkpoint before a valid append',
    () async {
      final audio = _wav(12);
      const split = 68;
      final seen = <(String?, String?)>[];
      await part.writeAsBytes([...audio.sublist(0, split), 255, 255, 255]);
      server.listen((req) async {
        seen.add((req.headers.value('range'), req.headers.value('if-range')));
        await _send(req, audio, start: split);
      });
      final result = await receive(
        endpoint,
        previous: _checkpoint(endpoint, bytes: split, total: audio.length),
      );
      expect(seen, [('bytes=$split-', '"rev"')]);
      expect(await part.readAsBytes(), audio);
      expect(result.extension, 'wav');
    },
  );

  test(
    'old identity, weak tag and physically short checkpoint restart',
    () async {
      final audio = _wav(14);
      final short = _checkpoint(endpoint, bytes: 69, total: audio.length);
      final old = (
        bytes: 64,
        total: audio.length,
        etag: '"rev"',
        identity: sha256
            .convert('${endpoint.origin}${endpoint.path}'.codeUnits)
            .toString(),
      );
      final weak = (
        bytes: 64,
        total: audio.length,
        etag: 'W/"rev"',
        identity: DownloadTransfer.resourceIdentity(endpoint),
      );
      final seen = <String?>[];
      server.listen((req) async {
        seen.add(req.headers.value('range'));
        await _send(req, audio);
      });
      for (final previous in [short, old, weak]) {
        await part.writeAsBytes(List.filled(64, 0));
        await receive(endpoint, previous: previous);
        expect(await part.readAsBytes(), audio);
      }
      expect(seen, [null, null, null]);
    },
  );

  test('only the same final redirect target can resume', () async {
    final original = _wav(3);
    final replacement = _wav(8);
    var generation = 'A';
    final seen = <(String, String?)>[];
    server.listen((req) async {
      seen.add((req.uri.toString(), req.headers.value('range')));
      if (req.uri.path == '/audio') {
        req.response
          ..statusCode = HttpStatus.found
          ..headers.set('location', '/signed?track=$generation');
        await req.response.close();
      } else {
        await _send(
          req,
          generation == 'A' ? original : replacement,
          start: req.headers.value('range') == null ? null : 60,
        );
      }
    });
    final target = endpoint.replace(path: '/signed', query: 'track=A');
    const split = 60;
    final prior = _checkpoint(target, bytes: split, total: original.length);
    final progress = <TransferProgress>[];
    await part.writeAsBytes(original.sublist(0, split));
    await receive(
      endpoint,
      previous: prior,
      progress: (p) async => progress.add(p),
    );
    expect(seen, [('/audio', null), ('/signed?track=A', 'bytes=$split-')]);
    expect(progress.last.identity, DownloadTransfer.resourceIdentity(target));
    expect(await part.readAsBytes(), original);
    generation = 'B';
    seen.clear();
    await part.writeAsBytes(original.sublist(0, split));
    await receive(endpoint, previous: prior);
    expect(seen, [('/audio', null), ('/signed?track=B', null)]);
    expect(await part.readAsBytes(), replacement);
  });

  test('a valid RIFF header and 200 do not make an audio file', () async {
    final empty = _wav(2).sublist(0, 44);
    ByteData.sublistView(empty)
      ..setUint32(4, 36, Endian.little)
      ..setUint32(40, 0, Endian.little);
    server.listen((req) => _send(req, empty));
    await expectLater(
      receive(endpoint),
      throwsA(
        isA<DownloadFailure>().having(
          (e) => e.problem,
          'problem',
          DownloadProblem.invalidResponse,
        ),
      ),
    );
  });

  test('supported signatures without audio are not promoted', () async {
    final samples = <List<int>>[
      'fLaC'.codeUnits,
      'OggS'.codeUnits,
      'DSD '.codeUnits,
      [0, 0, 0, 24, ...'ftyp'.codeUnits],
      [...'ID3'.codeUnits, 4],
      [0xff, 0xfb, 0x90, 0],
      [0xff, 0xf1, 0x50, 0],
    ];
    for (final signature in samples) {
      await part.writeAsBytes([...signature, ...List.filled(28, 0)]);
      await expectLater(
        DownloadTransfer.inspect(part),
        throwsA(isA<DownloadFailure>()),
        reason: 'header only: $signature',
      );
    }
  });

  test('locally encoded audio passes structural inspection', () async {
    for (final name in [
      'tone.flac',
      'tone.opus.ogg',
      'tone.vorbis.ogg',
      'tone.mp3',
      'tone.aac',
      'tone.m4a',
      'tone.fragmented.m4a',
    ]) {
      final file = File('test/fixtures/download_audio/$name');
      final result = await DownloadTransfer.inspect(file);
      expect(result.extension, name.split('.').last);
      expect(result.size, await file.length());
    }
  });

  test('an encrypted MP4 audio sample entry is not accepted', () async {
    final fixture = File('test/fixtures/download_audio/tone.m4a');
    final bytes = await fixture.readAsBytes();
    final index = latin1.decode(bytes).indexOf('mp4a');
    expect(index, greaterThan(0));
    bytes.setRange(index, index + 4, 'enca'.codeUnits);
    await part.writeAsBytes(bytes);
    await expectLater(
      DownloadTransfer.inspect(part),
      throwsA(isA<DownloadFailure>()),
    );
  });

  test(
    'DSF needs consistent sample/block numbers and an audio payload',
    () async {
      final audio = Uint8List(92 + 4096);
      audio.setRange(0, 4, 'DSD '.codeUnits);
      audio.setRange(28, 32, 'fmt '.codeUnits);
      audio.setRange(80, 84, 'data'.codeUnits);
      audio.fillRange(92, audio.length, 0x69);
      final data = ByteData.sublistView(audio);
      data
        ..setUint64(4, 28, Endian.little)
        ..setUint64(12, audio.length, Endian.little)
        ..setUint64(32, 52, Endian.little)
        ..setUint32(40, 1, Endian.little)
        ..setUint32(48, 1, Endian.little)
        ..setUint32(52, 1, Endian.little)
        ..setUint32(56, 2822400, Endian.little)
        ..setUint32(60, 1, Endian.little)
        ..setUint64(64, 32768, Endian.little)
        ..setUint32(72, 4096, Endian.little)
        ..setUint64(84, 4108, Endian.little);
      await part.writeAsBytes(audio);
      expect((await DownloadTransfer.inspect(part)).extension, 'dsf');
      data.setUint64(64, 65536, Endian.little);
      await part.writeAsBytes(audio);
      await expectLater(
        DownloadTransfer.inspect(part),
        throwsA(isA<DownloadFailure>()),
      );
    },
  );
}

TransferProgress _checkpoint(
  Uri uri, {
  required int bytes,
  required int total,
}) => (
  bytes: bytes,
  total: total,
  etag: '"rev"',
  identity: DownloadTransfer.resourceIdentity(uri),
);

Future<void> _send(HttpRequest request, List<int> bytes, {int? start}) async {
  final response = request.response..headers.set('etag', '"rev"');
  if (start != null) {
    response
      ..statusCode = HttpStatus.partialContent
      ..headers.set(
        'content-range',
        'bytes $start-${bytes.length - 1}/${bytes.length}',
      );
  }
  response
    ..contentLength = bytes.length - (start ?? 0)
    ..add(bytes.sublist(start ?? 0));
  await response.close();
}

Uint8List _wav(int toneSeed) {
  final bytes = Uint8List(44 + 128);
  final header = ByteData.sublistView(bytes);
  void label(int offset, String text) =>
      bytes.setRange(offset, offset + 4, text.codeUnits);
  label(0, 'RIFF');
  header.setUint32(4, bytes.length - 8, Endian.little);
  label(8, 'WAVE');
  label(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 8000, Endian.little);
  header.setUint32(28, 16000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  label(36, 'data');
  header.setUint32(40, bytes.length - 44, Endian.little);
  for (var offset = 44; offset < bytes.length; offset += 2) {
    header.setInt16(offset, offset * toneSeed, Endian.little);
  }
  return bytes;
}
