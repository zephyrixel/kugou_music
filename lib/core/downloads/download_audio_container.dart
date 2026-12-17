import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:kgmusic/core/downloads/download_models.dart';

/// Check the structure and presence of audio before publishing. This is not
/// a decoder or a guarantee that every compressed sample will play.
Future<String> inspectAudioContainer(
  RandomAccessFile input,
  int size, {
  void Function()? check,
}) async {
  final audio = _AudioBytes(input, size, check);
  final header = await audio.at(0, 12);
  if (header.has(0, 'RIFF') && header.has(8, 'WAVE')) {
    await _wave(audio, header);
    return 'wav';
  }
  if (header.has(0, 'fLaC')) {
    await _flac(audio);
    return 'flac';
  }
  if (header.has(0, 'OggS')) {
    await _ogg(audio);
    return 'ogg';
  }
  if (header.has(0, 'DSD ')) {
    await _dsf(audio);
    return 'dsf';
  }
  if (header.has(4, 'ftyp')) {
    await _mp4(audio);
    return 'm4a';
  }
  return _framed(audio, header);
}

Never _invalid() =>
    throw const DownloadFailure(DownloadProblem.invalidResponse);
Never _unsupported() =>
    throw const DownloadFailure(DownloadProblem.unsupportedFormat);

/// Bounded reads keep frame-by-frame validation independent of file size.
class _AudioBytes {
  _AudioBytes(this.file, this.length, this.check);
  final RandomAccessFile file;
  final int length;
  final void Function()? check;
  var _offset = 0;
  var _buffer = Uint8List(0);

  Future<Uint8List> at(int offset, int count) async {
    check?.call();
    if (offset < 0 || count < 0 || offset > length - count) _invalid();
    if (offset < _offset || offset + count > _offset + _buffer.length) {
      await file.setPosition(offset);
      _offset = offset;
      _buffer = await file.read(
        math.min(length - offset, math.max(count, 65536)),
      );
      if (_buffer.length < count) _invalid();
    }
    return Uint8List.sublistView(
      _buffer,
      offset - _offset,
      offset - _offset + count,
    );
  }
}

extension on Uint8List {
  ByteData get data => ByteData.sublistView(this);

  bool has(int offset, String ascii) {
    if (offset + ascii.length > length) return false;
    for (var i = 0; i < ascii.length; i++) {
      if (this[offset + i] != ascii.codeUnitAt(i)) return false;
    }
    return true;
  }
}

Future<void> _wave(_AudioBytes a, Uint8List head) async {
  final end = head.data.getUint32(4, Endian.little) + 8;
  if (end != a.length) _invalid();
  var block = 0;
  var dataBytes = 0;
  var cursor = 12;
  while (cursor < end) {
    final chunk = await a.at(cursor, 8);
    final n = chunk.data.getUint32(4, Endian.little);
    final body = cursor + 8;
    if (n > end - body) _invalid();
    if (chunk.has(0, 'fmt ')) {
      if (block != 0 || n < 16) _invalid();
      final fmt = (await a.at(body, math.min(n, 40))).data;
      var format = fmt.getUint16(0, Endian.little);
      final channels = fmt.getUint16(2, Endian.little);
      final rate = fmt.getUint32(4, Endian.little);
      final byteRate = fmt.getUint32(8, Endian.little);
      block = fmt.getUint16(12, Endian.little);
      final bits = fmt.getUint16(14, Endian.little);
      if (format == 0xfffe) {
        if (n < 40 || fmt.getUint16(16, Endian.little) < 22) _invalid();
        format = fmt.getUint16(24, Endian.little);
      }
      if (format == 0 ||
          channels == 0 ||
          rate == 0 ||
          block == 0 ||
          byteRate == 0) {
        _invalid();
      }
      if (format == 1 || format == 3) {
        if (bits == 0 ||
            bits > 64 ||
            (format == 3 && bits != 32 && bits != 64) ||
            block != channels * ((bits + 7) ~/ 8) ||
            byteRate != rate * block) {
          _invalid();
        }
      }
    } else if (chunk.has(0, 'data')) {
      dataBytes += n;
    }
    cursor = body + n + (n & 1);
  }
  if (cursor != end ||
      block == 0 ||
      dataBytes < block ||
      dataBytes % block != 0) {
    _invalid();
  }
}

Future<void> _flac(_AudioBytes a) async {
  var cursor = 4;
  var first = true;
  var minFrame = 0;
  while (true) {
    final block = await a.at(cursor, 4);
    final type = block[0] & 0x7f;
    final n = (block[1] << 16) | (block[2] << 8) | block[3];
    cursor += 4;
    if (n > a.length - cursor || type == 127) _invalid();
    if (first) {
      if (type != 0 || n != 34) _invalid();
      final info = await a.at(cursor, n);
      final minBlock = info.data.getUint16(0);
      final maxBlock = info.data.getUint16(2);
      minFrame = (info[4] << 16) | (info[5] << 8) | info[6];
      final rate = info.data.getUint32(10) >> 12;
      if (minBlock < 16 || maxBlock < minBlock || rate == 0 || rate > 1048575) {
        _invalid();
      }
      first = false;
    } else if (type == 0) {
      _invalid();
    }
    cursor += n;
    if (block[0] & 0x80 != 0) break;
  }

  final available = a.length - cursor;
  if (available < math.max(10, minFrame)) _invalid();
  final frame = await a.at(cursor, math.min(available, 16));
  if (frame[0] != 0xff ||
      frame[1] & 0xfe != 0xf8 ||
      frame[2] >> 4 == 0 ||
      frame[2] & 0x0f == 0x0f ||
      frame[3] >> 4 > 10 ||
      frame[3] & 1 != 0) {
    _invalid();
  }
  final flacNumber = frame[4];
  var continuation = 0;
  for (var mask = 0x80; flacNumber & mask != 0; mask >>= 1) {
    continuation++;
  }
  if (continuation == 1 || continuation > 7) _invalid();
  var crcIndex = 4 + (continuation == 0 ? 1 : continuation);
  for (var i = 5; i < crcIndex; i++) {
    if (frame[i] & 0xc0 != 0x80) _invalid();
  }
  crcIndex += switch (frame[2] >> 4) {
    6 => 1,
    7 => 2,
    _ => 0,
  };
  crcIndex += switch (frame[2] & 0xf) {
    12 => 1,
    13 || 14 => 2,
    _ => 0,
  };
  if (crcIndex >= frame.length || available < crcIndex + 4) _invalid();
  var crc = 0;
  for (var i = 0; i < crcIndex; i++) {
    crc ^= frame[i];
    for (var bit = 0; bit < 8; bit++) {
      crc = ((crc << 1) ^ (crc & 0x80 != 0 ? 7 : 0)) & 0xff;
    }
  }
  if (crc != frame[crcIndex]) _invalid();
}

Future<void> _ogg(_AudioBytes a) async {
  final serials = <int>{};
  final played = <int>{};
  final ended = <int>{};
  var cursor = 0;
  while (cursor < a.length) {
    final page = await a.at(cursor, 27);
    if (!page.has(0, 'OggS') || page[4] != 0 || page[5] & ~7 != 0) _invalid();
    final segments = await a.at(cursor + 27, page[26]);
    final bytes = segments.fold(0, (sum, segment) => sum + segment);
    final body = cursor + 27 + segments.length;
    final end = body + bytes;
    if (end > a.length) _invalid();
    final serial = page.data.getUint32(14, Endian.little);
    if (page[5] & 2 != 0 && segments.isNotEmpty && segments.first != 255) {
      final id = await a.at(body, segments.first);
      if ((id.has(0, 'OpusHead') && id.length >= 19 && id[9] > 0) ||
          (id.has(1, 'vorbis') &&
              id.length >= 30 &&
              id[0] == 1 &&
              id[11] > 0) ||
          (id.has(1, 'FLAC') && id.length >= 13 && id[0] == 0x7f) ||
          (id.has(0, 'Speex   ') && id.length >= 80)) {
        serials.add(serial);
      }
    }
    if (serials.contains(serial)) {
      final full = await a.at(cursor, end - cursor);
      var crc = 0;
      for (var i = 0; i < full.length; i++) {
        final byte = i >= 22 && i < 26 ? 0 : full[i];
        crc = ((crc << 8) ^ _oggCrc[(crc >> 24) ^ byte]) & 0xffffffff;
      }
      if (crc != page.data.getUint32(22, Endian.little)) _invalid();
      if (bytes > 0 && page.data.getInt64(6, Endian.little) > 0) {
        played.add(serial);
      }
      if (page[5] & 4 != 0) ended.add(serial);
    }
    cursor = end;
  }
  if (serials.isEmpty) _unsupported();
  if (played.isEmpty || serials.difference(ended).isNotEmpty) _invalid();
}

final _oggCrc = List<int>.generate(256, (i) {
  var crc = i << 24;
  for (var bit = 0; bit < 8; bit++) {
    crc = ((crc << 1) ^ (crc & 0x80000000 != 0 ? 0x04c11db7 : 0)) & 0xffffffff;
  }
  return crc;
});

Future<void> _dsf(_AudioBytes a) async {
  final header = await a.at(0, 92);
  final data = header.data;
  if (data.getUint64(4, Endian.little) != 28 ||
      data.getUint64(12, Endian.little) != a.length ||
      !header.has(28, 'fmt ') ||
      data.getUint64(32, Endian.little) != 52 ||
      data.getUint32(40, Endian.little) != 1 ||
      data.getUint32(44, Endian.little) != 0 ||
      !header.has(80, 'data')) {
    _invalid();
  }
  final channels = data.getUint32(52, Endian.little);
  final rate = data.getUint32(56, Endian.little);
  final bits = data.getUint32(60, Endian.little);
  final samples = data.getUint64(64, Endian.little);
  final block = data.getUint32(72, Endian.little);
  final chunkSize = data.getUint64(84, Endian.little);
  final meta = data.getUint64(20, Endian.little);
  if (channels < 1 ||
      channels > 32 ||
      rate == 0 ||
      (bits != 1 && bits != 8) ||
      samples < 1 ||
      samples > a.length * 8 ||
      block == 0 ||
      chunkSize < 12 ||
      chunkSize > a.length - 80 ||
      (meta != 0 && (meta < 80 + chunkSize || meta >= a.length))) {
    _invalid();
  }
  final payload = chunkSize - 12;
  final bytesPerChannel = (samples + 7) ~/ 8;
  final expected = ((bytesPerChannel + block - 1) ~/ block) * block * channels;
  if (payload != expected) _invalid();
}

typedef _Box = ({String kind, int from, int end});

Stream<_Box> _boxes(_AudioBytes a, int from, int end) async* {
  for (var offset = from; offset < end;) {
    if (offset + 8 > end) _invalid();
    final head = await a.at(offset, 8);
    final kind = String.fromCharCodes(head.sublist(4));
    var bytes = head.data.getUint32(0);
    var header = 8;
    if (bytes == 1) {
      if (offset + 16 > end) _invalid();
      bytes = (await a.at(offset + 8, 8)).data.getUint64(0);
      header = 16;
    } else if (bytes == 0) {
      bytes = end - offset;
    }
    if (bytes < header || bytes > end - offset) _invalid();
    yield (kind: kind, from: offset + header, end: offset + bytes);
    offset += bytes;
  }
}

Future<void> _mp4(_AudioBytes a) async {
  var payload = false;
  var samples = false;
  final clearAudioTracks = <int>{};
  final fragmentedTracks = <int>{};
  await for (final box in _boxes(a, 0, a.length)) {
    switch (box.kind) {
      case 'mdat':
        payload |= box.end > box.from;
      case 'moov':
        await for (final track in _boxes(a, box.from, box.end)) {
          if (track.kind != 'trak') continue;
          int? id;
          int? count;
          await for (final child in _boxes(a, track.from, track.end)) {
            if (child.kind == 'tkhd' && child.end - child.from >= 16) {
              final version = (await a.at(child.from, 1))[0];
              final offset = switch (version) {
                0 => 12,
                1 => 20,
                _ => null,
              };
              if (offset != null && child.end >= child.from + offset + 4) {
                id = (await a.at(child.from + offset, 4)).data.getUint32(0);
              }
            } else if (child.kind == 'mdia') {
              count = await _mp4Audio(a, child);
            }
          }
          if (count != null && id != null && id > 0) {
            clearAudioTracks.add(id);
            samples |= count > 0;
          }
        }
      case 'moof':
        await for (final stream in _boxes(a, box.from, box.end)) {
          if (stream.kind != 'traf') continue;
          int? id;
          var containsSamples = false;
          await for (final child in _boxes(a, stream.from, stream.end)) {
            if (child.end - child.from < 8) continue;
            if (child.kind == 'tfhd') {
              id = (await a.at(child.from, 8)).data.getUint32(4);
            } else if (child.kind == 'trun') {
              containsSamples |=
                  (await a.at(child.from, 8)).data.getUint32(4) > 0;
            }
          }
          if (id != null && containsSamples) fragmentedTracks.add(id);
        }
    }
  }
  if (!payload ||
      !samples && fragmentedTracks.intersection(clearAudioTracks).isEmpty) {
    _invalid();
  }
}

Future<int?> _mp4Audio(_AudioBytes a, _Box media) async {
  var sound = false;
  var codec = false;
  var encrypted = false;
  var samples = 0;
  await for (final box in _boxes(a, media.from, media.end)) {
    if (box.kind == 'hdlr' && box.end - box.from >= 12) {
      sound = (await a.at(box.from, 12)).has(8, 'soun');
    }
    if (box.kind != 'minf') continue;
    await for (final table in _boxes(a, box.from, box.end)) {
      if (table.kind != 'stbl') continue;
      await for (final entries in _boxes(a, table.from, table.end)) {
        if (entries.kind == 'stsd' && entries.end - entries.from >= 8) {
          await for (final entry in _boxes(a, entries.from + 8, entries.end)) {
            if (entry.kind == 'enca') encrypted = true;
            // An encrypted sample entry (enca) is deliberately not an audio
            // format we can publish. No keys, decryption or DRM bypass.
            if (const {
                  'mp4a',
                  'alac',
                  'fLaC',
                  'Opus',
                  'ac-3',
                  'ec-3',
                  'lpcm',
                  'sowt',
                  'twos',
                  'samr',
                  'sawb',
                }.contains(entry.kind) &&
                entry.end - entry.from >= 28) {
              codec = true;
            }
          }
        } else if ((entries.kind == 'stsz' || entries.kind == 'stz2') &&
            entries.end - entries.from >= 12) {
          final info = (await a.at(entries.from, 12)).data;
          final count = info.getUint32(8);
          final unit = info.getUint32(4);
          final limit = entries.end - entries.from - 12;
          if (count > 0) {
            final valid = entries.kind == 'stsz'
                ? unit > 0 || limit >= count * 4
                : (unit == 4 || unit == 8 || unit == 16) &&
                      limit * 8 >= count * unit;
            if (!valid) _invalid();
            samples = count;
          }
        }
      }
    }
  }
  return sound && codec && !encrypted ? samples : null;
}

Future<String> _framed(_AudioBytes a, Uint8List header) async {
  var offset = 0;
  while (header.has(0, 'ID3')) {
    if (header[3] < 2 || header[3] > 4) _invalid();
    var tagSize = 0;
    for (var i = 6; i < 10; i++) {
      if (header[i] & 0x80 != 0) _invalid();
      tagSize = (tagSize << 7) | header[i];
    }
    offset += 10 + tagSize + (header[3] == 4 && header[5] & 0x10 != 0 ? 10 : 0);
    header = await a.at(offset, 12);
  }
  final isAac = header[0] == 0xff && header[1] & 0xf6 == 0xf0;
  final isMpeg = header[0] == 0xff && header[1] & 0xe0 == 0xe0;
  if (!isAac && !isMpeg) {
    if (offset != 0) _invalid();
    _unsupported();
  }
  var end = a.length;
  if (!isAac &&
      end - offset > 128 &&
      (await a.at(end - 128, 3)).has(0, 'TAG')) {
    end -= 128;
  }
  while (offset < end) {
    final frame = await a.at(offset, isAac ? 7 : 4);
    final n = isAac ? _aacLength(frame) : _mpegLength(frame);
    if (n <= frame.length || n > end - offset) _invalid();
    offset += n;
  }
  return isAac ? 'aac' : 'mp3';
}

int _aacLength(Uint8List h) {
  if (h[0] != 0xff || h[1] & 0xf6 != 0xf0 || (h[2] >> 2) & 15 >= 13) {
    _invalid();
  }
  final length = ((h[3] & 3) << 11) | (h[4] << 3) | (h[5] >> 5);
  if (length <= (h[1] & 1 == 0 ? 9 : 7)) _invalid();
  return length;
}

int _mpegLength(Uint8List h) {
  final version = (h[1] >> 3) & 3;
  final layer = (h[1] >> 1) & 3;
  final index = h[2] >> 4;
  final hz = (h[2] >> 2) & 3;
  if (h[0] != 0xff ||
      h[1] & 0xe0 != 0xe0 ||
      version == 1 ||
      layer == 0 ||
      index == 0 ||
      index == 15 ||
      hz == 3 ||
      h[3] & 3 == 2) {
    _invalid();
  }
  final rate =
      const [44100, 48000, 32000][hz] ~/
      (version == 2
          ? 2
          : version == 0
          ? 4
          : 1);
  final table = switch ((version == 3, layer)) {
    (true, 3) => const [
      32,
      64,
      96,
      128,
      160,
      192,
      224,
      256,
      288,
      320,
      352,
      384,
      416,
      448,
    ],
    (true, 2) => const [
      32,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      160,
      192,
      224,
      256,
      320,
      384,
    ],
    (true, _) => const [
      32,
      40,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      160,
      192,
      224,
      256,
      320,
    ],
    (false, 3) => const [
      32,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      144,
      160,
      176,
      192,
      224,
      256,
    ],
    (false, _) => const [
      8,
      16,
      24,
      32,
      40,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      144,
      160,
    ],
  };
  final bitrate = table[index - 1] * 1000;
  final pad = (h[2] >> 1) & 1;
  if (layer == 3) return (12 * bitrate ~/ rate + pad) * 4;
  return (version != 3 && layer == 1 ? 72 : 144) * bitrate ~/ rate + pad;
}
