// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $StoredSongsTable extends StoredSongs
    with TableInfo<$StoredSongsTable, StoredSong> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredSongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _albumMeta = const VerificationMeta('album');
  @override
  late final GeneratedColumn<String> album = GeneratedColumn<String>(
    'album',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationSecsMeta = const VerificationMeta(
    'durationSecs',
  );
  @override
  late final GeneratedColumn<int> durationSecs = GeneratedColumn<int>(
    'duration_secs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artworkUrlMeta = const VerificationMeta(
    'artworkUrl',
  );
  @override
  late final GeneratedColumn<String> artworkUrl = GeneratedColumn<String>(
    'artwork_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _privilegeMeta = const VerificationMeta(
    'privilege',
  );
  @override
  late final GeneratedColumn<int> privilege = GeneratedColumn<int>(
    'privilege',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<int> albumId = GeneratedColumn<int>(
    'album_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mixSongIdMeta = const VerificationMeta(
    'mixSongId',
  );
  @override
  late final GeneratedColumn<int> mixSongId = GeneratedColumn<int>(
    'mix_song_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashStandardMeta = const VerificationMeta(
    'hashStandard',
  );
  @override
  late final GeneratedColumn<String> hashStandard = GeneratedColumn<String>(
    'hash_standard',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashHighMeta = const VerificationMeta(
    'hashHigh',
  );
  @override
  late final GeneratedColumn<String> hashHigh = GeneratedColumn<String>(
    'hash_high',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashFlacMeta = const VerificationMeta(
    'hashFlac',
  );
  @override
  late final GeneratedColumn<String> hashFlac = GeneratedColumn<String>(
    'hash_flac',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashHiResMeta = const VerificationMeta(
    'hashHiRes',
  );
  @override
  late final GeneratedColumn<String> hashHiRes = GeneratedColumn<String>(
    'hash_hi_res',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashSuperMeta = const VerificationMeta(
    'hashSuper',
  );
  @override
  late final GeneratedColumn<String> hashSuper = GeneratedColumn<String>(
    'hash_super',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
    'last_played_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playCountMeta = const VerificationMeta(
    'playCount',
  );
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
    'play_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    artist,
    album,
    durationSecs,
    artworkUrl,
    privilege,
    albumId,
    mixSongId,
    hashStandard,
    hashHigh,
    hashFlac,
    hashHiRes,
    hashSuper,
    lastPlayedAt,
    playCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredSong> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('album')) {
      context.handle(
        _albumMeta,
        album.isAcceptableOrUnknown(data['album']!, _albumMeta),
      );
    }
    if (data.containsKey('duration_secs')) {
      context.handle(
        _durationSecsMeta,
        durationSecs.isAcceptableOrUnknown(
          data['duration_secs']!,
          _durationSecsMeta,
        ),
      );
    }
    if (data.containsKey('artwork_url')) {
      context.handle(
        _artworkUrlMeta,
        artworkUrl.isAcceptableOrUnknown(data['artwork_url']!, _artworkUrlMeta),
      );
    }
    if (data.containsKey('privilege')) {
      context.handle(
        _privilegeMeta,
        privilege.isAcceptableOrUnknown(data['privilege']!, _privilegeMeta),
      );
    }
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    }
    if (data.containsKey('mix_song_id')) {
      context.handle(
        _mixSongIdMeta,
        mixSongId.isAcceptableOrUnknown(data['mix_song_id']!, _mixSongIdMeta),
      );
    }
    if (data.containsKey('hash_standard')) {
      context.handle(
        _hashStandardMeta,
        hashStandard.isAcceptableOrUnknown(
          data['hash_standard']!,
          _hashStandardMeta,
        ),
      );
    }
    if (data.containsKey('hash_high')) {
      context.handle(
        _hashHighMeta,
        hashHigh.isAcceptableOrUnknown(data['hash_high']!, _hashHighMeta),
      );
    }
    if (data.containsKey('hash_flac')) {
      context.handle(
        _hashFlacMeta,
        hashFlac.isAcceptableOrUnknown(data['hash_flac']!, _hashFlacMeta),
      );
    }
    if (data.containsKey('hash_hi_res')) {
      context.handle(
        _hashHiResMeta,
        hashHiRes.isAcceptableOrUnknown(data['hash_hi_res']!, _hashHiResMeta),
      );
    }
    if (data.containsKey('hash_super')) {
      context.handle(
        _hashSuperMeta,
        hashSuper.isAcceptableOrUnknown(data['hash_super']!, _hashSuperMeta),
      );
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    }
    if (data.containsKey('play_count')) {
      context.handle(
        _playCountMeta,
        playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredSong map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredSong(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
      album: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album'],
      ),
      durationSecs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_secs'],
      ),
      artworkUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_url'],
      ),
      privilege: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}privilege'],
      ),
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}album_id'],
      ),
      mixSongId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mix_song_id'],
      ),
      hashStandard: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash_standard'],
      ),
      hashHigh: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash_high'],
      ),
      hashFlac: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash_flac'],
      ),
      hashHiRes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash_hi_res'],
      ),
      hashSuper: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash_super'],
      ),
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played_at'],
      ),
      playCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_count'],
      )!,
    );
  }

  @override
  $StoredSongsTable createAlias(String alias) {
    return $StoredSongsTable(attachedDatabase, alias);
  }
}

class StoredSong extends DataClass implements Insertable<StoredSong> {
  final String id;
  final String title;
  final String? artist;
  final String? album;
  final int? durationSecs;
  final String? artworkUrl;
  final int? privilege;
  final int? albumId;
  final int? mixSongId;
  final String? hashStandard;
  final String? hashHigh;
  final String? hashFlac;
  final String? hashHiRes;
  final String? hashSuper;
  final DateTime? lastPlayedAt;
  final int playCount;
  const StoredSong({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    this.durationSecs,
    this.artworkUrl,
    this.privilege,
    this.albumId,
    this.mixSongId,
    this.hashStandard,
    this.hashHigh,
    this.hashFlac,
    this.hashHiRes,
    this.hashSuper,
    this.lastPlayedAt,
    required this.playCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    if (!nullToAbsent || album != null) {
      map['album'] = Variable<String>(album);
    }
    if (!nullToAbsent || durationSecs != null) {
      map['duration_secs'] = Variable<int>(durationSecs);
    }
    if (!nullToAbsent || artworkUrl != null) {
      map['artwork_url'] = Variable<String>(artworkUrl);
    }
    if (!nullToAbsent || privilege != null) {
      map['privilege'] = Variable<int>(privilege);
    }
    if (!nullToAbsent || albumId != null) {
      map['album_id'] = Variable<int>(albumId);
    }
    if (!nullToAbsent || mixSongId != null) {
      map['mix_song_id'] = Variable<int>(mixSongId);
    }
    if (!nullToAbsent || hashStandard != null) {
      map['hash_standard'] = Variable<String>(hashStandard);
    }
    if (!nullToAbsent || hashHigh != null) {
      map['hash_high'] = Variable<String>(hashHigh);
    }
    if (!nullToAbsent || hashFlac != null) {
      map['hash_flac'] = Variable<String>(hashFlac);
    }
    if (!nullToAbsent || hashHiRes != null) {
      map['hash_hi_res'] = Variable<String>(hashHiRes);
    }
    if (!nullToAbsent || hashSuper != null) {
      map['hash_super'] = Variable<String>(hashSuper);
    }
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    }
    map['play_count'] = Variable<int>(playCount);
    return map;
  }

  StoredSongsCompanion toCompanion(bool nullToAbsent) {
    return StoredSongsCompanion(
      id: Value(id),
      title: Value(title),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
      album: album == null && nullToAbsent
          ? const Value.absent()
          : Value(album),
      durationSecs: durationSecs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationSecs),
      artworkUrl: artworkUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkUrl),
      privilege: privilege == null && nullToAbsent
          ? const Value.absent()
          : Value(privilege),
      albumId: albumId == null && nullToAbsent
          ? const Value.absent()
          : Value(albumId),
      mixSongId: mixSongId == null && nullToAbsent
          ? const Value.absent()
          : Value(mixSongId),
      hashStandard: hashStandard == null && nullToAbsent
          ? const Value.absent()
          : Value(hashStandard),
      hashHigh: hashHigh == null && nullToAbsent
          ? const Value.absent()
          : Value(hashHigh),
      hashFlac: hashFlac == null && nullToAbsent
          ? const Value.absent()
          : Value(hashFlac),
      hashHiRes: hashHiRes == null && nullToAbsent
          ? const Value.absent()
          : Value(hashHiRes),
      hashSuper: hashSuper == null && nullToAbsent
          ? const Value.absent()
          : Value(hashSuper),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
      playCount: Value(playCount),
    );
  }

  factory StoredSong.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredSong(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String?>(json['artist']),
      album: serializer.fromJson<String?>(json['album']),
      durationSecs: serializer.fromJson<int?>(json['durationSecs']),
      artworkUrl: serializer.fromJson<String?>(json['artworkUrl']),
      privilege: serializer.fromJson<int?>(json['privilege']),
      albumId: serializer.fromJson<int?>(json['albumId']),
      mixSongId: serializer.fromJson<int?>(json['mixSongId']),
      hashStandard: serializer.fromJson<String?>(json['hashStandard']),
      hashHigh: serializer.fromJson<String?>(json['hashHigh']),
      hashFlac: serializer.fromJson<String?>(json['hashFlac']),
      hashHiRes: serializer.fromJson<String?>(json['hashHiRes']),
      hashSuper: serializer.fromJson<String?>(json['hashSuper']),
      lastPlayedAt: serializer.fromJson<DateTime?>(json['lastPlayedAt']),
      playCount: serializer.fromJson<int>(json['playCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String?>(artist),
      'album': serializer.toJson<String?>(album),
      'durationSecs': serializer.toJson<int?>(durationSecs),
      'artworkUrl': serializer.toJson<String?>(artworkUrl),
      'privilege': serializer.toJson<int?>(privilege),
      'albumId': serializer.toJson<int?>(albumId),
      'mixSongId': serializer.toJson<int?>(mixSongId),
      'hashStandard': serializer.toJson<String?>(hashStandard),
      'hashHigh': serializer.toJson<String?>(hashHigh),
      'hashFlac': serializer.toJson<String?>(hashFlac),
      'hashHiRes': serializer.toJson<String?>(hashHiRes),
      'hashSuper': serializer.toJson<String?>(hashSuper),
      'lastPlayedAt': serializer.toJson<DateTime?>(lastPlayedAt),
      'playCount': serializer.toJson<int>(playCount),
    };
  }

  StoredSong copyWith({
    String? id,
    String? title,
    Value<String?> artist = const Value.absent(),
    Value<String?> album = const Value.absent(),
    Value<int?> durationSecs = const Value.absent(),
    Value<String?> artworkUrl = const Value.absent(),
    Value<int?> privilege = const Value.absent(),
    Value<int?> albumId = const Value.absent(),
    Value<int?> mixSongId = const Value.absent(),
    Value<String?> hashStandard = const Value.absent(),
    Value<String?> hashHigh = const Value.absent(),
    Value<String?> hashFlac = const Value.absent(),
    Value<String?> hashHiRes = const Value.absent(),
    Value<String?> hashSuper = const Value.absent(),
    Value<DateTime?> lastPlayedAt = const Value.absent(),
    int? playCount,
  }) => StoredSong(
    id: id ?? this.id,
    title: title ?? this.title,
    artist: artist.present ? artist.value : this.artist,
    album: album.present ? album.value : this.album,
    durationSecs: durationSecs.present ? durationSecs.value : this.durationSecs,
    artworkUrl: artworkUrl.present ? artworkUrl.value : this.artworkUrl,
    privilege: privilege.present ? privilege.value : this.privilege,
    albumId: albumId.present ? albumId.value : this.albumId,
    mixSongId: mixSongId.present ? mixSongId.value : this.mixSongId,
    hashStandard: hashStandard.present ? hashStandard.value : this.hashStandard,
    hashHigh: hashHigh.present ? hashHigh.value : this.hashHigh,
    hashFlac: hashFlac.present ? hashFlac.value : this.hashFlac,
    hashHiRes: hashHiRes.present ? hashHiRes.value : this.hashHiRes,
    hashSuper: hashSuper.present ? hashSuper.value : this.hashSuper,
    lastPlayedAt: lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
    playCount: playCount ?? this.playCount,
  );
  StoredSong copyWithCompanion(StoredSongsCompanion data) {
    return StoredSong(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      album: data.album.present ? data.album.value : this.album,
      durationSecs: data.durationSecs.present
          ? data.durationSecs.value
          : this.durationSecs,
      artworkUrl: data.artworkUrl.present
          ? data.artworkUrl.value
          : this.artworkUrl,
      privilege: data.privilege.present ? data.privilege.value : this.privilege,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      mixSongId: data.mixSongId.present ? data.mixSongId.value : this.mixSongId,
      hashStandard: data.hashStandard.present
          ? data.hashStandard.value
          : this.hashStandard,
      hashHigh: data.hashHigh.present ? data.hashHigh.value : this.hashHigh,
      hashFlac: data.hashFlac.present ? data.hashFlac.value : this.hashFlac,
      hashHiRes: data.hashHiRes.present ? data.hashHiRes.value : this.hashHiRes,
      hashSuper: data.hashSuper.present ? data.hashSuper.value : this.hashSuper,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredSong(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('durationSecs: $durationSecs, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('privilege: $privilege, ')
          ..write('albumId: $albumId, ')
          ..write('mixSongId: $mixSongId, ')
          ..write('hashStandard: $hashStandard, ')
          ..write('hashHigh: $hashHigh, ')
          ..write('hashFlac: $hashFlac, ')
          ..write('hashHiRes: $hashHiRes, ')
          ..write('hashSuper: $hashSuper, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('playCount: $playCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    artist,
    album,
    durationSecs,
    artworkUrl,
    privilege,
    albumId,
    mixSongId,
    hashStandard,
    hashHigh,
    hashFlac,
    hashHiRes,
    hashSuper,
    lastPlayedAt,
    playCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredSong &&
          other.id == this.id &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.album == this.album &&
          other.durationSecs == this.durationSecs &&
          other.artworkUrl == this.artworkUrl &&
          other.privilege == this.privilege &&
          other.albumId == this.albumId &&
          other.mixSongId == this.mixSongId &&
          other.hashStandard == this.hashStandard &&
          other.hashHigh == this.hashHigh &&
          other.hashFlac == this.hashFlac &&
          other.hashHiRes == this.hashHiRes &&
          other.hashSuper == this.hashSuper &&
          other.lastPlayedAt == this.lastPlayedAt &&
          other.playCount == this.playCount);
}

class StoredSongsCompanion extends UpdateCompanion<StoredSong> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> artist;
  final Value<String?> album;
  final Value<int?> durationSecs;
  final Value<String?> artworkUrl;
  final Value<int?> privilege;
  final Value<int?> albumId;
  final Value<int?> mixSongId;
  final Value<String?> hashStandard;
  final Value<String?> hashHigh;
  final Value<String?> hashFlac;
  final Value<String?> hashHiRes;
  final Value<String?> hashSuper;
  final Value<DateTime?> lastPlayedAt;
  final Value<int> playCount;
  final Value<int> rowid;
  const StoredSongsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.durationSecs = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.privilege = const Value.absent(),
    this.albumId = const Value.absent(),
    this.mixSongId = const Value.absent(),
    this.hashStandard = const Value.absent(),
    this.hashHigh = const Value.absent(),
    this.hashFlac = const Value.absent(),
    this.hashHiRes = const Value.absent(),
    this.hashSuper = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.playCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoredSongsCompanion.insert({
    required String id,
    required String title,
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.durationSecs = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.privilege = const Value.absent(),
    this.albumId = const Value.absent(),
    this.mixSongId = const Value.absent(),
    this.hashStandard = const Value.absent(),
    this.hashHigh = const Value.absent(),
    this.hashFlac = const Value.absent(),
    this.hashHiRes = const Value.absent(),
    this.hashSuper = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.playCount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title);
  static Insertable<StoredSong> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? album,
    Expression<int>? durationSecs,
    Expression<String>? artworkUrl,
    Expression<int>? privilege,
    Expression<int>? albumId,
    Expression<int>? mixSongId,
    Expression<String>? hashStandard,
    Expression<String>? hashHigh,
    Expression<String>? hashFlac,
    Expression<String>? hashHiRes,
    Expression<String>? hashSuper,
    Expression<DateTime>? lastPlayedAt,
    Expression<int>? playCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (durationSecs != null) 'duration_secs': durationSecs,
      if (artworkUrl != null) 'artwork_url': artworkUrl,
      if (privilege != null) 'privilege': privilege,
      if (albumId != null) 'album_id': albumId,
      if (mixSongId != null) 'mix_song_id': mixSongId,
      if (hashStandard != null) 'hash_standard': hashStandard,
      if (hashHigh != null) 'hash_high': hashHigh,
      if (hashFlac != null) 'hash_flac': hashFlac,
      if (hashHiRes != null) 'hash_hi_res': hashHiRes,
      if (hashSuper != null) 'hash_super': hashSuper,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
      if (playCount != null) 'play_count': playCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoredSongsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? artist,
    Value<String?>? album,
    Value<int?>? durationSecs,
    Value<String?>? artworkUrl,
    Value<int?>? privilege,
    Value<int?>? albumId,
    Value<int?>? mixSongId,
    Value<String?>? hashStandard,
    Value<String?>? hashHigh,
    Value<String?>? hashFlac,
    Value<String?>? hashHiRes,
    Value<String?>? hashSuper,
    Value<DateTime?>? lastPlayedAt,
    Value<int>? playCount,
    Value<int>? rowid,
  }) {
    return StoredSongsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      durationSecs: durationSecs ?? this.durationSecs,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      privilege: privilege ?? this.privilege,
      albumId: albumId ?? this.albumId,
      mixSongId: mixSongId ?? this.mixSongId,
      hashStandard: hashStandard ?? this.hashStandard,
      hashHigh: hashHigh ?? this.hashHigh,
      hashFlac: hashFlac ?? this.hashFlac,
      hashHiRes: hashHiRes ?? this.hashHiRes,
      hashSuper: hashSuper ?? this.hashSuper,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      playCount: playCount ?? this.playCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (album.present) {
      map['album'] = Variable<String>(album.value);
    }
    if (durationSecs.present) {
      map['duration_secs'] = Variable<int>(durationSecs.value);
    }
    if (artworkUrl.present) {
      map['artwork_url'] = Variable<String>(artworkUrl.value);
    }
    if (privilege.present) {
      map['privilege'] = Variable<int>(privilege.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<int>(albumId.value);
    }
    if (mixSongId.present) {
      map['mix_song_id'] = Variable<int>(mixSongId.value);
    }
    if (hashStandard.present) {
      map['hash_standard'] = Variable<String>(hashStandard.value);
    }
    if (hashHigh.present) {
      map['hash_high'] = Variable<String>(hashHigh.value);
    }
    if (hashFlac.present) {
      map['hash_flac'] = Variable<String>(hashFlac.value);
    }
    if (hashHiRes.present) {
      map['hash_hi_res'] = Variable<String>(hashHiRes.value);
    }
    if (hashSuper.present) {
      map['hash_super'] = Variable<String>(hashSuper.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredSongsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('durationSecs: $durationSecs, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('privilege: $privilege, ')
          ..write('albumId: $albumId, ')
          ..write('mixSongId: $mixSongId, ')
          ..write('hashStandard: $hashStandard, ')
          ..write('hashHigh: $hashHigh, ')
          ..write('hashFlac: $hashFlac, ')
          ..write('hashHiRes: $hashHiRes, ')
          ..write('hashSuper: $hashSuper, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('playCount: $playCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoredPlaylistsTable extends StoredPlaylists
    with TableInfo<$StoredPlaylistsTable, StoredPlaylist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteListIdMeta = const VerificationMeta(
    'remoteListId',
  );
  @override
  late final GeneratedColumn<int> remoteListId = GeneratedColumn<int>(
    'remote_list_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _globalCollectionIdMeta =
      const VerificationMeta('globalCollectionId');
  @override
  late final GeneratedColumn<String> globalCollectionId =
      GeneratedColumn<String>(
        'global_collection_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _introMeta = const VerificationMeta('intro');
  @override
  late final GeneratedColumn<String> intro = GeneratedColumn<String>(
    'intro',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artworkUrlMeta = const VerificationMeta(
    'artworkUrl',
  );
  @override
  late final GeneratedColumn<String> artworkUrl = GeneratedColumn<String>(
    'artwork_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _listTypeMeta = const VerificationMeta(
    'listType',
  );
  @override
  late final GeneratedColumn<int> listType = GeneratedColumn<int>(
    'list_type',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creatorUserIdMeta = const VerificationMeta(
    'creatorUserId',
  );
  @override
  late final GeneratedColumn<int> creatorUserId = GeneratedColumn<int>(
    'creator_user_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creatorNameMeta = const VerificationMeta(
    'creatorName',
  );
  @override
  late final GeneratedColumn<String> creatorName = GeneratedColumn<String>(
    'creator_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPrivateMeta = const VerificationMeta(
    'isPrivate',
  );
  @override
  late final GeneratedColumn<bool> isPrivate = GeneratedColumn<bool>(
    'is_private',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_private" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isMyFavoriteMeta = const VerificationMeta(
    'isMyFavorite',
  );
  @override
  late final GeneratedColumn<bool> isMyFavorite = GeneratedColumn<bool>(
    'is_my_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_my_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDefaultCollectMeta = const VerificationMeta(
    'isDefaultCollect',
  );
  @override
  late final GeneratedColumn<bool> isDefaultCollect = GeneratedColumn<bool>(
    'is_default_collect',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_collect" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tracksLoadedMeta = const VerificationMeta(
    'tracksLoaded',
  );
  @override
  late final GeneratedColumn<bool> tracksLoaded = GeneratedColumn<bool>(
    'tracks_loaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tracks_loaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _trackSnapshotCountMeta =
      const VerificationMeta('trackSnapshotCount');
  @override
  late final GeneratedColumn<int> trackSnapshotCount = GeneratedColumn<int>(
    'track_snapshot_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tracksUpdatedAtMeta = const VerificationMeta(
    'tracksUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> tracksUpdatedAt =
      GeneratedColumn<DateTime>(
        'tracks_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _fullSnapshotUpdatedAtMeta =
      const VerificationMeta('fullSnapshotUpdatedAt');
  @override
  late final GeneratedColumn<DateTime> fullSnapshotUpdatedAt =
      GeneratedColumn<DateTime>(
        'full_snapshot_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteSortMeta = const VerificationMeta(
    'remoteSort',
  );
  @override
  late final GeneratedColumn<int> remoteSort = GeneratedColumn<int>(
    'remote_sort',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    remoteListId,
    globalCollectionId,
    name,
    intro,
    artworkUrl,
    count,
    listType,
    creatorUserId,
    creatorName,
    isPrivate,
    isMyFavorite,
    isDefaultCollect,
    tracksLoaded,
    trackSnapshotCount,
    tracksUpdatedAt,
    fullSnapshotUpdatedAt,
    tags,
    sortOrder,
    createdAt,
    updatedAt,
    remoteSort,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredPlaylist> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('remote_list_id')) {
      context.handle(
        _remoteListIdMeta,
        remoteListId.isAcceptableOrUnknown(
          data['remote_list_id']!,
          _remoteListIdMeta,
        ),
      );
    }
    if (data.containsKey('global_collection_id')) {
      context.handle(
        _globalCollectionIdMeta,
        globalCollectionId.isAcceptableOrUnknown(
          data['global_collection_id']!,
          _globalCollectionIdMeta,
        ),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('intro')) {
      context.handle(
        _introMeta,
        intro.isAcceptableOrUnknown(data['intro']!, _introMeta),
      );
    }
    if (data.containsKey('artwork_url')) {
      context.handle(
        _artworkUrlMeta,
        artworkUrl.isAcceptableOrUnknown(data['artwork_url']!, _artworkUrlMeta),
      );
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    if (data.containsKey('list_type')) {
      context.handle(
        _listTypeMeta,
        listType.isAcceptableOrUnknown(data['list_type']!, _listTypeMeta),
      );
    }
    if (data.containsKey('creator_user_id')) {
      context.handle(
        _creatorUserIdMeta,
        creatorUserId.isAcceptableOrUnknown(
          data['creator_user_id']!,
          _creatorUserIdMeta,
        ),
      );
    }
    if (data.containsKey('creator_name')) {
      context.handle(
        _creatorNameMeta,
        creatorName.isAcceptableOrUnknown(
          data['creator_name']!,
          _creatorNameMeta,
        ),
      );
    }
    if (data.containsKey('is_private')) {
      context.handle(
        _isPrivateMeta,
        isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta),
      );
    }
    if (data.containsKey('is_my_favorite')) {
      context.handle(
        _isMyFavoriteMeta,
        isMyFavorite.isAcceptableOrUnknown(
          data['is_my_favorite']!,
          _isMyFavoriteMeta,
        ),
      );
    }
    if (data.containsKey('is_default_collect')) {
      context.handle(
        _isDefaultCollectMeta,
        isDefaultCollect.isAcceptableOrUnknown(
          data['is_default_collect']!,
          _isDefaultCollectMeta,
        ),
      );
    }
    if (data.containsKey('tracks_loaded')) {
      context.handle(
        _tracksLoadedMeta,
        tracksLoaded.isAcceptableOrUnknown(
          data['tracks_loaded']!,
          _tracksLoadedMeta,
        ),
      );
    }
    if (data.containsKey('track_snapshot_count')) {
      context.handle(
        _trackSnapshotCountMeta,
        trackSnapshotCount.isAcceptableOrUnknown(
          data['track_snapshot_count']!,
          _trackSnapshotCountMeta,
        ),
      );
    }
    if (data.containsKey('tracks_updated_at')) {
      context.handle(
        _tracksUpdatedAtMeta,
        tracksUpdatedAt.isAcceptableOrUnknown(
          data['tracks_updated_at']!,
          _tracksUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('full_snapshot_updated_at')) {
      context.handle(
        _fullSnapshotUpdatedAtMeta,
        fullSnapshotUpdatedAt.isAcceptableOrUnknown(
          data['full_snapshot_updated_at']!,
          _fullSnapshotUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('remote_sort')) {
      context.handle(
        _remoteSortMeta,
        remoteSort.isAcceptableOrUnknown(data['remote_sort']!, _remoteSortMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  StoredPlaylist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredPlaylist(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      remoteListId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_list_id'],
      ),
      globalCollectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}global_collection_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      intro: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}intro'],
      ),
      artworkUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_url'],
      ),
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      listType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}list_type'],
      ),
      creatorUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}creator_user_id'],
      ),
      creatorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creator_name'],
      ),
      isPrivate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_private'],
      )!,
      isMyFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_my_favorite'],
      )!,
      isDefaultCollect: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_collect'],
      )!,
      tracksLoaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tracks_loaded'],
      )!,
      trackSnapshotCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_snapshot_count'],
      ),
      tracksUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}tracks_updated_at'],
      ),
      fullSnapshotUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}full_snapshot_updated_at'],
      ),
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      remoteSort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_sort'],
      ),
    );
  }

  @override
  $StoredPlaylistsTable createAlias(String alias) {
    return $StoredPlaylistsTable(attachedDatabase, alias);
  }
}

class StoredPlaylist extends DataClass implements Insertable<StoredPlaylist> {
  final String localId;
  final int? remoteListId;
  final String? globalCollectionId;
  final String name;
  final String? intro;
  final String? artworkUrl;
  final int count;
  final int? listType;
  final int? creatorUserId;
  final String? creatorName;
  final bool isPrivate;
  final bool isMyFavorite;
  final bool isDefaultCollect;
  final bool tracksLoaded;
  final int? trackSnapshotCount;
  final DateTime? tracksUpdatedAt;
  final DateTime? fullSnapshotUpdatedAt;
  final String? tags;
  final int sortOrder;

  /// Cloud creation/edit time (schema v8). Null for rows written before the
  /// migration and for lists the server omits them on.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Upstream display rank; `0` is valid and sits on the newest side.
  final int? remoteSort;
  const StoredPlaylist({
    required this.localId,
    this.remoteListId,
    this.globalCollectionId,
    required this.name,
    this.intro,
    this.artworkUrl,
    required this.count,
    this.listType,
    this.creatorUserId,
    this.creatorName,
    required this.isPrivate,
    required this.isMyFavorite,
    required this.isDefaultCollect,
    required this.tracksLoaded,
    this.trackSnapshotCount,
    this.tracksUpdatedAt,
    this.fullSnapshotUpdatedAt,
    this.tags,
    required this.sortOrder,
    this.createdAt,
    this.updatedAt,
    this.remoteSort,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    if (!nullToAbsent || remoteListId != null) {
      map['remote_list_id'] = Variable<int>(remoteListId);
    }
    if (!nullToAbsent || globalCollectionId != null) {
      map['global_collection_id'] = Variable<String>(globalCollectionId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || intro != null) {
      map['intro'] = Variable<String>(intro);
    }
    if (!nullToAbsent || artworkUrl != null) {
      map['artwork_url'] = Variable<String>(artworkUrl);
    }
    map['count'] = Variable<int>(count);
    if (!nullToAbsent || listType != null) {
      map['list_type'] = Variable<int>(listType);
    }
    if (!nullToAbsent || creatorUserId != null) {
      map['creator_user_id'] = Variable<int>(creatorUserId);
    }
    if (!nullToAbsent || creatorName != null) {
      map['creator_name'] = Variable<String>(creatorName);
    }
    map['is_private'] = Variable<bool>(isPrivate);
    map['is_my_favorite'] = Variable<bool>(isMyFavorite);
    map['is_default_collect'] = Variable<bool>(isDefaultCollect);
    map['tracks_loaded'] = Variable<bool>(tracksLoaded);
    if (!nullToAbsent || trackSnapshotCount != null) {
      map['track_snapshot_count'] = Variable<int>(trackSnapshotCount);
    }
    if (!nullToAbsent || tracksUpdatedAt != null) {
      map['tracks_updated_at'] = Variable<DateTime>(tracksUpdatedAt);
    }
    if (!nullToAbsent || fullSnapshotUpdatedAt != null) {
      map['full_snapshot_updated_at'] = Variable<DateTime>(
        fullSnapshotUpdatedAt,
      );
    }
    if (!nullToAbsent || tags != null) {
      map['tags'] = Variable<String>(tags);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    if (!nullToAbsent || remoteSort != null) {
      map['remote_sort'] = Variable<int>(remoteSort);
    }
    return map;
  }

  StoredPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return StoredPlaylistsCompanion(
      localId: Value(localId),
      remoteListId: remoteListId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteListId),
      globalCollectionId: globalCollectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(globalCollectionId),
      name: Value(name),
      intro: intro == null && nullToAbsent
          ? const Value.absent()
          : Value(intro),
      artworkUrl: artworkUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkUrl),
      count: Value(count),
      listType: listType == null && nullToAbsent
          ? const Value.absent()
          : Value(listType),
      creatorUserId: creatorUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(creatorUserId),
      creatorName: creatorName == null && nullToAbsent
          ? const Value.absent()
          : Value(creatorName),
      isPrivate: Value(isPrivate),
      isMyFavorite: Value(isMyFavorite),
      isDefaultCollect: Value(isDefaultCollect),
      tracksLoaded: Value(tracksLoaded),
      trackSnapshotCount: trackSnapshotCount == null && nullToAbsent
          ? const Value.absent()
          : Value(trackSnapshotCount),
      tracksUpdatedAt: tracksUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(tracksUpdatedAt),
      fullSnapshotUpdatedAt: fullSnapshotUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(fullSnapshotUpdatedAt),
      tags: tags == null && nullToAbsent ? const Value.absent() : Value(tags),
      sortOrder: Value(sortOrder),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      remoteSort: remoteSort == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteSort),
    );
  }

  factory StoredPlaylist.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredPlaylist(
      localId: serializer.fromJson<String>(json['localId']),
      remoteListId: serializer.fromJson<int?>(json['remoteListId']),
      globalCollectionId: serializer.fromJson<String?>(
        json['globalCollectionId'],
      ),
      name: serializer.fromJson<String>(json['name']),
      intro: serializer.fromJson<String?>(json['intro']),
      artworkUrl: serializer.fromJson<String?>(json['artworkUrl']),
      count: serializer.fromJson<int>(json['count']),
      listType: serializer.fromJson<int?>(json['listType']),
      creatorUserId: serializer.fromJson<int?>(json['creatorUserId']),
      creatorName: serializer.fromJson<String?>(json['creatorName']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      isMyFavorite: serializer.fromJson<bool>(json['isMyFavorite']),
      isDefaultCollect: serializer.fromJson<bool>(json['isDefaultCollect']),
      tracksLoaded: serializer.fromJson<bool>(json['tracksLoaded']),
      trackSnapshotCount: serializer.fromJson<int?>(json['trackSnapshotCount']),
      tracksUpdatedAt: serializer.fromJson<DateTime?>(json['tracksUpdatedAt']),
      fullSnapshotUpdatedAt: serializer.fromJson<DateTime?>(
        json['fullSnapshotUpdatedAt'],
      ),
      tags: serializer.fromJson<String?>(json['tags']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      remoteSort: serializer.fromJson<int?>(json['remoteSort']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'remoteListId': serializer.toJson<int?>(remoteListId),
      'globalCollectionId': serializer.toJson<String?>(globalCollectionId),
      'name': serializer.toJson<String>(name),
      'intro': serializer.toJson<String?>(intro),
      'artworkUrl': serializer.toJson<String?>(artworkUrl),
      'count': serializer.toJson<int>(count),
      'listType': serializer.toJson<int?>(listType),
      'creatorUserId': serializer.toJson<int?>(creatorUserId),
      'creatorName': serializer.toJson<String?>(creatorName),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'isMyFavorite': serializer.toJson<bool>(isMyFavorite),
      'isDefaultCollect': serializer.toJson<bool>(isDefaultCollect),
      'tracksLoaded': serializer.toJson<bool>(tracksLoaded),
      'trackSnapshotCount': serializer.toJson<int?>(trackSnapshotCount),
      'tracksUpdatedAt': serializer.toJson<DateTime?>(tracksUpdatedAt),
      'fullSnapshotUpdatedAt': serializer.toJson<DateTime?>(
        fullSnapshotUpdatedAt,
      ),
      'tags': serializer.toJson<String?>(tags),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'remoteSort': serializer.toJson<int?>(remoteSort),
    };
  }

  StoredPlaylist copyWith({
    String? localId,
    Value<int?> remoteListId = const Value.absent(),
    Value<String?> globalCollectionId = const Value.absent(),
    String? name,
    Value<String?> intro = const Value.absent(),
    Value<String?> artworkUrl = const Value.absent(),
    int? count,
    Value<int?> listType = const Value.absent(),
    Value<int?> creatorUserId = const Value.absent(),
    Value<String?> creatorName = const Value.absent(),
    bool? isPrivate,
    bool? isMyFavorite,
    bool? isDefaultCollect,
    bool? tracksLoaded,
    Value<int?> trackSnapshotCount = const Value.absent(),
    Value<DateTime?> tracksUpdatedAt = const Value.absent(),
    Value<DateTime?> fullSnapshotUpdatedAt = const Value.absent(),
    Value<String?> tags = const Value.absent(),
    int? sortOrder,
    Value<DateTime?> createdAt = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    Value<int?> remoteSort = const Value.absent(),
  }) => StoredPlaylist(
    localId: localId ?? this.localId,
    remoteListId: remoteListId.present ? remoteListId.value : this.remoteListId,
    globalCollectionId: globalCollectionId.present
        ? globalCollectionId.value
        : this.globalCollectionId,
    name: name ?? this.name,
    intro: intro.present ? intro.value : this.intro,
    artworkUrl: artworkUrl.present ? artworkUrl.value : this.artworkUrl,
    count: count ?? this.count,
    listType: listType.present ? listType.value : this.listType,
    creatorUserId: creatorUserId.present
        ? creatorUserId.value
        : this.creatorUserId,
    creatorName: creatorName.present ? creatorName.value : this.creatorName,
    isPrivate: isPrivate ?? this.isPrivate,
    isMyFavorite: isMyFavorite ?? this.isMyFavorite,
    isDefaultCollect: isDefaultCollect ?? this.isDefaultCollect,
    tracksLoaded: tracksLoaded ?? this.tracksLoaded,
    trackSnapshotCount: trackSnapshotCount.present
        ? trackSnapshotCount.value
        : this.trackSnapshotCount,
    tracksUpdatedAt: tracksUpdatedAt.present
        ? tracksUpdatedAt.value
        : this.tracksUpdatedAt,
    fullSnapshotUpdatedAt: fullSnapshotUpdatedAt.present
        ? fullSnapshotUpdatedAt.value
        : this.fullSnapshotUpdatedAt,
    tags: tags.present ? tags.value : this.tags,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    remoteSort: remoteSort.present ? remoteSort.value : this.remoteSort,
  );
  StoredPlaylist copyWithCompanion(StoredPlaylistsCompanion data) {
    return StoredPlaylist(
      localId: data.localId.present ? data.localId.value : this.localId,
      remoteListId: data.remoteListId.present
          ? data.remoteListId.value
          : this.remoteListId,
      globalCollectionId: data.globalCollectionId.present
          ? data.globalCollectionId.value
          : this.globalCollectionId,
      name: data.name.present ? data.name.value : this.name,
      intro: data.intro.present ? data.intro.value : this.intro,
      artworkUrl: data.artworkUrl.present
          ? data.artworkUrl.value
          : this.artworkUrl,
      count: data.count.present ? data.count.value : this.count,
      listType: data.listType.present ? data.listType.value : this.listType,
      creatorUserId: data.creatorUserId.present
          ? data.creatorUserId.value
          : this.creatorUserId,
      creatorName: data.creatorName.present
          ? data.creatorName.value
          : this.creatorName,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      isMyFavorite: data.isMyFavorite.present
          ? data.isMyFavorite.value
          : this.isMyFavorite,
      isDefaultCollect: data.isDefaultCollect.present
          ? data.isDefaultCollect.value
          : this.isDefaultCollect,
      tracksLoaded: data.tracksLoaded.present
          ? data.tracksLoaded.value
          : this.tracksLoaded,
      trackSnapshotCount: data.trackSnapshotCount.present
          ? data.trackSnapshotCount.value
          : this.trackSnapshotCount,
      tracksUpdatedAt: data.tracksUpdatedAt.present
          ? data.tracksUpdatedAt.value
          : this.tracksUpdatedAt,
      fullSnapshotUpdatedAt: data.fullSnapshotUpdatedAt.present
          ? data.fullSnapshotUpdatedAt.value
          : this.fullSnapshotUpdatedAt,
      tags: data.tags.present ? data.tags.value : this.tags,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      remoteSort: data.remoteSort.present
          ? data.remoteSort.value
          : this.remoteSort,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaylist(')
          ..write('localId: $localId, ')
          ..write('remoteListId: $remoteListId, ')
          ..write('globalCollectionId: $globalCollectionId, ')
          ..write('name: $name, ')
          ..write('intro: $intro, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('count: $count, ')
          ..write('listType: $listType, ')
          ..write('creatorUserId: $creatorUserId, ')
          ..write('creatorName: $creatorName, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('isMyFavorite: $isMyFavorite, ')
          ..write('isDefaultCollect: $isDefaultCollect, ')
          ..write('tracksLoaded: $tracksLoaded, ')
          ..write('trackSnapshotCount: $trackSnapshotCount, ')
          ..write('tracksUpdatedAt: $tracksUpdatedAt, ')
          ..write('fullSnapshotUpdatedAt: $fullSnapshotUpdatedAt, ')
          ..write('tags: $tags, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('remoteSort: $remoteSort')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    localId,
    remoteListId,
    globalCollectionId,
    name,
    intro,
    artworkUrl,
    count,
    listType,
    creatorUserId,
    creatorName,
    isPrivate,
    isMyFavorite,
    isDefaultCollect,
    tracksLoaded,
    trackSnapshotCount,
    tracksUpdatedAt,
    fullSnapshotUpdatedAt,
    tags,
    sortOrder,
    createdAt,
    updatedAt,
    remoteSort,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredPlaylist &&
          other.localId == this.localId &&
          other.remoteListId == this.remoteListId &&
          other.globalCollectionId == this.globalCollectionId &&
          other.name == this.name &&
          other.intro == this.intro &&
          other.artworkUrl == this.artworkUrl &&
          other.count == this.count &&
          other.listType == this.listType &&
          other.creatorUserId == this.creatorUserId &&
          other.creatorName == this.creatorName &&
          other.isPrivate == this.isPrivate &&
          other.isMyFavorite == this.isMyFavorite &&
          other.isDefaultCollect == this.isDefaultCollect &&
          other.tracksLoaded == this.tracksLoaded &&
          other.trackSnapshotCount == this.trackSnapshotCount &&
          other.tracksUpdatedAt == this.tracksUpdatedAt &&
          other.fullSnapshotUpdatedAt == this.fullSnapshotUpdatedAt &&
          other.tags == this.tags &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.remoteSort == this.remoteSort);
}

class StoredPlaylistsCompanion extends UpdateCompanion<StoredPlaylist> {
  final Value<String> localId;
  final Value<int?> remoteListId;
  final Value<String?> globalCollectionId;
  final Value<String> name;
  final Value<String?> intro;
  final Value<String?> artworkUrl;
  final Value<int> count;
  final Value<int?> listType;
  final Value<int?> creatorUserId;
  final Value<String?> creatorName;
  final Value<bool> isPrivate;
  final Value<bool> isMyFavorite;
  final Value<bool> isDefaultCollect;
  final Value<bool> tracksLoaded;
  final Value<int?> trackSnapshotCount;
  final Value<DateTime?> tracksUpdatedAt;
  final Value<DateTime?> fullSnapshotUpdatedAt;
  final Value<String?> tags;
  final Value<int> sortOrder;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int?> remoteSort;
  final Value<int> rowid;
  const StoredPlaylistsCompanion({
    this.localId = const Value.absent(),
    this.remoteListId = const Value.absent(),
    this.globalCollectionId = const Value.absent(),
    this.name = const Value.absent(),
    this.intro = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.count = const Value.absent(),
    this.listType = const Value.absent(),
    this.creatorUserId = const Value.absent(),
    this.creatorName = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.isMyFavorite = const Value.absent(),
    this.isDefaultCollect = const Value.absent(),
    this.tracksLoaded = const Value.absent(),
    this.trackSnapshotCount = const Value.absent(),
    this.tracksUpdatedAt = const Value.absent(),
    this.fullSnapshotUpdatedAt = const Value.absent(),
    this.tags = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.remoteSort = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoredPlaylistsCompanion.insert({
    required String localId,
    this.remoteListId = const Value.absent(),
    this.globalCollectionId = const Value.absent(),
    required String name,
    this.intro = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.count = const Value.absent(),
    this.listType = const Value.absent(),
    this.creatorUserId = const Value.absent(),
    this.creatorName = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.isMyFavorite = const Value.absent(),
    this.isDefaultCollect = const Value.absent(),
    this.tracksLoaded = const Value.absent(),
    this.trackSnapshotCount = const Value.absent(),
    this.tracksUpdatedAt = const Value.absent(),
    this.fullSnapshotUpdatedAt = const Value.absent(),
    this.tags = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.remoteSort = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       name = Value(name);
  static Insertable<StoredPlaylist> custom({
    Expression<String>? localId,
    Expression<int>? remoteListId,
    Expression<String>? globalCollectionId,
    Expression<String>? name,
    Expression<String>? intro,
    Expression<String>? artworkUrl,
    Expression<int>? count,
    Expression<int>? listType,
    Expression<int>? creatorUserId,
    Expression<String>? creatorName,
    Expression<bool>? isPrivate,
    Expression<bool>? isMyFavorite,
    Expression<bool>? isDefaultCollect,
    Expression<bool>? tracksLoaded,
    Expression<int>? trackSnapshotCount,
    Expression<DateTime>? tracksUpdatedAt,
    Expression<DateTime>? fullSnapshotUpdatedAt,
    Expression<String>? tags,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? remoteSort,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (remoteListId != null) 'remote_list_id': remoteListId,
      if (globalCollectionId != null)
        'global_collection_id': globalCollectionId,
      if (name != null) 'name': name,
      if (intro != null) 'intro': intro,
      if (artworkUrl != null) 'artwork_url': artworkUrl,
      if (count != null) 'count': count,
      if (listType != null) 'list_type': listType,
      if (creatorUserId != null) 'creator_user_id': creatorUserId,
      if (creatorName != null) 'creator_name': creatorName,
      if (isPrivate != null) 'is_private': isPrivate,
      if (isMyFavorite != null) 'is_my_favorite': isMyFavorite,
      if (isDefaultCollect != null) 'is_default_collect': isDefaultCollect,
      if (tracksLoaded != null) 'tracks_loaded': tracksLoaded,
      if (trackSnapshotCount != null)
        'track_snapshot_count': trackSnapshotCount,
      if (tracksUpdatedAt != null) 'tracks_updated_at': tracksUpdatedAt,
      if (fullSnapshotUpdatedAt != null)
        'full_snapshot_updated_at': fullSnapshotUpdatedAt,
      if (tags != null) 'tags': tags,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (remoteSort != null) 'remote_sort': remoteSort,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoredPlaylistsCompanion copyWith({
    Value<String>? localId,
    Value<int?>? remoteListId,
    Value<String?>? globalCollectionId,
    Value<String>? name,
    Value<String?>? intro,
    Value<String?>? artworkUrl,
    Value<int>? count,
    Value<int?>? listType,
    Value<int?>? creatorUserId,
    Value<String?>? creatorName,
    Value<bool>? isPrivate,
    Value<bool>? isMyFavorite,
    Value<bool>? isDefaultCollect,
    Value<bool>? tracksLoaded,
    Value<int?>? trackSnapshotCount,
    Value<DateTime?>? tracksUpdatedAt,
    Value<DateTime?>? fullSnapshotUpdatedAt,
    Value<String?>? tags,
    Value<int>? sortOrder,
    Value<DateTime?>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<int?>? remoteSort,
    Value<int>? rowid,
  }) {
    return StoredPlaylistsCompanion(
      localId: localId ?? this.localId,
      remoteListId: remoteListId ?? this.remoteListId,
      globalCollectionId: globalCollectionId ?? this.globalCollectionId,
      name: name ?? this.name,
      intro: intro ?? this.intro,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      count: count ?? this.count,
      listType: listType ?? this.listType,
      creatorUserId: creatorUserId ?? this.creatorUserId,
      creatorName: creatorName ?? this.creatorName,
      isPrivate: isPrivate ?? this.isPrivate,
      isMyFavorite: isMyFavorite ?? this.isMyFavorite,
      isDefaultCollect: isDefaultCollect ?? this.isDefaultCollect,
      tracksLoaded: tracksLoaded ?? this.tracksLoaded,
      trackSnapshotCount: trackSnapshotCount ?? this.trackSnapshotCount,
      tracksUpdatedAt: tracksUpdatedAt ?? this.tracksUpdatedAt,
      fullSnapshotUpdatedAt:
          fullSnapshotUpdatedAt ?? this.fullSnapshotUpdatedAt,
      tags: tags ?? this.tags,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      remoteSort: remoteSort ?? this.remoteSort,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (remoteListId.present) {
      map['remote_list_id'] = Variable<int>(remoteListId.value);
    }
    if (globalCollectionId.present) {
      map['global_collection_id'] = Variable<String>(globalCollectionId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (intro.present) {
      map['intro'] = Variable<String>(intro.value);
    }
    if (artworkUrl.present) {
      map['artwork_url'] = Variable<String>(artworkUrl.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (listType.present) {
      map['list_type'] = Variable<int>(listType.value);
    }
    if (creatorUserId.present) {
      map['creator_user_id'] = Variable<int>(creatorUserId.value);
    }
    if (creatorName.present) {
      map['creator_name'] = Variable<String>(creatorName.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (isMyFavorite.present) {
      map['is_my_favorite'] = Variable<bool>(isMyFavorite.value);
    }
    if (isDefaultCollect.present) {
      map['is_default_collect'] = Variable<bool>(isDefaultCollect.value);
    }
    if (tracksLoaded.present) {
      map['tracks_loaded'] = Variable<bool>(tracksLoaded.value);
    }
    if (trackSnapshotCount.present) {
      map['track_snapshot_count'] = Variable<int>(trackSnapshotCount.value);
    }
    if (tracksUpdatedAt.present) {
      map['tracks_updated_at'] = Variable<DateTime>(tracksUpdatedAt.value);
    }
    if (fullSnapshotUpdatedAt.present) {
      map['full_snapshot_updated_at'] = Variable<DateTime>(
        fullSnapshotUpdatedAt.value,
      );
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (remoteSort.present) {
      map['remote_sort'] = Variable<int>(remoteSort.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaylistsCompanion(')
          ..write('localId: $localId, ')
          ..write('remoteListId: $remoteListId, ')
          ..write('globalCollectionId: $globalCollectionId, ')
          ..write('name: $name, ')
          ..write('intro: $intro, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('count: $count, ')
          ..write('listType: $listType, ')
          ..write('creatorUserId: $creatorUserId, ')
          ..write('creatorName: $creatorName, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('isMyFavorite: $isMyFavorite, ')
          ..write('isDefaultCollect: $isDefaultCollect, ')
          ..write('tracksLoaded: $tracksLoaded, ')
          ..write('trackSnapshotCount: $trackSnapshotCount, ')
          ..write('tracksUpdatedAt: $tracksUpdatedAt, ')
          ..write('fullSnapshotUpdatedAt: $fullSnapshotUpdatedAt, ')
          ..write('tags: $tags, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('remoteSort: $remoteSort, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibraryPinsTable extends LibraryPins
    with TableInfo<$LibraryPinsTable, LibraryPin> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryPinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playlistLocalIdMeta = const VerificationMeta(
    'playlistLocalId',
  );
  @override
  late final GeneratedColumn<String> playlistLocalId = GeneratedColumn<String>(
    'playlist_local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, playlistLocalId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_pins';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryPin> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('playlist_local_id')) {
      context.handle(
        _playlistLocalIdMeta,
        playlistLocalId.isAcceptableOrUnknown(
          data['playlist_local_id']!,
          _playlistLocalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_playlistLocalIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, playlistLocalId};
  @override
  LibraryPin map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryPin(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      playlistLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playlist_local_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $LibraryPinsTable createAlias(String alias) {
    return $LibraryPinsTable(attachedDatabase, alias);
  }
}

class LibraryPin extends DataClass implements Insertable<LibraryPin> {
  final int userId;
  final String playlistLocalId;
  final int position;
  const LibraryPin({
    required this.userId,
    required this.playlistLocalId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['playlist_local_id'] = Variable<String>(playlistLocalId);
    map['position'] = Variable<int>(position);
    return map;
  }

  LibraryPinsCompanion toCompanion(bool nullToAbsent) {
    return LibraryPinsCompanion(
      userId: Value(userId),
      playlistLocalId: Value(playlistLocalId),
      position: Value(position),
    );
  }

  factory LibraryPin.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryPin(
      userId: serializer.fromJson<int>(json['userId']),
      playlistLocalId: serializer.fromJson<String>(json['playlistLocalId']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'playlistLocalId': serializer.toJson<String>(playlistLocalId),
      'position': serializer.toJson<int>(position),
    };
  }

  LibraryPin copyWith({int? userId, String? playlistLocalId, int? position}) =>
      LibraryPin(
        userId: userId ?? this.userId,
        playlistLocalId: playlistLocalId ?? this.playlistLocalId,
        position: position ?? this.position,
      );
  LibraryPin copyWithCompanion(LibraryPinsCompanion data) {
    return LibraryPin(
      userId: data.userId.present ? data.userId.value : this.userId,
      playlistLocalId: data.playlistLocalId.present
          ? data.playlistLocalId.value
          : this.playlistLocalId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryPin(')
          ..write('userId: $userId, ')
          ..write('playlistLocalId: $playlistLocalId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, playlistLocalId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryPin &&
          other.userId == this.userId &&
          other.playlistLocalId == this.playlistLocalId &&
          other.position == this.position);
}

class LibraryPinsCompanion extends UpdateCompanion<LibraryPin> {
  final Value<int> userId;
  final Value<String> playlistLocalId;
  final Value<int> position;
  final Value<int> rowid;
  const LibraryPinsCompanion({
    this.userId = const Value.absent(),
    this.playlistLocalId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryPinsCompanion.insert({
    required int userId,
    required String playlistLocalId,
    required int position,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       playlistLocalId = Value(playlistLocalId),
       position = Value(position);
  static Insertable<LibraryPin> custom({
    Expression<int>? userId,
    Expression<String>? playlistLocalId,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (playlistLocalId != null) 'playlist_local_id': playlistLocalId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryPinsCompanion copyWith({
    Value<int>? userId,
    Value<String>? playlistLocalId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return LibraryPinsCompanion(
      userId: userId ?? this.userId,
      playlistLocalId: playlistLocalId ?? this.playlistLocalId,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (playlistLocalId.present) {
      map['playlist_local_id'] = Variable<String>(playlistLocalId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryPinsCompanion(')
          ..write('userId: $userId, ')
          ..write('playlistLocalId: $playlistLocalId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoredPlaylistTracksTable extends StoredPlaylistTracks
    with TableInfo<$StoredPlaylistTracksTable, StoredPlaylistTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredPlaylistTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _playlistLocalIdMeta = const VerificationMeta(
    'playlistLocalId',
  );
  @override
  late final GeneratedColumn<String> playlistLocalId = GeneratedColumn<String>(
    'playlist_local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<int> fileId = GeneratedColumn<int>(
    'file_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectTimeSecsMeta = const VerificationMeta(
    'collectTimeSecs',
  );
  @override
  late final GeneratedColumn<int> collectTimeSecs = GeneratedColumn<int>(
    'collect_time_secs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    playlistLocalId,
    songId,
    fileId,
    collectTimeSecs,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_playlist_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredPlaylistTrack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('playlist_local_id')) {
      context.handle(
        _playlistLocalIdMeta,
        playlistLocalId.isAcceptableOrUnknown(
          data['playlist_local_id']!,
          _playlistLocalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_playlistLocalIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    }
    if (data.containsKey('collect_time_secs')) {
      context.handle(
        _collectTimeSecsMeta,
        collectTimeSecs.isAcceptableOrUnknown(
          data['collect_time_secs']!,
          _collectTimeSecsMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {playlistLocalId, songId};
  @override
  StoredPlaylistTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredPlaylistTrack(
      playlistLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playlist_local_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_id'],
      ),
      collectTimeSecs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collect_time_secs'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $StoredPlaylistTracksTable createAlias(String alias) {
    return $StoredPlaylistTracksTable(attachedDatabase, alias);
  }
}

class StoredPlaylistTrack extends DataClass
    implements Insertable<StoredPlaylistTrack> {
  final String playlistLocalId;
  final String songId;
  final int? fileId;
  final int? collectTimeSecs;
  final int position;
  const StoredPlaylistTrack({
    required this.playlistLocalId,
    required this.songId,
    this.fileId,
    this.collectTimeSecs,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['playlist_local_id'] = Variable<String>(playlistLocalId);
    map['song_id'] = Variable<String>(songId);
    if (!nullToAbsent || fileId != null) {
      map['file_id'] = Variable<int>(fileId);
    }
    if (!nullToAbsent || collectTimeSecs != null) {
      map['collect_time_secs'] = Variable<int>(collectTimeSecs);
    }
    map['position'] = Variable<int>(position);
    return map;
  }

  StoredPlaylistTracksCompanion toCompanion(bool nullToAbsent) {
    return StoredPlaylistTracksCompanion(
      playlistLocalId: Value(playlistLocalId),
      songId: Value(songId),
      fileId: fileId == null && nullToAbsent
          ? const Value.absent()
          : Value(fileId),
      collectTimeSecs: collectTimeSecs == null && nullToAbsent
          ? const Value.absent()
          : Value(collectTimeSecs),
      position: Value(position),
    );
  }

  factory StoredPlaylistTrack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredPlaylistTrack(
      playlistLocalId: serializer.fromJson<String>(json['playlistLocalId']),
      songId: serializer.fromJson<String>(json['songId']),
      fileId: serializer.fromJson<int?>(json['fileId']),
      collectTimeSecs: serializer.fromJson<int?>(json['collectTimeSecs']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'playlistLocalId': serializer.toJson<String>(playlistLocalId),
      'songId': serializer.toJson<String>(songId),
      'fileId': serializer.toJson<int?>(fileId),
      'collectTimeSecs': serializer.toJson<int?>(collectTimeSecs),
      'position': serializer.toJson<int>(position),
    };
  }

  StoredPlaylistTrack copyWith({
    String? playlistLocalId,
    String? songId,
    Value<int?> fileId = const Value.absent(),
    Value<int?> collectTimeSecs = const Value.absent(),
    int? position,
  }) => StoredPlaylistTrack(
    playlistLocalId: playlistLocalId ?? this.playlistLocalId,
    songId: songId ?? this.songId,
    fileId: fileId.present ? fileId.value : this.fileId,
    collectTimeSecs: collectTimeSecs.present
        ? collectTimeSecs.value
        : this.collectTimeSecs,
    position: position ?? this.position,
  );
  StoredPlaylistTrack copyWithCompanion(StoredPlaylistTracksCompanion data) {
    return StoredPlaylistTrack(
      playlistLocalId: data.playlistLocalId.present
          ? data.playlistLocalId.value
          : this.playlistLocalId,
      songId: data.songId.present ? data.songId.value : this.songId,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      collectTimeSecs: data.collectTimeSecs.present
          ? data.collectTimeSecs.value
          : this.collectTimeSecs,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaylistTrack(')
          ..write('playlistLocalId: $playlistLocalId, ')
          ..write('songId: $songId, ')
          ..write('fileId: $fileId, ')
          ..write('collectTimeSecs: $collectTimeSecs, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(playlistLocalId, songId, fileId, collectTimeSecs, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredPlaylistTrack &&
          other.playlistLocalId == this.playlistLocalId &&
          other.songId == this.songId &&
          other.fileId == this.fileId &&
          other.collectTimeSecs == this.collectTimeSecs &&
          other.position == this.position);
}

class StoredPlaylistTracksCompanion
    extends UpdateCompanion<StoredPlaylistTrack> {
  final Value<String> playlistLocalId;
  final Value<String> songId;
  final Value<int?> fileId;
  final Value<int?> collectTimeSecs;
  final Value<int> position;
  final Value<int> rowid;
  const StoredPlaylistTracksCompanion({
    this.playlistLocalId = const Value.absent(),
    this.songId = const Value.absent(),
    this.fileId = const Value.absent(),
    this.collectTimeSecs = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoredPlaylistTracksCompanion.insert({
    required String playlistLocalId,
    required String songId,
    this.fileId = const Value.absent(),
    this.collectTimeSecs = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : playlistLocalId = Value(playlistLocalId),
       songId = Value(songId);
  static Insertable<StoredPlaylistTrack> custom({
    Expression<String>? playlistLocalId,
    Expression<String>? songId,
    Expression<int>? fileId,
    Expression<int>? collectTimeSecs,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (playlistLocalId != null) 'playlist_local_id': playlistLocalId,
      if (songId != null) 'song_id': songId,
      if (fileId != null) 'file_id': fileId,
      if (collectTimeSecs != null) 'collect_time_secs': collectTimeSecs,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoredPlaylistTracksCompanion copyWith({
    Value<String>? playlistLocalId,
    Value<String>? songId,
    Value<int?>? fileId,
    Value<int?>? collectTimeSecs,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return StoredPlaylistTracksCompanion(
      playlistLocalId: playlistLocalId ?? this.playlistLocalId,
      songId: songId ?? this.songId,
      fileId: fileId ?? this.fileId,
      collectTimeSecs: collectTimeSecs ?? this.collectTimeSecs,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (playlistLocalId.present) {
      map['playlist_local_id'] = Variable<String>(playlistLocalId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<int>(fileId.value);
    }
    if (collectTimeSecs.present) {
      map['collect_time_secs'] = Variable<int>(collectTimeSecs.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaylistTracksCompanion(')
          ..write('playlistLocalId: $playlistLocalId, ')
          ..write('songId: $songId, ')
          ..write('fileId: $fileId, ')
          ..write('collectTimeSecs: $collectTimeSecs, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibrarySyncStatesTable extends LibrarySyncStates
    with TableInfo<$LibrarySyncStatesTable, LibrarySyncState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibrarySyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonIdMeta = const VerificationMeta(
    'singletonId',
  );
  @override
  late final GeneratedColumn<int> singletonId = GeneratedColumn<int>(
    'singleton_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baselineCompleteMeta = const VerificationMeta(
    'baselineComplete',
  );
  @override
  late final GeneratedColumn<bool> baselineComplete = GeneratedColumn<bool>(
    'baseline_complete',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("baseline_complete" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    singletonId,
    userId,
    baselineComplete,
    lastSyncedAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibrarySyncState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton_id')) {
      context.handle(
        _singletonIdMeta,
        singletonId.isAcceptableOrUnknown(
          data['singleton_id']!,
          _singletonIdMeta,
        ),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('baseline_complete')) {
      context.handle(
        _baselineCompleteMeta,
        baselineComplete.isAcceptableOrUnknown(
          data['baseline_complete']!,
          _baselineCompleteMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singletonId};
  @override
  LibrarySyncState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibrarySyncState(
      singletonId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      baselineComplete: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}baseline_complete'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $LibrarySyncStatesTable createAlias(String alias) {
    return $LibrarySyncStatesTable(attachedDatabase, alias);
  }
}

class LibrarySyncState extends DataClass
    implements Insertable<LibrarySyncState> {
  final int singletonId;
  final int userId;
  final bool baselineComplete;
  final DateTime? lastSyncedAt;
  final String? lastError;
  const LibrarySyncState({
    required this.singletonId,
    required this.userId,
    required this.baselineComplete,
    this.lastSyncedAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton_id'] = Variable<int>(singletonId);
    map['user_id'] = Variable<int>(userId);
    map['baseline_complete'] = Variable<bool>(baselineComplete);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  LibrarySyncStatesCompanion toCompanion(bool nullToAbsent) {
    return LibrarySyncStatesCompanion(
      singletonId: Value(singletonId),
      userId: Value(userId),
      baselineComplete: Value(baselineComplete),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory LibrarySyncState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibrarySyncState(
      singletonId: serializer.fromJson<int>(json['singletonId']),
      userId: serializer.fromJson<int>(json['userId']),
      baselineComplete: serializer.fromJson<bool>(json['baselineComplete']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singletonId': serializer.toJson<int>(singletonId),
      'userId': serializer.toJson<int>(userId),
      'baselineComplete': serializer.toJson<bool>(baselineComplete),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  LibrarySyncState copyWith({
    int? singletonId,
    int? userId,
    bool? baselineComplete,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => LibrarySyncState(
    singletonId: singletonId ?? this.singletonId,
    userId: userId ?? this.userId,
    baselineComplete: baselineComplete ?? this.baselineComplete,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  LibrarySyncState copyWithCompanion(LibrarySyncStatesCompanion data) {
    return LibrarySyncState(
      singletonId: data.singletonId.present
          ? data.singletonId.value
          : this.singletonId,
      userId: data.userId.present ? data.userId.value : this.userId,
      baselineComplete: data.baselineComplete.present
          ? data.baselineComplete.value
          : this.baselineComplete,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibrarySyncState(')
          ..write('singletonId: $singletonId, ')
          ..write('userId: $userId, ')
          ..write('baselineComplete: $baselineComplete, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    singletonId,
    userId,
    baselineComplete,
    lastSyncedAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibrarySyncState &&
          other.singletonId == this.singletonId &&
          other.userId == this.userId &&
          other.baselineComplete == this.baselineComplete &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.lastError == this.lastError);
}

class LibrarySyncStatesCompanion extends UpdateCompanion<LibrarySyncState> {
  final Value<int> singletonId;
  final Value<int> userId;
  final Value<bool> baselineComplete;
  final Value<DateTime?> lastSyncedAt;
  final Value<String?> lastError;
  const LibrarySyncStatesCompanion({
    this.singletonId = const Value.absent(),
    this.userId = const Value.absent(),
    this.baselineComplete = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  LibrarySyncStatesCompanion.insert({
    this.singletonId = const Value.absent(),
    required int userId,
    this.baselineComplete = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : userId = Value(userId);
  static Insertable<LibrarySyncState> custom({
    Expression<int>? singletonId,
    Expression<int>? userId,
    Expression<bool>? baselineComplete,
    Expression<DateTime>? lastSyncedAt,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (singletonId != null) 'singleton_id': singletonId,
      if (userId != null) 'user_id': userId,
      if (baselineComplete != null) 'baseline_complete': baselineComplete,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (lastError != null) 'last_error': lastError,
    });
  }

  LibrarySyncStatesCompanion copyWith({
    Value<int>? singletonId,
    Value<int>? userId,
    Value<bool>? baselineComplete,
    Value<DateTime?>? lastSyncedAt,
    Value<String?>? lastError,
  }) {
    return LibrarySyncStatesCompanion(
      singletonId: singletonId ?? this.singletonId,
      userId: userId ?? this.userId,
      baselineComplete: baselineComplete ?? this.baselineComplete,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singletonId.present) {
      map['singleton_id'] = Variable<int>(singletonId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (baselineComplete.present) {
      map['baseline_complete'] = Variable<bool>(baselineComplete.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibrarySyncStatesCompanion(')
          ..write('singletonId: $singletonId, ')
          ..write('userId: $userId, ')
          ..write('baselineComplete: $baselineComplete, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class $StoredRecommendationProfilesTable extends StoredRecommendationProfiles
    with
        TableInfo<
          $StoredRecommendationProfilesTable,
          StoredRecommendationProfile
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredRecommendationProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songKeyMeta = const VerificationMeta(
    'songKey',
  );
  @override
  late final GeneratedColumn<String> songKey = GeneratedColumn<String>(
    'song_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<int> action = GeneratedColumn<int>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _standardHashMeta = const VerificationMeta(
    'standardHash',
  );
  @override
  late final GeneratedColumn<String> standardHash = GeneratedColumn<String>(
    'standard_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mixSongIdMeta = const VerificationMeta(
    'mixSongId',
  );
  @override
  late final GeneratedColumn<int> mixSongId = GeneratedColumn<int>(
    'mix_song_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventTimeMsMeta = const VerificationMeta(
    'eventTimeMs',
  );
  @override
  late final GeneratedColumn<int> eventTimeMs = GeneratedColumn<int>(
    'event_time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceBitsMeta = const VerificationMeta(
    'sourceBits',
  );
  @override
  late final GeneratedColumn<int> sourceBits = GeneratedColumn<int>(
    'source_bits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    songKey,
    action,
    standardHash,
    mixSongId,
    eventTimeMs,
    count,
    sourceBits,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_recommendation_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredRecommendationProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('song_key')) {
      context.handle(
        _songKeyMeta,
        songKey.isAcceptableOrUnknown(data['song_key']!, _songKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_songKeyMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('standard_hash')) {
      context.handle(
        _standardHashMeta,
        standardHash.isAcceptableOrUnknown(
          data['standard_hash']!,
          _standardHashMeta,
        ),
      );
    }
    if (data.containsKey('mix_song_id')) {
      context.handle(
        _mixSongIdMeta,
        mixSongId.isAcceptableOrUnknown(data['mix_song_id']!, _mixSongIdMeta),
      );
    }
    if (data.containsKey('event_time_ms')) {
      context.handle(
        _eventTimeMsMeta,
        eventTimeMs.isAcceptableOrUnknown(
          data['event_time_ms']!,
          _eventTimeMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_eventTimeMsMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    if (data.containsKey('source_bits')) {
      context.handle(
        _sourceBitsMeta,
        sourceBits.isAcceptableOrUnknown(data['source_bits']!, _sourceBitsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, songKey, action};
  @override
  StoredRecommendationProfile map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredRecommendationProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      songKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_key'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}action'],
      )!,
      standardHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}standard_hash'],
      ),
      mixSongId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mix_song_id'],
      ),
      eventTimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_time_ms'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      sourceBits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_bits'],
      )!,
    );
  }

  @override
  $StoredRecommendationProfilesTable createAlias(String alias) {
    return $StoredRecommendationProfilesTable(attachedDatabase, alias);
  }
}

class StoredRecommendationProfile extends DataClass
    implements Insertable<StoredRecommendationProfile> {
  final int userId;
  final String songKey;
  final int action;
  final String? standardHash;
  final int? mixSongId;
  final int eventTimeMs;
  final int count;
  final int sourceBits;
  const StoredRecommendationProfile({
    required this.userId,
    required this.songKey,
    required this.action,
    this.standardHash,
    this.mixSongId,
    required this.eventTimeMs,
    required this.count,
    required this.sourceBits,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['song_key'] = Variable<String>(songKey);
    map['action'] = Variable<int>(action);
    if (!nullToAbsent || standardHash != null) {
      map['standard_hash'] = Variable<String>(standardHash);
    }
    if (!nullToAbsent || mixSongId != null) {
      map['mix_song_id'] = Variable<int>(mixSongId);
    }
    map['event_time_ms'] = Variable<int>(eventTimeMs);
    map['count'] = Variable<int>(count);
    map['source_bits'] = Variable<int>(sourceBits);
    return map;
  }

  StoredRecommendationProfilesCompanion toCompanion(bool nullToAbsent) {
    return StoredRecommendationProfilesCompanion(
      userId: Value(userId),
      songKey: Value(songKey),
      action: Value(action),
      standardHash: standardHash == null && nullToAbsent
          ? const Value.absent()
          : Value(standardHash),
      mixSongId: mixSongId == null && nullToAbsent
          ? const Value.absent()
          : Value(mixSongId),
      eventTimeMs: Value(eventTimeMs),
      count: Value(count),
      sourceBits: Value(sourceBits),
    );
  }

  factory StoredRecommendationProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredRecommendationProfile(
      userId: serializer.fromJson<int>(json['userId']),
      songKey: serializer.fromJson<String>(json['songKey']),
      action: serializer.fromJson<int>(json['action']),
      standardHash: serializer.fromJson<String?>(json['standardHash']),
      mixSongId: serializer.fromJson<int?>(json['mixSongId']),
      eventTimeMs: serializer.fromJson<int>(json['eventTimeMs']),
      count: serializer.fromJson<int>(json['count']),
      sourceBits: serializer.fromJson<int>(json['sourceBits']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'songKey': serializer.toJson<String>(songKey),
      'action': serializer.toJson<int>(action),
      'standardHash': serializer.toJson<String?>(standardHash),
      'mixSongId': serializer.toJson<int?>(mixSongId),
      'eventTimeMs': serializer.toJson<int>(eventTimeMs),
      'count': serializer.toJson<int>(count),
      'sourceBits': serializer.toJson<int>(sourceBits),
    };
  }

  StoredRecommendationProfile copyWith({
    int? userId,
    String? songKey,
    int? action,
    Value<String?> standardHash = const Value.absent(),
    Value<int?> mixSongId = const Value.absent(),
    int? eventTimeMs,
    int? count,
    int? sourceBits,
  }) => StoredRecommendationProfile(
    userId: userId ?? this.userId,
    songKey: songKey ?? this.songKey,
    action: action ?? this.action,
    standardHash: standardHash.present ? standardHash.value : this.standardHash,
    mixSongId: mixSongId.present ? mixSongId.value : this.mixSongId,
    eventTimeMs: eventTimeMs ?? this.eventTimeMs,
    count: count ?? this.count,
    sourceBits: sourceBits ?? this.sourceBits,
  );
  StoredRecommendationProfile copyWithCompanion(
    StoredRecommendationProfilesCompanion data,
  ) {
    return StoredRecommendationProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      songKey: data.songKey.present ? data.songKey.value : this.songKey,
      action: data.action.present ? data.action.value : this.action,
      standardHash: data.standardHash.present
          ? data.standardHash.value
          : this.standardHash,
      mixSongId: data.mixSongId.present ? data.mixSongId.value : this.mixSongId,
      eventTimeMs: data.eventTimeMs.present
          ? data.eventTimeMs.value
          : this.eventTimeMs,
      count: data.count.present ? data.count.value : this.count,
      sourceBits: data.sourceBits.present
          ? data.sourceBits.value
          : this.sourceBits,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredRecommendationProfile(')
          ..write('userId: $userId, ')
          ..write('songKey: $songKey, ')
          ..write('action: $action, ')
          ..write('standardHash: $standardHash, ')
          ..write('mixSongId: $mixSongId, ')
          ..write('eventTimeMs: $eventTimeMs, ')
          ..write('count: $count, ')
          ..write('sourceBits: $sourceBits')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    songKey,
    action,
    standardHash,
    mixSongId,
    eventTimeMs,
    count,
    sourceBits,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredRecommendationProfile &&
          other.userId == this.userId &&
          other.songKey == this.songKey &&
          other.action == this.action &&
          other.standardHash == this.standardHash &&
          other.mixSongId == this.mixSongId &&
          other.eventTimeMs == this.eventTimeMs &&
          other.count == this.count &&
          other.sourceBits == this.sourceBits);
}

class StoredRecommendationProfilesCompanion
    extends UpdateCompanion<StoredRecommendationProfile> {
  final Value<int> userId;
  final Value<String> songKey;
  final Value<int> action;
  final Value<String?> standardHash;
  final Value<int?> mixSongId;
  final Value<int> eventTimeMs;
  final Value<int> count;
  final Value<int> sourceBits;
  final Value<int> rowid;
  const StoredRecommendationProfilesCompanion({
    this.userId = const Value.absent(),
    this.songKey = const Value.absent(),
    this.action = const Value.absent(),
    this.standardHash = const Value.absent(),
    this.mixSongId = const Value.absent(),
    this.eventTimeMs = const Value.absent(),
    this.count = const Value.absent(),
    this.sourceBits = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoredRecommendationProfilesCompanion.insert({
    required int userId,
    required String songKey,
    required int action,
    this.standardHash = const Value.absent(),
    this.mixSongId = const Value.absent(),
    required int eventTimeMs,
    this.count = const Value.absent(),
    this.sourceBits = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       songKey = Value(songKey),
       action = Value(action),
       eventTimeMs = Value(eventTimeMs);
  static Insertable<StoredRecommendationProfile> custom({
    Expression<int>? userId,
    Expression<String>? songKey,
    Expression<int>? action,
    Expression<String>? standardHash,
    Expression<int>? mixSongId,
    Expression<int>? eventTimeMs,
    Expression<int>? count,
    Expression<int>? sourceBits,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (songKey != null) 'song_key': songKey,
      if (action != null) 'action': action,
      if (standardHash != null) 'standard_hash': standardHash,
      if (mixSongId != null) 'mix_song_id': mixSongId,
      if (eventTimeMs != null) 'event_time_ms': eventTimeMs,
      if (count != null) 'count': count,
      if (sourceBits != null) 'source_bits': sourceBits,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoredRecommendationProfilesCompanion copyWith({
    Value<int>? userId,
    Value<String>? songKey,
    Value<int>? action,
    Value<String?>? standardHash,
    Value<int?>? mixSongId,
    Value<int>? eventTimeMs,
    Value<int>? count,
    Value<int>? sourceBits,
    Value<int>? rowid,
  }) {
    return StoredRecommendationProfilesCompanion(
      userId: userId ?? this.userId,
      songKey: songKey ?? this.songKey,
      action: action ?? this.action,
      standardHash: standardHash ?? this.standardHash,
      mixSongId: mixSongId ?? this.mixSongId,
      eventTimeMs: eventTimeMs ?? this.eventTimeMs,
      count: count ?? this.count,
      sourceBits: sourceBits ?? this.sourceBits,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (songKey.present) {
      map['song_key'] = Variable<String>(songKey.value);
    }
    if (action.present) {
      map['action'] = Variable<int>(action.value);
    }
    if (standardHash.present) {
      map['standard_hash'] = Variable<String>(standardHash.value);
    }
    if (mixSongId.present) {
      map['mix_song_id'] = Variable<int>(mixSongId.value);
    }
    if (eventTimeMs.present) {
      map['event_time_ms'] = Variable<int>(eventTimeMs.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (sourceBits.present) {
      map['source_bits'] = Variable<int>(sourceBits.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredRecommendationProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('songKey: $songKey, ')
          ..write('action: $action, ')
          ..write('standardHash: $standardHash, ')
          ..write('mixSongId: $mixSongId, ')
          ..write('eventTimeMs: $eventTimeMs, ')
          ..write('count: $count, ')
          ..write('sourceBits: $sourceBits, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecommendationSyncStatesTable extends RecommendationSyncStates
    with TableInfo<$RecommendationSyncStatesTable, RecommendationSyncState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecommendationSyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<String> dayKey = GeneratedColumn<String>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _successCountMeta = const VerificationMeta(
    'successCount',
  );
  @override
  late final GeneratedColumn<int> successCount = GeneratedColumn<int>(
    'success_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAllowedAtMeta = const VerificationMeta(
    'nextAllowedAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAllowedAt =
      GeneratedColumn<DateTime>(
        'next_allowed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    dayKey,
    successCount,
    nextAllowedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recommendation_sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecommendationSyncState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('day_key')) {
      context.handle(
        _dayKeyMeta,
        dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('success_count')) {
      context.handle(
        _successCountMeta,
        successCount.isAcceptableOrUnknown(
          data['success_count']!,
          _successCountMeta,
        ),
      );
    }
    if (data.containsKey('next_allowed_at')) {
      context.handle(
        _nextAllowedAtMeta,
        nextAllowedAt.isAcceptableOrUnknown(
          data['next_allowed_at']!,
          _nextAllowedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  RecommendationSyncState map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecommendationSyncState(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_key'],
      )!,
      successCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}success_count'],
      )!,
      nextAllowedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_allowed_at'],
      ),
    );
  }

  @override
  $RecommendationSyncStatesTable createAlias(String alias) {
    return $RecommendationSyncStatesTable(attachedDatabase, alias);
  }
}

class RecommendationSyncState extends DataClass
    implements Insertable<RecommendationSyncState> {
  final int userId;
  final String dayKey;
  final int successCount;
  final DateTime? nextAllowedAt;
  const RecommendationSyncState({
    required this.userId,
    required this.dayKey,
    required this.successCount,
    this.nextAllowedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['day_key'] = Variable<String>(dayKey);
    map['success_count'] = Variable<int>(successCount);
    if (!nullToAbsent || nextAllowedAt != null) {
      map['next_allowed_at'] = Variable<DateTime>(nextAllowedAt);
    }
    return map;
  }

  RecommendationSyncStatesCompanion toCompanion(bool nullToAbsent) {
    return RecommendationSyncStatesCompanion(
      userId: Value(userId),
      dayKey: Value(dayKey),
      successCount: Value(successCount),
      nextAllowedAt: nextAllowedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAllowedAt),
    );
  }

  factory RecommendationSyncState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecommendationSyncState(
      userId: serializer.fromJson<int>(json['userId']),
      dayKey: serializer.fromJson<String>(json['dayKey']),
      successCount: serializer.fromJson<int>(json['successCount']),
      nextAllowedAt: serializer.fromJson<DateTime?>(json['nextAllowedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'dayKey': serializer.toJson<String>(dayKey),
      'successCount': serializer.toJson<int>(successCount),
      'nextAllowedAt': serializer.toJson<DateTime?>(nextAllowedAt),
    };
  }

  RecommendationSyncState copyWith({
    int? userId,
    String? dayKey,
    int? successCount,
    Value<DateTime?> nextAllowedAt = const Value.absent(),
  }) => RecommendationSyncState(
    userId: userId ?? this.userId,
    dayKey: dayKey ?? this.dayKey,
    successCount: successCount ?? this.successCount,
    nextAllowedAt: nextAllowedAt.present
        ? nextAllowedAt.value
        : this.nextAllowedAt,
  );
  RecommendationSyncState copyWithCompanion(
    RecommendationSyncStatesCompanion data,
  ) {
    return RecommendationSyncState(
      userId: data.userId.present ? data.userId.value : this.userId,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      successCount: data.successCount.present
          ? data.successCount.value
          : this.successCount,
      nextAllowedAt: data.nextAllowedAt.present
          ? data.nextAllowedAt.value
          : this.nextAllowedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecommendationSyncState(')
          ..write('userId: $userId, ')
          ..write('dayKey: $dayKey, ')
          ..write('successCount: $successCount, ')
          ..write('nextAllowedAt: $nextAllowedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, dayKey, successCount, nextAllowedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecommendationSyncState &&
          other.userId == this.userId &&
          other.dayKey == this.dayKey &&
          other.successCount == this.successCount &&
          other.nextAllowedAt == this.nextAllowedAt);
}

class RecommendationSyncStatesCompanion
    extends UpdateCompanion<RecommendationSyncState> {
  final Value<int> userId;
  final Value<String> dayKey;
  final Value<int> successCount;
  final Value<DateTime?> nextAllowedAt;
  const RecommendationSyncStatesCompanion({
    this.userId = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.successCount = const Value.absent(),
    this.nextAllowedAt = const Value.absent(),
  });
  RecommendationSyncStatesCompanion.insert({
    this.userId = const Value.absent(),
    required String dayKey,
    this.successCount = const Value.absent(),
    this.nextAllowedAt = const Value.absent(),
  }) : dayKey = Value(dayKey);
  static Insertable<RecommendationSyncState> custom({
    Expression<int>? userId,
    Expression<String>? dayKey,
    Expression<int>? successCount,
    Expression<DateTime>? nextAllowedAt,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (dayKey != null) 'day_key': dayKey,
      if (successCount != null) 'success_count': successCount,
      if (nextAllowedAt != null) 'next_allowed_at': nextAllowedAt,
    });
  }

  RecommendationSyncStatesCompanion copyWith({
    Value<int>? userId,
    Value<String>? dayKey,
    Value<int>? successCount,
    Value<DateTime?>? nextAllowedAt,
  }) {
    return RecommendationSyncStatesCompanion(
      userId: userId ?? this.userId,
      dayKey: dayKey ?? this.dayKey,
      successCount: successCount ?? this.successCount,
      nextAllowedAt: nextAllowedAt ?? this.nextAllowedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<String>(dayKey.value);
    }
    if (successCount.present) {
      map['success_count'] = Variable<int>(successCount.value);
    }
    if (nextAllowedAt.present) {
      map['next_allowed_at'] = Variable<DateTime>(nextAllowedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecommendationSyncStatesCompanion(')
          ..write('userId: $userId, ')
          ..write('dayKey: $dayKey, ')
          ..write('successCount: $successCount, ')
          ..write('nextAllowedAt: $nextAllowedAt')
          ..write(')'))
        .toString();
  }
}

class $CachedResponsesTable extends CachedResponses
    with TableInfo<$CachedResponsesTable, CachedResponse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedResponsesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountUserIdMeta = const VerificationMeta(
    'accountUserId',
  );
  @override
  late final GeneratedColumn<int> accountUserId = GeneratedColumn<int>(
    'account_user_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codecVersionMeta = const VerificationMeta(
    'codecVersion',
  );
  @override
  late final GeneratedColumn<int> codecVersion = GeneratedColumn<int>(
    'codec_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAccessedAtMeta = const VerificationMeta(
    'lastAccessedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAccessedAt =
      GeneratedColumn<DateTime>(
        'last_accessed_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    cacheKey,
    accountUserId,
    codecVersion,
    payload,
    updatedAt,
    lastAccessedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_responses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedResponse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('account_user_id')) {
      context.handle(
        _accountUserIdMeta,
        accountUserId.isAcceptableOrUnknown(
          data['account_user_id']!,
          _accountUserIdMeta,
        ),
      );
    }
    if (data.containsKey('codec_version')) {
      context.handle(
        _codecVersionMeta,
        codecVersion.isAcceptableOrUnknown(
          data['codec_version']!,
          _codecVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_codecVersionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_accessed_at')) {
      context.handle(
        _lastAccessedAtMeta,
        lastAccessedAt.isAcceptableOrUnknown(
          data['last_accessed_at']!,
          _lastAccessedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastAccessedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  CachedResponse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedResponse(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      accountUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_user_id'],
      ),
      codecVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}codec_version'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAccessedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_accessed_at'],
      )!,
    );
  }

  @override
  $CachedResponsesTable createAlias(String alias) {
    return $CachedResponsesTable(attachedDatabase, alias);
  }
}

class CachedResponse extends DataClass implements Insertable<CachedResponse> {
  final String cacheKey;
  final int? accountUserId;
  final int codecVersion;
  final String payload;
  final DateTime updatedAt;
  final DateTime lastAccessedAt;
  const CachedResponse({
    required this.cacheKey,
    this.accountUserId,
    required this.codecVersion,
    required this.payload,
    required this.updatedAt,
    required this.lastAccessedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    if (!nullToAbsent || accountUserId != null) {
      map['account_user_id'] = Variable<int>(accountUserId);
    }
    map['codec_version'] = Variable<int>(codecVersion);
    map['payload'] = Variable<String>(payload);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt);
    return map;
  }

  CachedResponsesCompanion toCompanion(bool nullToAbsent) {
    return CachedResponsesCompanion(
      cacheKey: Value(cacheKey),
      accountUserId: accountUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountUserId),
      codecVersion: Value(codecVersion),
      payload: Value(payload),
      updatedAt: Value(updatedAt),
      lastAccessedAt: Value(lastAccessedAt),
    );
  }

  factory CachedResponse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedResponse(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      accountUserId: serializer.fromJson<int?>(json['accountUserId']),
      codecVersion: serializer.fromJson<int>(json['codecVersion']),
      payload: serializer.fromJson<String>(json['payload']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastAccessedAt: serializer.fromJson<DateTime>(json['lastAccessedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'accountUserId': serializer.toJson<int?>(accountUserId),
      'codecVersion': serializer.toJson<int>(codecVersion),
      'payload': serializer.toJson<String>(payload),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastAccessedAt': serializer.toJson<DateTime>(lastAccessedAt),
    };
  }

  CachedResponse copyWith({
    String? cacheKey,
    Value<int?> accountUserId = const Value.absent(),
    int? codecVersion,
    String? payload,
    DateTime? updatedAt,
    DateTime? lastAccessedAt,
  }) => CachedResponse(
    cacheKey: cacheKey ?? this.cacheKey,
    accountUserId: accountUserId.present
        ? accountUserId.value
        : this.accountUserId,
    codecVersion: codecVersion ?? this.codecVersion,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
  );
  CachedResponse copyWithCompanion(CachedResponsesCompanion data) {
    return CachedResponse(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      accountUserId: data.accountUserId.present
          ? data.accountUserId.value
          : this.accountUserId,
      codecVersion: data.codecVersion.present
          ? data.codecVersion.value
          : this.codecVersion,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAccessedAt: data.lastAccessedAt.present
          ? data.lastAccessedAt.value
          : this.lastAccessedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedResponse(')
          ..write('cacheKey: $cacheKey, ')
          ..write('accountUserId: $accountUserId, ')
          ..write('codecVersion: $codecVersion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAccessedAt: $lastAccessedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cacheKey,
    accountUserId,
    codecVersion,
    payload,
    updatedAt,
    lastAccessedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedResponse &&
          other.cacheKey == this.cacheKey &&
          other.accountUserId == this.accountUserId &&
          other.codecVersion == this.codecVersion &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt &&
          other.lastAccessedAt == this.lastAccessedAt);
}

class CachedResponsesCompanion extends UpdateCompanion<CachedResponse> {
  final Value<String> cacheKey;
  final Value<int?> accountUserId;
  final Value<int> codecVersion;
  final Value<String> payload;
  final Value<DateTime> updatedAt;
  final Value<DateTime> lastAccessedAt;
  final Value<int> rowid;
  const CachedResponsesCompanion({
    this.cacheKey = const Value.absent(),
    this.accountUserId = const Value.absent(),
    this.codecVersion = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAccessedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedResponsesCompanion.insert({
    required String cacheKey,
    this.accountUserId = const Value.absent(),
    required int codecVersion,
    required String payload,
    required DateTime updatedAt,
    required DateTime lastAccessedAt,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       codecVersion = Value(codecVersion),
       payload = Value(payload),
       updatedAt = Value(updatedAt),
       lastAccessedAt = Value(lastAccessedAt);
  static Insertable<CachedResponse> custom({
    Expression<String>? cacheKey,
    Expression<int>? accountUserId,
    Expression<int>? codecVersion,
    Expression<String>? payload,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? lastAccessedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (accountUserId != null) 'account_user_id': accountUserId,
      if (codecVersion != null) 'codec_version': codecVersion,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAccessedAt != null) 'last_accessed_at': lastAccessedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedResponsesCompanion copyWith({
    Value<String>? cacheKey,
    Value<int?>? accountUserId,
    Value<int>? codecVersion,
    Value<String>? payload,
    Value<DateTime>? updatedAt,
    Value<DateTime>? lastAccessedAt,
    Value<int>? rowid,
  }) {
    return CachedResponsesCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      accountUserId: accountUserId ?? this.accountUserId,
      codecVersion: codecVersion ?? this.codecVersion,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (accountUserId.present) {
      map['account_user_id'] = Variable<int>(accountUserId.value);
    }
    if (codecVersion.present) {
      map['codec_version'] = Variable<int>(codecVersion.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastAccessedAt.present) {
      map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedResponsesCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('accountUserId: $accountUserId, ')
          ..write('codecVersion: $codecVersion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAccessedAt: $lastAccessedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoredPlaybackQueuesTable extends StoredPlaybackQueues
    with TableInfo<$StoredPlaybackQueuesTable, StoredPlaybackQueue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredPlaybackQueuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codecVersionMeta = const VerificationMeta(
    'codecVersion',
  );
  @override
  late final GeneratedColumn<int> codecVersion = GeneratedColumn<int>(
    'codec_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    codecVersion,
    payload,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_playback_queues';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredPlaybackQueue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('codec_version')) {
      context.handle(
        _codecVersionMeta,
        codecVersion.isAcceptableOrUnknown(
          data['codec_version']!,
          _codecVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_codecVersionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  StoredPlaybackQueue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredPlaybackQueue(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      codecVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}codec_version'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StoredPlaybackQueuesTable createAlias(String alias) {
    return $StoredPlaybackQueuesTable(attachedDatabase, alias);
  }
}

class StoredPlaybackQueue extends DataClass
    implements Insertable<StoredPlaybackQueue> {
  final int userId;
  final int codecVersion;
  final String payload;
  final DateTime updatedAt;
  const StoredPlaybackQueue({
    required this.userId,
    required this.codecVersion,
    required this.payload,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['codec_version'] = Variable<int>(codecVersion);
    map['payload'] = Variable<String>(payload);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  StoredPlaybackQueuesCompanion toCompanion(bool nullToAbsent) {
    return StoredPlaybackQueuesCompanion(
      userId: Value(userId),
      codecVersion: Value(codecVersion),
      payload: Value(payload),
      updatedAt: Value(updatedAt),
    );
  }

  factory StoredPlaybackQueue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredPlaybackQueue(
      userId: serializer.fromJson<int>(json['userId']),
      codecVersion: serializer.fromJson<int>(json['codecVersion']),
      payload: serializer.fromJson<String>(json['payload']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'codecVersion': serializer.toJson<int>(codecVersion),
      'payload': serializer.toJson<String>(payload),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  StoredPlaybackQueue copyWith({
    int? userId,
    int? codecVersion,
    String? payload,
    DateTime? updatedAt,
  }) => StoredPlaybackQueue(
    userId: userId ?? this.userId,
    codecVersion: codecVersion ?? this.codecVersion,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StoredPlaybackQueue copyWithCompanion(StoredPlaybackQueuesCompanion data) {
    return StoredPlaybackQueue(
      userId: data.userId.present ? data.userId.value : this.userId,
      codecVersion: data.codecVersion.present
          ? data.codecVersion.value
          : this.codecVersion,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaybackQueue(')
          ..write('userId: $userId, ')
          ..write('codecVersion: $codecVersion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, codecVersion, payload, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredPlaybackQueue &&
          other.userId == this.userId &&
          other.codecVersion == this.codecVersion &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt);
}

class StoredPlaybackQueuesCompanion
    extends UpdateCompanion<StoredPlaybackQueue> {
  final Value<int> userId;
  final Value<int> codecVersion;
  final Value<String> payload;
  final Value<DateTime> updatedAt;
  const StoredPlaybackQueuesCompanion({
    this.userId = const Value.absent(),
    this.codecVersion = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  StoredPlaybackQueuesCompanion.insert({
    this.userId = const Value.absent(),
    required int codecVersion,
    required String payload,
    required DateTime updatedAt,
  }) : codecVersion = Value(codecVersion),
       payload = Value(payload),
       updatedAt = Value(updatedAt);
  static Insertable<StoredPlaybackQueue> custom({
    Expression<int>? userId,
    Expression<int>? codecVersion,
    Expression<String>? payload,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (codecVersion != null) 'codec_version': codecVersion,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  StoredPlaybackQueuesCompanion copyWith({
    Value<int>? userId,
    Value<int>? codecVersion,
    Value<String>? payload,
    Value<DateTime>? updatedAt,
  }) {
    return StoredPlaybackQueuesCompanion(
      userId: userId ?? this.userId,
      codecVersion: codecVersion ?? this.codecVersion,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (codecVersion.present) {
      map['codec_version'] = Variable<int>(codecVersion.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredPlaybackQueuesCompanion(')
          ..write('userId: $userId, ')
          ..write('codecVersion: $codecVersion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AudioDownloadsTable extends AudioDownloads
    with TableInfo<$AudioDownloadsTable, AudioDownload> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AudioDownloadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _ownerMeta = const VerificationMeta('owner');
  @override
  late final GeneratedColumn<int> owner = GeneratedColumn<int>(
    'owner',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songDataMeta = const VerificationMeta(
    'songData',
  );
  @override
  late final GeneratedColumn<String> songData = GeneratedColumn<String>(
    'song_data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestedQualityMeta = const VerificationMeta(
    'requestedQuality',
  );
  @override
  late final GeneratedColumn<String> requestedQuality = GeneratedColumn<String>(
    'requested_quality',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allowLowerMeta = const VerificationMeta(
    'allowLower',
  );
  @override
  late final GeneratedColumn<bool> allowLower = GeneratedColumn<bool>(
    'allow_lower',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_lower" IN (0, 1))',
    ),
  );
  static const VerificationMeta _resourceVersionMeta = const VerificationMeta(
    'resourceVersion',
  );
  @override
  late final GeneratedColumn<String> resourceVersion = GeneratedColumn<String>(
    'resource_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualQualityMeta = const VerificationMeta(
    'actualQuality',
  );
  @override
  late final GeneratedColumn<String> actualQuality = GeneratedColumn<String>(
    'actual_quality',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extensionNameMeta = const VerificationMeta(
    'extensionName',
  );
  @override
  late final GeneratedColumn<String> extensionName = GeneratedColumn<String>(
    'extension_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedBytesMeta = const VerificationMeta(
    'receivedBytes',
  );
  @override
  late final GeneratedColumn<int> receivedBytes = GeneratedColumn<int>(
    'received_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entityTagMeta = const VerificationMeta(
    'entityTag',
  );
  @override
  late final GeneratedColumn<String> entityTag = GeneratedColumn<String>(
    'entity_tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceIdentityMeta = const VerificationMeta(
    'sourceIdentity',
  );
  @override
  late final GeneratedColumn<String> sourceIdentity = GeneratedColumn<String>(
    'source_identity',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _digestMeta = const VerificationMeta('digest');
  @override
  late final GeneratedColumn<String> digest = GeneratedColumn<String>(
    'digest',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _problemMeta = const VerificationMeta(
    'problem',
  );
  @override
  late final GeneratedColumn<String> problem = GeneratedColumn<String>(
    'problem',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    owner,
    songId,
    songData,
    requestedQuality,
    allowLower,
    resourceVersion,
    state,
    actualQuality,
    extensionName,
    receivedBytes,
    totalBytes,
    entityTag,
    sourceIdentity,
    digest,
    problem,
    priority,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_downloads';
  @override
  VerificationContext validateIntegrity(
    Insertable<AudioDownload> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner')) {
      context.handle(
        _ownerMeta,
        owner.isAcceptableOrUnknown(data['owner']!, _ownerMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('song_data')) {
      context.handle(
        _songDataMeta,
        songData.isAcceptableOrUnknown(data['song_data']!, _songDataMeta),
      );
    } else if (isInserting) {
      context.missing(_songDataMeta);
    }
    if (data.containsKey('requested_quality')) {
      context.handle(
        _requestedQualityMeta,
        requestedQuality.isAcceptableOrUnknown(
          data['requested_quality']!,
          _requestedQualityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedQualityMeta);
    }
    if (data.containsKey('allow_lower')) {
      context.handle(
        _allowLowerMeta,
        allowLower.isAcceptableOrUnknown(data['allow_lower']!, _allowLowerMeta),
      );
    } else if (isInserting) {
      context.missing(_allowLowerMeta);
    }
    if (data.containsKey('resource_version')) {
      context.handle(
        _resourceVersionMeta,
        resourceVersion.isAcceptableOrUnknown(
          data['resource_version']!,
          _resourceVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resourceVersionMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('actual_quality')) {
      context.handle(
        _actualQualityMeta,
        actualQuality.isAcceptableOrUnknown(
          data['actual_quality']!,
          _actualQualityMeta,
        ),
      );
    }
    if (data.containsKey('extension_name')) {
      context.handle(
        _extensionNameMeta,
        extensionName.isAcceptableOrUnknown(
          data['extension_name']!,
          _extensionNameMeta,
        ),
      );
    }
    if (data.containsKey('received_bytes')) {
      context.handle(
        _receivedBytesMeta,
        receivedBytes.isAcceptableOrUnknown(
          data['received_bytes']!,
          _receivedBytesMeta,
        ),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('entity_tag')) {
      context.handle(
        _entityTagMeta,
        entityTag.isAcceptableOrUnknown(data['entity_tag']!, _entityTagMeta),
      );
    }
    if (data.containsKey('source_identity')) {
      context.handle(
        _sourceIdentityMeta,
        sourceIdentity.isAcceptableOrUnknown(
          data['source_identity']!,
          _sourceIdentityMeta,
        ),
      );
    }
    if (data.containsKey('digest')) {
      context.handle(
        _digestMeta,
        digest.isAcceptableOrUnknown(data['digest']!, _digestMeta),
      );
    }
    if (data.containsKey('problem')) {
      context.handle(
        _problemMeta,
        problem.isAcceptableOrUnknown(data['problem']!, _problemMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {owner, songId, resourceVersion, requestedQuality, allowLower},
  ];
  @override
  AudioDownload map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioDownload(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      owner: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}owner'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      songData: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_data'],
      )!,
      requestedQuality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}requested_quality'],
      )!,
      allowLower: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_lower'],
      )!,
      resourceVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resource_version'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      actualQuality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actual_quality'],
      ),
      extensionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extension_name'],
      ),
      receivedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      ),
      entityTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_tag'],
      ),
      sourceIdentity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_identity'],
      ),
      digest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}digest'],
      ),
      problem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}problem'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AudioDownloadsTable createAlias(String alias) {
    return $AudioDownloadsTable(attachedDatabase, alias);
  }
}

class AudioDownload extends DataClass implements Insertable<AudioDownload> {
  final int id;
  final int owner;
  final String songId;
  final String songData;
  final String requestedQuality;
  final bool allowLower;
  final String resourceVersion;
  final String state;
  final String? actualQuality;
  final String? extensionName;
  final int receivedBytes;
  final int? totalBytes;
  final String? entityTag;
  final String? sourceIdentity;
  final String? digest;
  final String? problem;
  final int priority;
  final DateTime createdAt;
  const AudioDownload({
    required this.id,
    required this.owner,
    required this.songId,
    required this.songData,
    required this.requestedQuality,
    required this.allowLower,
    required this.resourceVersion,
    required this.state,
    this.actualQuality,
    this.extensionName,
    required this.receivedBytes,
    this.totalBytes,
    this.entityTag,
    this.sourceIdentity,
    this.digest,
    this.problem,
    required this.priority,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner'] = Variable<int>(owner);
    map['song_id'] = Variable<String>(songId);
    map['song_data'] = Variable<String>(songData);
    map['requested_quality'] = Variable<String>(requestedQuality);
    map['allow_lower'] = Variable<bool>(allowLower);
    map['resource_version'] = Variable<String>(resourceVersion);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || actualQuality != null) {
      map['actual_quality'] = Variable<String>(actualQuality);
    }
    if (!nullToAbsent || extensionName != null) {
      map['extension_name'] = Variable<String>(extensionName);
    }
    map['received_bytes'] = Variable<int>(receivedBytes);
    if (!nullToAbsent || totalBytes != null) {
      map['total_bytes'] = Variable<int>(totalBytes);
    }
    if (!nullToAbsent || entityTag != null) {
      map['entity_tag'] = Variable<String>(entityTag);
    }
    if (!nullToAbsent || sourceIdentity != null) {
      map['source_identity'] = Variable<String>(sourceIdentity);
    }
    if (!nullToAbsent || digest != null) {
      map['digest'] = Variable<String>(digest);
    }
    if (!nullToAbsent || problem != null) {
      map['problem'] = Variable<String>(problem);
    }
    map['priority'] = Variable<int>(priority);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AudioDownloadsCompanion toCompanion(bool nullToAbsent) {
    return AudioDownloadsCompanion(
      id: Value(id),
      owner: Value(owner),
      songId: Value(songId),
      songData: Value(songData),
      requestedQuality: Value(requestedQuality),
      allowLower: Value(allowLower),
      resourceVersion: Value(resourceVersion),
      state: Value(state),
      actualQuality: actualQuality == null && nullToAbsent
          ? const Value.absent()
          : Value(actualQuality),
      extensionName: extensionName == null && nullToAbsent
          ? const Value.absent()
          : Value(extensionName),
      receivedBytes: Value(receivedBytes),
      totalBytes: totalBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(totalBytes),
      entityTag: entityTag == null && nullToAbsent
          ? const Value.absent()
          : Value(entityTag),
      sourceIdentity: sourceIdentity == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceIdentity),
      digest: digest == null && nullToAbsent
          ? const Value.absent()
          : Value(digest),
      problem: problem == null && nullToAbsent
          ? const Value.absent()
          : Value(problem),
      priority: Value(priority),
      createdAt: Value(createdAt),
    );
  }

  factory AudioDownload.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioDownload(
      id: serializer.fromJson<int>(json['id']),
      owner: serializer.fromJson<int>(json['owner']),
      songId: serializer.fromJson<String>(json['songId']),
      songData: serializer.fromJson<String>(json['songData']),
      requestedQuality: serializer.fromJson<String>(json['requestedQuality']),
      allowLower: serializer.fromJson<bool>(json['allowLower']),
      resourceVersion: serializer.fromJson<String>(json['resourceVersion']),
      state: serializer.fromJson<String>(json['state']),
      actualQuality: serializer.fromJson<String?>(json['actualQuality']),
      extensionName: serializer.fromJson<String?>(json['extensionName']),
      receivedBytes: serializer.fromJson<int>(json['receivedBytes']),
      totalBytes: serializer.fromJson<int?>(json['totalBytes']),
      entityTag: serializer.fromJson<String?>(json['entityTag']),
      sourceIdentity: serializer.fromJson<String?>(json['sourceIdentity']),
      digest: serializer.fromJson<String?>(json['digest']),
      problem: serializer.fromJson<String?>(json['problem']),
      priority: serializer.fromJson<int>(json['priority']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'owner': serializer.toJson<int>(owner),
      'songId': serializer.toJson<String>(songId),
      'songData': serializer.toJson<String>(songData),
      'requestedQuality': serializer.toJson<String>(requestedQuality),
      'allowLower': serializer.toJson<bool>(allowLower),
      'resourceVersion': serializer.toJson<String>(resourceVersion),
      'state': serializer.toJson<String>(state),
      'actualQuality': serializer.toJson<String?>(actualQuality),
      'extensionName': serializer.toJson<String?>(extensionName),
      'receivedBytes': serializer.toJson<int>(receivedBytes),
      'totalBytes': serializer.toJson<int?>(totalBytes),
      'entityTag': serializer.toJson<String?>(entityTag),
      'sourceIdentity': serializer.toJson<String?>(sourceIdentity),
      'digest': serializer.toJson<String?>(digest),
      'problem': serializer.toJson<String?>(problem),
      'priority': serializer.toJson<int>(priority),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AudioDownload copyWith({
    int? id,
    int? owner,
    String? songId,
    String? songData,
    String? requestedQuality,
    bool? allowLower,
    String? resourceVersion,
    String? state,
    Value<String?> actualQuality = const Value.absent(),
    Value<String?> extensionName = const Value.absent(),
    int? receivedBytes,
    Value<int?> totalBytes = const Value.absent(),
    Value<String?> entityTag = const Value.absent(),
    Value<String?> sourceIdentity = const Value.absent(),
    Value<String?> digest = const Value.absent(),
    Value<String?> problem = const Value.absent(),
    int? priority,
    DateTime? createdAt,
  }) => AudioDownload(
    id: id ?? this.id,
    owner: owner ?? this.owner,
    songId: songId ?? this.songId,
    songData: songData ?? this.songData,
    requestedQuality: requestedQuality ?? this.requestedQuality,
    allowLower: allowLower ?? this.allowLower,
    resourceVersion: resourceVersion ?? this.resourceVersion,
    state: state ?? this.state,
    actualQuality: actualQuality.present
        ? actualQuality.value
        : this.actualQuality,
    extensionName: extensionName.present
        ? extensionName.value
        : this.extensionName,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    totalBytes: totalBytes.present ? totalBytes.value : this.totalBytes,
    entityTag: entityTag.present ? entityTag.value : this.entityTag,
    sourceIdentity: sourceIdentity.present
        ? sourceIdentity.value
        : this.sourceIdentity,
    digest: digest.present ? digest.value : this.digest,
    problem: problem.present ? problem.value : this.problem,
    priority: priority ?? this.priority,
    createdAt: createdAt ?? this.createdAt,
  );
  AudioDownload copyWithCompanion(AudioDownloadsCompanion data) {
    return AudioDownload(
      id: data.id.present ? data.id.value : this.id,
      owner: data.owner.present ? data.owner.value : this.owner,
      songId: data.songId.present ? data.songId.value : this.songId,
      songData: data.songData.present ? data.songData.value : this.songData,
      requestedQuality: data.requestedQuality.present
          ? data.requestedQuality.value
          : this.requestedQuality,
      allowLower: data.allowLower.present
          ? data.allowLower.value
          : this.allowLower,
      resourceVersion: data.resourceVersion.present
          ? data.resourceVersion.value
          : this.resourceVersion,
      state: data.state.present ? data.state.value : this.state,
      actualQuality: data.actualQuality.present
          ? data.actualQuality.value
          : this.actualQuality,
      extensionName: data.extensionName.present
          ? data.extensionName.value
          : this.extensionName,
      receivedBytes: data.receivedBytes.present
          ? data.receivedBytes.value
          : this.receivedBytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      entityTag: data.entityTag.present ? data.entityTag.value : this.entityTag,
      sourceIdentity: data.sourceIdentity.present
          ? data.sourceIdentity.value
          : this.sourceIdentity,
      digest: data.digest.present ? data.digest.value : this.digest,
      problem: data.problem.present ? data.problem.value : this.problem,
      priority: data.priority.present ? data.priority.value : this.priority,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioDownload(')
          ..write('id: $id, ')
          ..write('owner: $owner, ')
          ..write('songId: $songId, ')
          ..write('songData: $songData, ')
          ..write('requestedQuality: $requestedQuality, ')
          ..write('allowLower: $allowLower, ')
          ..write('resourceVersion: $resourceVersion, ')
          ..write('state: $state, ')
          ..write('actualQuality: $actualQuality, ')
          ..write('extensionName: $extensionName, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('entityTag: $entityTag, ')
          ..write('sourceIdentity: $sourceIdentity, ')
          ..write('digest: $digest, ')
          ..write('problem: $problem, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    owner,
    songId,
    songData,
    requestedQuality,
    allowLower,
    resourceVersion,
    state,
    actualQuality,
    extensionName,
    receivedBytes,
    totalBytes,
    entityTag,
    sourceIdentity,
    digest,
    problem,
    priority,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioDownload &&
          other.id == this.id &&
          other.owner == this.owner &&
          other.songId == this.songId &&
          other.songData == this.songData &&
          other.requestedQuality == this.requestedQuality &&
          other.allowLower == this.allowLower &&
          other.resourceVersion == this.resourceVersion &&
          other.state == this.state &&
          other.actualQuality == this.actualQuality &&
          other.extensionName == this.extensionName &&
          other.receivedBytes == this.receivedBytes &&
          other.totalBytes == this.totalBytes &&
          other.entityTag == this.entityTag &&
          other.sourceIdentity == this.sourceIdentity &&
          other.digest == this.digest &&
          other.problem == this.problem &&
          other.priority == this.priority &&
          other.createdAt == this.createdAt);
}

class AudioDownloadsCompanion extends UpdateCompanion<AudioDownload> {
  final Value<int> id;
  final Value<int> owner;
  final Value<String> songId;
  final Value<String> songData;
  final Value<String> requestedQuality;
  final Value<bool> allowLower;
  final Value<String> resourceVersion;
  final Value<String> state;
  final Value<String?> actualQuality;
  final Value<String?> extensionName;
  final Value<int> receivedBytes;
  final Value<int?> totalBytes;
  final Value<String?> entityTag;
  final Value<String?> sourceIdentity;
  final Value<String?> digest;
  final Value<String?> problem;
  final Value<int> priority;
  final Value<DateTime> createdAt;
  const AudioDownloadsCompanion({
    this.id = const Value.absent(),
    this.owner = const Value.absent(),
    this.songId = const Value.absent(),
    this.songData = const Value.absent(),
    this.requestedQuality = const Value.absent(),
    this.allowLower = const Value.absent(),
    this.resourceVersion = const Value.absent(),
    this.state = const Value.absent(),
    this.actualQuality = const Value.absent(),
    this.extensionName = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.entityTag = const Value.absent(),
    this.sourceIdentity = const Value.absent(),
    this.digest = const Value.absent(),
    this.problem = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  AudioDownloadsCompanion.insert({
    this.id = const Value.absent(),
    required int owner,
    required String songId,
    required String songData,
    required String requestedQuality,
    required bool allowLower,
    required String resourceVersion,
    required String state,
    this.actualQuality = const Value.absent(),
    this.extensionName = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.entityTag = const Value.absent(),
    this.sourceIdentity = const Value.absent(),
    this.digest = const Value.absent(),
    this.problem = const Value.absent(),
    this.priority = const Value.absent(),
    required DateTime createdAt,
  }) : owner = Value(owner),
       songId = Value(songId),
       songData = Value(songData),
       requestedQuality = Value(requestedQuality),
       allowLower = Value(allowLower),
       resourceVersion = Value(resourceVersion),
       state = Value(state),
       createdAt = Value(createdAt);
  static Insertable<AudioDownload> custom({
    Expression<int>? id,
    Expression<int>? owner,
    Expression<String>? songId,
    Expression<String>? songData,
    Expression<String>? requestedQuality,
    Expression<bool>? allowLower,
    Expression<String>? resourceVersion,
    Expression<String>? state,
    Expression<String>? actualQuality,
    Expression<String>? extensionName,
    Expression<int>? receivedBytes,
    Expression<int>? totalBytes,
    Expression<String>? entityTag,
    Expression<String>? sourceIdentity,
    Expression<String>? digest,
    Expression<String>? problem,
    Expression<int>? priority,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (owner != null) 'owner': owner,
      if (songId != null) 'song_id': songId,
      if (songData != null) 'song_data': songData,
      if (requestedQuality != null) 'requested_quality': requestedQuality,
      if (allowLower != null) 'allow_lower': allowLower,
      if (resourceVersion != null) 'resource_version': resourceVersion,
      if (state != null) 'state': state,
      if (actualQuality != null) 'actual_quality': actualQuality,
      if (extensionName != null) 'extension_name': extensionName,
      if (receivedBytes != null) 'received_bytes': receivedBytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (entityTag != null) 'entity_tag': entityTag,
      if (sourceIdentity != null) 'source_identity': sourceIdentity,
      if (digest != null) 'digest': digest,
      if (problem != null) 'problem': problem,
      if (priority != null) 'priority': priority,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  AudioDownloadsCompanion copyWith({
    Value<int>? id,
    Value<int>? owner,
    Value<String>? songId,
    Value<String>? songData,
    Value<String>? requestedQuality,
    Value<bool>? allowLower,
    Value<String>? resourceVersion,
    Value<String>? state,
    Value<String?>? actualQuality,
    Value<String?>? extensionName,
    Value<int>? receivedBytes,
    Value<int?>? totalBytes,
    Value<String?>? entityTag,
    Value<String?>? sourceIdentity,
    Value<String?>? digest,
    Value<String?>? problem,
    Value<int>? priority,
    Value<DateTime>? createdAt,
  }) {
    return AudioDownloadsCompanion(
      id: id ?? this.id,
      owner: owner ?? this.owner,
      songId: songId ?? this.songId,
      songData: songData ?? this.songData,
      requestedQuality: requestedQuality ?? this.requestedQuality,
      allowLower: allowLower ?? this.allowLower,
      resourceVersion: resourceVersion ?? this.resourceVersion,
      state: state ?? this.state,
      actualQuality: actualQuality ?? this.actualQuality,
      extensionName: extensionName ?? this.extensionName,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      entityTag: entityTag ?? this.entityTag,
      sourceIdentity: sourceIdentity ?? this.sourceIdentity,
      digest: digest ?? this.digest,
      problem: problem ?? this.problem,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (owner.present) {
      map['owner'] = Variable<int>(owner.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (songData.present) {
      map['song_data'] = Variable<String>(songData.value);
    }
    if (requestedQuality.present) {
      map['requested_quality'] = Variable<String>(requestedQuality.value);
    }
    if (allowLower.present) {
      map['allow_lower'] = Variable<bool>(allowLower.value);
    }
    if (resourceVersion.present) {
      map['resource_version'] = Variable<String>(resourceVersion.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (actualQuality.present) {
      map['actual_quality'] = Variable<String>(actualQuality.value);
    }
    if (extensionName.present) {
      map['extension_name'] = Variable<String>(extensionName.value);
    }
    if (receivedBytes.present) {
      map['received_bytes'] = Variable<int>(receivedBytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (entityTag.present) {
      map['entity_tag'] = Variable<String>(entityTag.value);
    }
    if (sourceIdentity.present) {
      map['source_identity'] = Variable<String>(sourceIdentity.value);
    }
    if (digest.present) {
      map['digest'] = Variable<String>(digest.value);
    }
    if (problem.present) {
      map['problem'] = Variable<String>(problem.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AudioDownloadsCompanion(')
          ..write('id: $id, ')
          ..write('owner: $owner, ')
          ..write('songId: $songId, ')
          ..write('songData: $songData, ')
          ..write('requestedQuality: $requestedQuality, ')
          ..write('allowLower: $allowLower, ')
          ..write('resourceVersion: $resourceVersion, ')
          ..write('state: $state, ')
          ..write('actualQuality: $actualQuality, ')
          ..write('extensionName: $extensionName, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('entityTag: $entityTag, ')
          ..write('sourceIdentity: $sourceIdentity, ')
          ..write('digest: $digest, ')
          ..write('problem: $problem, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DownloadGroupsTable extends DownloadGroups
    with TableInfo<$DownloadGroupsTable, DownloadGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _ownerMeta = const VerificationMeta('owner');
  @override
  late final GeneratedColumn<int> owner = GeneratedColumn<int>(
    'owner',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pausedMeta = const VerificationMeta('paused');
  @override
  late final GeneratedColumn<bool> paused = GeneratedColumn<bool>(
    'paused',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("paused" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, owner, title, paused, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner')) {
      context.handle(
        _ownerMeta,
        owner.isAcceptableOrUnknown(data['owner']!, _ownerMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('paused')) {
      context.handle(
        _pausedMeta,
        paused.isAcceptableOrUnknown(data['paused']!, _pausedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DownloadGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      owner: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}owner'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      paused: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}paused'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DownloadGroupsTable createAlias(String alias) {
    return $DownloadGroupsTable(attachedDatabase, alias);
  }
}

class DownloadGroup extends DataClass implements Insertable<DownloadGroup> {
  final int id;
  final int owner;
  final String title;
  final bool paused;
  final DateTime createdAt;
  const DownloadGroup({
    required this.id,
    required this.owner,
    required this.title,
    required this.paused,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner'] = Variable<int>(owner);
    map['title'] = Variable<String>(title);
    map['paused'] = Variable<bool>(paused);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DownloadGroupsCompanion toCompanion(bool nullToAbsent) {
    return DownloadGroupsCompanion(
      id: Value(id),
      owner: Value(owner),
      title: Value(title),
      paused: Value(paused),
      createdAt: Value(createdAt),
    );
  }

  factory DownloadGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadGroup(
      id: serializer.fromJson<int>(json['id']),
      owner: serializer.fromJson<int>(json['owner']),
      title: serializer.fromJson<String>(json['title']),
      paused: serializer.fromJson<bool>(json['paused']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'owner': serializer.toJson<int>(owner),
      'title': serializer.toJson<String>(title),
      'paused': serializer.toJson<bool>(paused),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DownloadGroup copyWith({
    int? id,
    int? owner,
    String? title,
    bool? paused,
    DateTime? createdAt,
  }) => DownloadGroup(
    id: id ?? this.id,
    owner: owner ?? this.owner,
    title: title ?? this.title,
    paused: paused ?? this.paused,
    createdAt: createdAt ?? this.createdAt,
  );
  DownloadGroup copyWithCompanion(DownloadGroupsCompanion data) {
    return DownloadGroup(
      id: data.id.present ? data.id.value : this.id,
      owner: data.owner.present ? data.owner.value : this.owner,
      title: data.title.present ? data.title.value : this.title,
      paused: data.paused.present ? data.paused.value : this.paused,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadGroup(')
          ..write('id: $id, ')
          ..write('owner: $owner, ')
          ..write('title: $title, ')
          ..write('paused: $paused, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, owner, title, paused, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadGroup &&
          other.id == this.id &&
          other.owner == this.owner &&
          other.title == this.title &&
          other.paused == this.paused &&
          other.createdAt == this.createdAt);
}

class DownloadGroupsCompanion extends UpdateCompanion<DownloadGroup> {
  final Value<int> id;
  final Value<int> owner;
  final Value<String> title;
  final Value<bool> paused;
  final Value<DateTime> createdAt;
  const DownloadGroupsCompanion({
    this.id = const Value.absent(),
    this.owner = const Value.absent(),
    this.title = const Value.absent(),
    this.paused = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DownloadGroupsCompanion.insert({
    this.id = const Value.absent(),
    required int owner,
    required String title,
    this.paused = const Value.absent(),
    required DateTime createdAt,
  }) : owner = Value(owner),
       title = Value(title),
       createdAt = Value(createdAt);
  static Insertable<DownloadGroup> custom({
    Expression<int>? id,
    Expression<int>? owner,
    Expression<String>? title,
    Expression<bool>? paused,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (owner != null) 'owner': owner,
      if (title != null) 'title': title,
      if (paused != null) 'paused': paused,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DownloadGroupsCompanion copyWith({
    Value<int>? id,
    Value<int>? owner,
    Value<String>? title,
    Value<bool>? paused,
    Value<DateTime>? createdAt,
  }) {
    return DownloadGroupsCompanion(
      id: id ?? this.id,
      owner: owner ?? this.owner,
      title: title ?? this.title,
      paused: paused ?? this.paused,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (owner.present) {
      map['owner'] = Variable<int>(owner.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (paused.present) {
      map['paused'] = Variable<bool>(paused.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadGroupsCompanion(')
          ..write('id: $id, ')
          ..write('owner: $owner, ')
          ..write('title: $title, ')
          ..write('paused: $paused, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DownloadMembersTable extends DownloadMembers
    with TableInfo<$DownloadMembersTable, DownloadMember> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<int> groupId = GeneratedColumn<int>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES download_groups (id)',
    ),
  );
  static const VerificationMeta _downloadIdMeta = const VerificationMeta(
    'downloadId',
  );
  @override
  late final GeneratedColumn<int> downloadId = GeneratedColumn<int>(
    'download_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES audio_downloads (id)',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [groupId, downloadId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadMember> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('download_id')) {
      context.handle(
        _downloadIdMeta,
        downloadId.isAcceptableOrUnknown(data['download_id']!, _downloadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_downloadIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {groupId, downloadId};
  @override
  DownloadMember map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadMember(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_id'],
      )!,
      downloadId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}download_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $DownloadMembersTable createAlias(String alias) {
    return $DownloadMembersTable(attachedDatabase, alias);
  }
}

class DownloadMember extends DataClass implements Insertable<DownloadMember> {
  final int groupId;
  final int downloadId;
  final int position;
  const DownloadMember({
    required this.groupId,
    required this.downloadId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<int>(groupId);
    map['download_id'] = Variable<int>(downloadId);
    map['position'] = Variable<int>(position);
    return map;
  }

  DownloadMembersCompanion toCompanion(bool nullToAbsent) {
    return DownloadMembersCompanion(
      groupId: Value(groupId),
      downloadId: Value(downloadId),
      position: Value(position),
    );
  }

  factory DownloadMember.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadMember(
      groupId: serializer.fromJson<int>(json['groupId']),
      downloadId: serializer.fromJson<int>(json['downloadId']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<int>(groupId),
      'downloadId': serializer.toJson<int>(downloadId),
      'position': serializer.toJson<int>(position),
    };
  }

  DownloadMember copyWith({int? groupId, int? downloadId, int? position}) =>
      DownloadMember(
        groupId: groupId ?? this.groupId,
        downloadId: downloadId ?? this.downloadId,
        position: position ?? this.position,
      );
  DownloadMember copyWithCompanion(DownloadMembersCompanion data) {
    return DownloadMember(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      downloadId: data.downloadId.present
          ? data.downloadId.value
          : this.downloadId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadMember(')
          ..write('groupId: $groupId, ')
          ..write('downloadId: $downloadId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, downloadId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadMember &&
          other.groupId == this.groupId &&
          other.downloadId == this.downloadId &&
          other.position == this.position);
}

class DownloadMembersCompanion extends UpdateCompanion<DownloadMember> {
  final Value<int> groupId;
  final Value<int> downloadId;
  final Value<int> position;
  final Value<int> rowid;
  const DownloadMembersCompanion({
    this.groupId = const Value.absent(),
    this.downloadId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadMembersCompanion.insert({
    required int groupId,
    required int downloadId,
    required int position,
    this.rowid = const Value.absent(),
  }) : groupId = Value(groupId),
       downloadId = Value(downloadId),
       position = Value(position);
  static Insertable<DownloadMember> custom({
    Expression<int>? groupId,
    Expression<int>? downloadId,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (downloadId != null) 'download_id': downloadId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadMembersCompanion copyWith({
    Value<int>? groupId,
    Value<int>? downloadId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return DownloadMembersCompanion(
      groupId: groupId ?? this.groupId,
      downloadId: downloadId ?? this.downloadId,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<int>(groupId.value);
    }
    if (downloadId.present) {
      map['download_id'] = Variable<int>(downloadId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadMembersCompanion(')
          ..write('groupId: $groupId, ')
          ..write('downloadId: $downloadId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $StoredSongsTable storedSongs = $StoredSongsTable(this);
  late final $StoredPlaylistsTable storedPlaylists = $StoredPlaylistsTable(
    this,
  );
  late final $LibraryPinsTable libraryPins = $LibraryPinsTable(this);
  late final $StoredPlaylistTracksTable storedPlaylistTracks =
      $StoredPlaylistTracksTable(this);
  late final $LibrarySyncStatesTable librarySyncStates =
      $LibrarySyncStatesTable(this);
  late final $StoredRecommendationProfilesTable storedRecommendationProfiles =
      $StoredRecommendationProfilesTable(this);
  late final $RecommendationSyncStatesTable recommendationSyncStates =
      $RecommendationSyncStatesTable(this);
  late final $CachedResponsesTable cachedResponses = $CachedResponsesTable(
    this,
  );
  late final $StoredPlaybackQueuesTable storedPlaybackQueues =
      $StoredPlaybackQueuesTable(this);
  late final $AudioDownloadsTable audioDownloads = $AudioDownloadsTable(this);
  late final $DownloadGroupsTable downloadGroups = $DownloadGroupsTable(this);
  late final $DownloadMembersTable downloadMembers = $DownloadMembersTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    storedSongs,
    storedPlaylists,
    libraryPins,
    storedPlaylistTracks,
    librarySyncStates,
    storedRecommendationProfiles,
    recommendationSyncStates,
    cachedResponses,
    storedPlaybackQueues,
    audioDownloads,
    downloadGroups,
    downloadMembers,
  ];
}

typedef $$StoredSongsTableCreateCompanionBuilder =
    StoredSongsCompanion Function({
      required String id,
      required String title,
      Value<String?> artist,
      Value<String?> album,
      Value<int?> durationSecs,
      Value<String?> artworkUrl,
      Value<int?> privilege,
      Value<int?> albumId,
      Value<int?> mixSongId,
      Value<String?> hashStandard,
      Value<String?> hashHigh,
      Value<String?> hashFlac,
      Value<String?> hashHiRes,
      Value<String?> hashSuper,
      Value<DateTime?> lastPlayedAt,
      Value<int> playCount,
      Value<int> rowid,
    });
typedef $$StoredSongsTableUpdateCompanionBuilder =
    StoredSongsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> artist,
      Value<String?> album,
      Value<int?> durationSecs,
      Value<String?> artworkUrl,
      Value<int?> privilege,
      Value<int?> albumId,
      Value<int?> mixSongId,
      Value<String?> hashStandard,
      Value<String?> hashHigh,
      Value<String?> hashFlac,
      Value<String?> hashHiRes,
      Value<String?> hashSuper,
      Value<DateTime?> lastPlayedAt,
      Value<int> playCount,
      Value<int> rowid,
    });

class $$StoredSongsTableFilterComposer
    extends Composer<_$AppDatabase, $StoredSongsTable> {
  $$StoredSongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSecs => $composableBuilder(
    column: $table.durationSecs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get privilege => $composableBuilder(
    column: $table.privilege,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mixSongId => $composableBuilder(
    column: $table.mixSongId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hashStandard => $composableBuilder(
    column: $table.hashStandard,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hashHigh => $composableBuilder(
    column: $table.hashHigh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hashFlac => $composableBuilder(
    column: $table.hashFlac,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hashHiRes => $composableBuilder(
    column: $table.hashHiRes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hashSuper => $composableBuilder(
    column: $table.hashSuper,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredSongsTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredSongsTable> {
  $$StoredSongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSecs => $composableBuilder(
    column: $table.durationSecs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get privilege => $composableBuilder(
    column: $table.privilege,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mixSongId => $composableBuilder(
    column: $table.mixSongId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hashStandard => $composableBuilder(
    column: $table.hashStandard,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hashHigh => $composableBuilder(
    column: $table.hashHigh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hashFlac => $composableBuilder(
    column: $table.hashFlac,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hashHiRes => $composableBuilder(
    column: $table.hashHiRes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hashSuper => $composableBuilder(
    column: $table.hashSuper,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredSongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredSongsTable> {
  $$StoredSongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get album =>
      $composableBuilder(column: $table.album, builder: (column) => column);

  GeneratedColumn<int> get durationSecs => $composableBuilder(
    column: $table.durationSecs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get privilege =>
      $composableBuilder(column: $table.privilege, builder: (column) => column);

  GeneratedColumn<int> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<int> get mixSongId =>
      $composableBuilder(column: $table.mixSongId, builder: (column) => column);

  GeneratedColumn<String> get hashStandard => $composableBuilder(
    column: $table.hashStandard,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hashHigh =>
      $composableBuilder(column: $table.hashHigh, builder: (column) => column);

  GeneratedColumn<String> get hashFlac =>
      $composableBuilder(column: $table.hashFlac, builder: (column) => column);

  GeneratedColumn<String> get hashHiRes =>
      $composableBuilder(column: $table.hashHiRes, builder: (column) => column);

  GeneratedColumn<String> get hashSuper =>
      $composableBuilder(column: $table.hashSuper, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);
}

class $$StoredSongsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredSongsTable,
          StoredSong,
          $$StoredSongsTableFilterComposer,
          $$StoredSongsTableOrderingComposer,
          $$StoredSongsTableAnnotationComposer,
          $$StoredSongsTableCreateCompanionBuilder,
          $$StoredSongsTableUpdateCompanionBuilder,
          (
            StoredSong,
            BaseReferences<_$AppDatabase, $StoredSongsTable, StoredSong>,
          ),
          StoredSong,
          PrefetchHooks Function()
        > {
  $$StoredSongsTableTableManager(_$AppDatabase db, $StoredSongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredSongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredSongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoredSongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> album = const Value.absent(),
                Value<int?> durationSecs = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<int?> privilege = const Value.absent(),
                Value<int?> albumId = const Value.absent(),
                Value<int?> mixSongId = const Value.absent(),
                Value<String?> hashStandard = const Value.absent(),
                Value<String?> hashHigh = const Value.absent(),
                Value<String?> hashFlac = const Value.absent(),
                Value<String?> hashHiRes = const Value.absent(),
                Value<String?> hashSuper = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredSongsCompanion(
                id: id,
                title: title,
                artist: artist,
                album: album,
                durationSecs: durationSecs,
                artworkUrl: artworkUrl,
                privilege: privilege,
                albumId: albumId,
                mixSongId: mixSongId,
                hashStandard: hashStandard,
                hashHigh: hashHigh,
                hashFlac: hashFlac,
                hashHiRes: hashHiRes,
                hashSuper: hashSuper,
                lastPlayedAt: lastPlayedAt,
                playCount: playCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> artist = const Value.absent(),
                Value<String?> album = const Value.absent(),
                Value<int?> durationSecs = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<int?> privilege = const Value.absent(),
                Value<int?> albumId = const Value.absent(),
                Value<int?> mixSongId = const Value.absent(),
                Value<String?> hashStandard = const Value.absent(),
                Value<String?> hashHigh = const Value.absent(),
                Value<String?> hashFlac = const Value.absent(),
                Value<String?> hashHiRes = const Value.absent(),
                Value<String?> hashSuper = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredSongsCompanion.insert(
                id: id,
                title: title,
                artist: artist,
                album: album,
                durationSecs: durationSecs,
                artworkUrl: artworkUrl,
                privilege: privilege,
                albumId: albumId,
                mixSongId: mixSongId,
                hashStandard: hashStandard,
                hashHigh: hashHigh,
                hashFlac: hashFlac,
                hashHiRes: hashHiRes,
                hashSuper: hashSuper,
                lastPlayedAt: lastPlayedAt,
                playCount: playCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredSongsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredSongsTable,
      StoredSong,
      $$StoredSongsTableFilterComposer,
      $$StoredSongsTableOrderingComposer,
      $$StoredSongsTableAnnotationComposer,
      $$StoredSongsTableCreateCompanionBuilder,
      $$StoredSongsTableUpdateCompanionBuilder,
      (
        StoredSong,
        BaseReferences<_$AppDatabase, $StoredSongsTable, StoredSong>,
      ),
      StoredSong,
      PrefetchHooks Function()
    >;
typedef $$StoredPlaylistsTableCreateCompanionBuilder =
    StoredPlaylistsCompanion Function({
      required String localId,
      Value<int?> remoteListId,
      Value<String?> globalCollectionId,
      required String name,
      Value<String?> intro,
      Value<String?> artworkUrl,
      Value<int> count,
      Value<int?> listType,
      Value<int?> creatorUserId,
      Value<String?> creatorName,
      Value<bool> isPrivate,
      Value<bool> isMyFavorite,
      Value<bool> isDefaultCollect,
      Value<bool> tracksLoaded,
      Value<int?> trackSnapshotCount,
      Value<DateTime?> tracksUpdatedAt,
      Value<DateTime?> fullSnapshotUpdatedAt,
      Value<String?> tags,
      Value<int> sortOrder,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<int?> remoteSort,
      Value<int> rowid,
    });
typedef $$StoredPlaylistsTableUpdateCompanionBuilder =
    StoredPlaylistsCompanion Function({
      Value<String> localId,
      Value<int?> remoteListId,
      Value<String?> globalCollectionId,
      Value<String> name,
      Value<String?> intro,
      Value<String?> artworkUrl,
      Value<int> count,
      Value<int?> listType,
      Value<int?> creatorUserId,
      Value<String?> creatorName,
      Value<bool> isPrivate,
      Value<bool> isMyFavorite,
      Value<bool> isDefaultCollect,
      Value<bool> tracksLoaded,
      Value<int?> trackSnapshotCount,
      Value<DateTime?> tracksUpdatedAt,
      Value<DateTime?> fullSnapshotUpdatedAt,
      Value<String?> tags,
      Value<int> sortOrder,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<int?> remoteSort,
      Value<int> rowid,
    });

class $$StoredPlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $StoredPlaylistsTable> {
  $$StoredPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteListId => $composableBuilder(
    column: $table.remoteListId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get globalCollectionId => $composableBuilder(
    column: $table.globalCollectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get intro => $composableBuilder(
    column: $table.intro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listType => $composableBuilder(
    column: $table.listType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creatorUserId => $composableBuilder(
    column: $table.creatorUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creatorName => $composableBuilder(
    column: $table.creatorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMyFavorite => $composableBuilder(
    column: $table.isMyFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultCollect => $composableBuilder(
    column: $table.isDefaultCollect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get tracksLoaded => $composableBuilder(
    column: $table.tracksLoaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackSnapshotCount => $composableBuilder(
    column: $table.trackSnapshotCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get tracksUpdatedAt => $composableBuilder(
    column: $table.tracksUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fullSnapshotUpdatedAt => $composableBuilder(
    column: $table.fullSnapshotUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteSort => $composableBuilder(
    column: $table.remoteSort,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredPlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredPlaylistsTable> {
  $$StoredPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteListId => $composableBuilder(
    column: $table.remoteListId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get globalCollectionId => $composableBuilder(
    column: $table.globalCollectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intro => $composableBuilder(
    column: $table.intro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listType => $composableBuilder(
    column: $table.listType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creatorUserId => $composableBuilder(
    column: $table.creatorUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creatorName => $composableBuilder(
    column: $table.creatorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMyFavorite => $composableBuilder(
    column: $table.isMyFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultCollect => $composableBuilder(
    column: $table.isDefaultCollect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tracksLoaded => $composableBuilder(
    column: $table.tracksLoaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackSnapshotCount => $composableBuilder(
    column: $table.trackSnapshotCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get tracksUpdatedAt => $composableBuilder(
    column: $table.tracksUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fullSnapshotUpdatedAt => $composableBuilder(
    column: $table.fullSnapshotUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteSort => $composableBuilder(
    column: $table.remoteSort,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredPlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredPlaylistsTable> {
  $$StoredPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<int> get remoteListId => $composableBuilder(
    column: $table.remoteListId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get globalCollectionId => $composableBuilder(
    column: $table.globalCollectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get intro =>
      $composableBuilder(column: $table.intro, builder: (column) => column);

  GeneratedColumn<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<int> get listType =>
      $composableBuilder(column: $table.listType, builder: (column) => column);

  GeneratedColumn<int> get creatorUserId => $composableBuilder(
    column: $table.creatorUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creatorName => $composableBuilder(
    column: $table.creatorName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<bool> get isMyFavorite => $composableBuilder(
    column: $table.isMyFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefaultCollect => $composableBuilder(
    column: $table.isDefaultCollect,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get tracksLoaded => $composableBuilder(
    column: $table.tracksLoaded,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trackSnapshotCount => $composableBuilder(
    column: $table.trackSnapshotCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get tracksUpdatedAt => $composableBuilder(
    column: $table.tracksUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fullSnapshotUpdatedAt => $composableBuilder(
    column: $table.fullSnapshotUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get remoteSort => $composableBuilder(
    column: $table.remoteSort,
    builder: (column) => column,
  );
}

class $$StoredPlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredPlaylistsTable,
          StoredPlaylist,
          $$StoredPlaylistsTableFilterComposer,
          $$StoredPlaylistsTableOrderingComposer,
          $$StoredPlaylistsTableAnnotationComposer,
          $$StoredPlaylistsTableCreateCompanionBuilder,
          $$StoredPlaylistsTableUpdateCompanionBuilder,
          (
            StoredPlaylist,
            BaseReferences<
              _$AppDatabase,
              $StoredPlaylistsTable,
              StoredPlaylist
            >,
          ),
          StoredPlaylist,
          PrefetchHooks Function()
        > {
  $$StoredPlaylistsTableTableManager(
    _$AppDatabase db,
    $StoredPlaylistsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoredPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<int?> remoteListId = const Value.absent(),
                Value<String?> globalCollectionId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> intro = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int?> listType = const Value.absent(),
                Value<int?> creatorUserId = const Value.absent(),
                Value<String?> creatorName = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<bool> isMyFavorite = const Value.absent(),
                Value<bool> isDefaultCollect = const Value.absent(),
                Value<bool> tracksLoaded = const Value.absent(),
                Value<int?> trackSnapshotCount = const Value.absent(),
                Value<DateTime?> tracksUpdatedAt = const Value.absent(),
                Value<DateTime?> fullSnapshotUpdatedAt = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int?> remoteSort = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredPlaylistsCompanion(
                localId: localId,
                remoteListId: remoteListId,
                globalCollectionId: globalCollectionId,
                name: name,
                intro: intro,
                artworkUrl: artworkUrl,
                count: count,
                listType: listType,
                creatorUserId: creatorUserId,
                creatorName: creatorName,
                isPrivate: isPrivate,
                isMyFavorite: isMyFavorite,
                isDefaultCollect: isDefaultCollect,
                tracksLoaded: tracksLoaded,
                trackSnapshotCount: trackSnapshotCount,
                tracksUpdatedAt: tracksUpdatedAt,
                fullSnapshotUpdatedAt: fullSnapshotUpdatedAt,
                tags: tags,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                remoteSort: remoteSort,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<int?> remoteListId = const Value.absent(),
                Value<String?> globalCollectionId = const Value.absent(),
                required String name,
                Value<String?> intro = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int?> listType = const Value.absent(),
                Value<int?> creatorUserId = const Value.absent(),
                Value<String?> creatorName = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<bool> isMyFavorite = const Value.absent(),
                Value<bool> isDefaultCollect = const Value.absent(),
                Value<bool> tracksLoaded = const Value.absent(),
                Value<int?> trackSnapshotCount = const Value.absent(),
                Value<DateTime?> tracksUpdatedAt = const Value.absent(),
                Value<DateTime?> fullSnapshotUpdatedAt = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int?> remoteSort = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredPlaylistsCompanion.insert(
                localId: localId,
                remoteListId: remoteListId,
                globalCollectionId: globalCollectionId,
                name: name,
                intro: intro,
                artworkUrl: artworkUrl,
                count: count,
                listType: listType,
                creatorUserId: creatorUserId,
                creatorName: creatorName,
                isPrivate: isPrivate,
                isMyFavorite: isMyFavorite,
                isDefaultCollect: isDefaultCollect,
                tracksLoaded: tracksLoaded,
                trackSnapshotCount: trackSnapshotCount,
                tracksUpdatedAt: tracksUpdatedAt,
                fullSnapshotUpdatedAt: fullSnapshotUpdatedAt,
                tags: tags,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                remoteSort: remoteSort,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredPlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredPlaylistsTable,
      StoredPlaylist,
      $$StoredPlaylistsTableFilterComposer,
      $$StoredPlaylistsTableOrderingComposer,
      $$StoredPlaylistsTableAnnotationComposer,
      $$StoredPlaylistsTableCreateCompanionBuilder,
      $$StoredPlaylistsTableUpdateCompanionBuilder,
      (
        StoredPlaylist,
        BaseReferences<_$AppDatabase, $StoredPlaylistsTable, StoredPlaylist>,
      ),
      StoredPlaylist,
      PrefetchHooks Function()
    >;
typedef $$LibraryPinsTableCreateCompanionBuilder =
    LibraryPinsCompanion Function({
      required int userId,
      required String playlistLocalId,
      required int position,
      Value<int> rowid,
    });
typedef $$LibraryPinsTableUpdateCompanionBuilder =
    LibraryPinsCompanion Function({
      Value<int> userId,
      Value<String> playlistLocalId,
      Value<int> position,
      Value<int> rowid,
    });

class $$LibraryPinsTableFilterComposer
    extends Composer<_$AppDatabase, $LibraryPinsTable> {
  $$LibraryPinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibraryPinsTableOrderingComposer
    extends Composer<_$AppDatabase, $LibraryPinsTable> {
  $$LibraryPinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibraryPinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LibraryPinsTable> {
  $$LibraryPinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$LibraryPinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryPinsTable,
          LibraryPin,
          $$LibraryPinsTableFilterComposer,
          $$LibraryPinsTableOrderingComposer,
          $$LibraryPinsTableAnnotationComposer,
          $$LibraryPinsTableCreateCompanionBuilder,
          $$LibraryPinsTableUpdateCompanionBuilder,
          (
            LibraryPin,
            BaseReferences<_$AppDatabase, $LibraryPinsTable, LibraryPin>,
          ),
          LibraryPin,
          PrefetchHooks Function()
        > {
  $$LibraryPinsTableTableManager(_$AppDatabase db, $LibraryPinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryPinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryPinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibraryPinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<String> playlistLocalId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryPinsCompanion(
                userId: userId,
                playlistLocalId: playlistLocalId,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int userId,
                required String playlistLocalId,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => LibraryPinsCompanion.insert(
                userId: userId,
                playlistLocalId: playlistLocalId,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryPinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryPinsTable,
      LibraryPin,
      $$LibraryPinsTableFilterComposer,
      $$LibraryPinsTableOrderingComposer,
      $$LibraryPinsTableAnnotationComposer,
      $$LibraryPinsTableCreateCompanionBuilder,
      $$LibraryPinsTableUpdateCompanionBuilder,
      (
        LibraryPin,
        BaseReferences<_$AppDatabase, $LibraryPinsTable, LibraryPin>,
      ),
      LibraryPin,
      PrefetchHooks Function()
    >;
typedef $$StoredPlaylistTracksTableCreateCompanionBuilder =
    StoredPlaylistTracksCompanion Function({
      required String playlistLocalId,
      required String songId,
      Value<int?> fileId,
      Value<int?> collectTimeSecs,
      Value<int> position,
      Value<int> rowid,
    });
typedef $$StoredPlaylistTracksTableUpdateCompanionBuilder =
    StoredPlaylistTracksCompanion Function({
      Value<String> playlistLocalId,
      Value<String> songId,
      Value<int?> fileId,
      Value<int?> collectTimeSecs,
      Value<int> position,
      Value<int> rowid,
    });

class $$StoredPlaylistTracksTableFilterComposer
    extends Composer<_$AppDatabase, $StoredPlaylistTracksTable> {
  $$StoredPlaylistTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get collectTimeSecs => $composableBuilder(
    column: $table.collectTimeSecs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredPlaylistTracksTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredPlaylistTracksTable> {
  $$StoredPlaylistTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get collectTimeSecs => $composableBuilder(
    column: $table.collectTimeSecs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredPlaylistTracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredPlaylistTracksTable> {
  $$StoredPlaylistTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get playlistLocalId => $composableBuilder(
    column: $table.playlistLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<int> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<int> get collectTimeSecs => $composableBuilder(
    column: $table.collectTimeSecs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$StoredPlaylistTracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredPlaylistTracksTable,
          StoredPlaylistTrack,
          $$StoredPlaylistTracksTableFilterComposer,
          $$StoredPlaylistTracksTableOrderingComposer,
          $$StoredPlaylistTracksTableAnnotationComposer,
          $$StoredPlaylistTracksTableCreateCompanionBuilder,
          $$StoredPlaylistTracksTableUpdateCompanionBuilder,
          (
            StoredPlaylistTrack,
            BaseReferences<
              _$AppDatabase,
              $StoredPlaylistTracksTable,
              StoredPlaylistTrack
            >,
          ),
          StoredPlaylistTrack,
          PrefetchHooks Function()
        > {
  $$StoredPlaylistTracksTableTableManager(
    _$AppDatabase db,
    $StoredPlaylistTracksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredPlaylistTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredPlaylistTracksTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StoredPlaylistTracksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> playlistLocalId = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<int?> fileId = const Value.absent(),
                Value<int?> collectTimeSecs = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredPlaylistTracksCompanion(
                playlistLocalId: playlistLocalId,
                songId: songId,
                fileId: fileId,
                collectTimeSecs: collectTimeSecs,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String playlistLocalId,
                required String songId,
                Value<int?> fileId = const Value.absent(),
                Value<int?> collectTimeSecs = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredPlaylistTracksCompanion.insert(
                playlistLocalId: playlistLocalId,
                songId: songId,
                fileId: fileId,
                collectTimeSecs: collectTimeSecs,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredPlaylistTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredPlaylistTracksTable,
      StoredPlaylistTrack,
      $$StoredPlaylistTracksTableFilterComposer,
      $$StoredPlaylistTracksTableOrderingComposer,
      $$StoredPlaylistTracksTableAnnotationComposer,
      $$StoredPlaylistTracksTableCreateCompanionBuilder,
      $$StoredPlaylistTracksTableUpdateCompanionBuilder,
      (
        StoredPlaylistTrack,
        BaseReferences<
          _$AppDatabase,
          $StoredPlaylistTracksTable,
          StoredPlaylistTrack
        >,
      ),
      StoredPlaylistTrack,
      PrefetchHooks Function()
    >;
typedef $$LibrarySyncStatesTableCreateCompanionBuilder =
    LibrarySyncStatesCompanion Function({
      Value<int> singletonId,
      required int userId,
      Value<bool> baselineComplete,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastError,
    });
typedef $$LibrarySyncStatesTableUpdateCompanionBuilder =
    LibrarySyncStatesCompanion Function({
      Value<int> singletonId,
      Value<int> userId,
      Value<bool> baselineComplete,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastError,
    });

class $$LibrarySyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $LibrarySyncStatesTable> {
  $$LibrarySyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get baselineComplete => $composableBuilder(
    column: $table.baselineComplete,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibrarySyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $LibrarySyncStatesTable> {
  $$LibrarySyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get baselineComplete => $composableBuilder(
    column: $table.baselineComplete,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibrarySyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LibrarySyncStatesTable> {
  $$LibrarySyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<bool> get baselineComplete => $composableBuilder(
    column: $table.baselineComplete,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$LibrarySyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibrarySyncStatesTable,
          LibrarySyncState,
          $$LibrarySyncStatesTableFilterComposer,
          $$LibrarySyncStatesTableOrderingComposer,
          $$LibrarySyncStatesTableAnnotationComposer,
          $$LibrarySyncStatesTableCreateCompanionBuilder,
          $$LibrarySyncStatesTableUpdateCompanionBuilder,
          (
            LibrarySyncState,
            BaseReferences<
              _$AppDatabase,
              $LibrarySyncStatesTable,
              LibrarySyncState
            >,
          ),
          LibrarySyncState,
          PrefetchHooks Function()
        > {
  $$LibrarySyncStatesTableTableManager(
    _$AppDatabase db,
    $LibrarySyncStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibrarySyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibrarySyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibrarySyncStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> singletonId = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<bool> baselineComplete = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => LibrarySyncStatesCompanion(
                singletonId: singletonId,
                userId: userId,
                baselineComplete: baselineComplete,
                lastSyncedAt: lastSyncedAt,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> singletonId = const Value.absent(),
                required int userId,
                Value<bool> baselineComplete = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => LibrarySyncStatesCompanion.insert(
                singletonId: singletonId,
                userId: userId,
                baselineComplete: baselineComplete,
                lastSyncedAt: lastSyncedAt,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibrarySyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibrarySyncStatesTable,
      LibrarySyncState,
      $$LibrarySyncStatesTableFilterComposer,
      $$LibrarySyncStatesTableOrderingComposer,
      $$LibrarySyncStatesTableAnnotationComposer,
      $$LibrarySyncStatesTableCreateCompanionBuilder,
      $$LibrarySyncStatesTableUpdateCompanionBuilder,
      (
        LibrarySyncState,
        BaseReferences<
          _$AppDatabase,
          $LibrarySyncStatesTable,
          LibrarySyncState
        >,
      ),
      LibrarySyncState,
      PrefetchHooks Function()
    >;
typedef $$StoredRecommendationProfilesTableCreateCompanionBuilder =
    StoredRecommendationProfilesCompanion Function({
      required int userId,
      required String songKey,
      required int action,
      Value<String?> standardHash,
      Value<int?> mixSongId,
      required int eventTimeMs,
      Value<int> count,
      Value<int> sourceBits,
      Value<int> rowid,
    });
typedef $$StoredRecommendationProfilesTableUpdateCompanionBuilder =
    StoredRecommendationProfilesCompanion Function({
      Value<int> userId,
      Value<String> songKey,
      Value<int> action,
      Value<String?> standardHash,
      Value<int?> mixSongId,
      Value<int> eventTimeMs,
      Value<int> count,
      Value<int> sourceBits,
      Value<int> rowid,
    });

class $$StoredRecommendationProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $StoredRecommendationProfilesTable> {
  $$StoredRecommendationProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get standardHash => $composableBuilder(
    column: $table.standardHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mixSongId => $composableBuilder(
    column: $table.mixSongId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventTimeMs => $composableBuilder(
    column: $table.eventTimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceBits => $composableBuilder(
    column: $table.sourceBits,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredRecommendationProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredRecommendationProfilesTable> {
  $$StoredRecommendationProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get standardHash => $composableBuilder(
    column: $table.standardHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mixSongId => $composableBuilder(
    column: $table.mixSongId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventTimeMs => $composableBuilder(
    column: $table.eventTimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceBits => $composableBuilder(
    column: $table.sourceBits,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredRecommendationProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredRecommendationProfilesTable> {
  $$StoredRecommendationProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get songKey =>
      $composableBuilder(column: $table.songKey, builder: (column) => column);

  GeneratedColumn<int> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get standardHash => $composableBuilder(
    column: $table.standardHash,
    builder: (column) => column,
  );

  GeneratedColumn<int> get mixSongId =>
      $composableBuilder(column: $table.mixSongId, builder: (column) => column);

  GeneratedColumn<int> get eventTimeMs => $composableBuilder(
    column: $table.eventTimeMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<int> get sourceBits => $composableBuilder(
    column: $table.sourceBits,
    builder: (column) => column,
  );
}

class $$StoredRecommendationProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredRecommendationProfilesTable,
          StoredRecommendationProfile,
          $$StoredRecommendationProfilesTableFilterComposer,
          $$StoredRecommendationProfilesTableOrderingComposer,
          $$StoredRecommendationProfilesTableAnnotationComposer,
          $$StoredRecommendationProfilesTableCreateCompanionBuilder,
          $$StoredRecommendationProfilesTableUpdateCompanionBuilder,
          (
            StoredRecommendationProfile,
            BaseReferences<
              _$AppDatabase,
              $StoredRecommendationProfilesTable,
              StoredRecommendationProfile
            >,
          ),
          StoredRecommendationProfile,
          PrefetchHooks Function()
        > {
  $$StoredRecommendationProfilesTableTableManager(
    _$AppDatabase db,
    $StoredRecommendationProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredRecommendationProfilesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StoredRecommendationProfilesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StoredRecommendationProfilesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<String> songKey = const Value.absent(),
                Value<int> action = const Value.absent(),
                Value<String?> standardHash = const Value.absent(),
                Value<int?> mixSongId = const Value.absent(),
                Value<int> eventTimeMs = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int> sourceBits = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredRecommendationProfilesCompanion(
                userId: userId,
                songKey: songKey,
                action: action,
                standardHash: standardHash,
                mixSongId: mixSongId,
                eventTimeMs: eventTimeMs,
                count: count,
                sourceBits: sourceBits,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int userId,
                required String songKey,
                required int action,
                Value<String?> standardHash = const Value.absent(),
                Value<int?> mixSongId = const Value.absent(),
                required int eventTimeMs,
                Value<int> count = const Value.absent(),
                Value<int> sourceBits = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoredRecommendationProfilesCompanion.insert(
                userId: userId,
                songKey: songKey,
                action: action,
                standardHash: standardHash,
                mixSongId: mixSongId,
                eventTimeMs: eventTimeMs,
                count: count,
                sourceBits: sourceBits,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredRecommendationProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredRecommendationProfilesTable,
      StoredRecommendationProfile,
      $$StoredRecommendationProfilesTableFilterComposer,
      $$StoredRecommendationProfilesTableOrderingComposer,
      $$StoredRecommendationProfilesTableAnnotationComposer,
      $$StoredRecommendationProfilesTableCreateCompanionBuilder,
      $$StoredRecommendationProfilesTableUpdateCompanionBuilder,
      (
        StoredRecommendationProfile,
        BaseReferences<
          _$AppDatabase,
          $StoredRecommendationProfilesTable,
          StoredRecommendationProfile
        >,
      ),
      StoredRecommendationProfile,
      PrefetchHooks Function()
    >;
typedef $$RecommendationSyncStatesTableCreateCompanionBuilder =
    RecommendationSyncStatesCompanion Function({
      Value<int> userId,
      required String dayKey,
      Value<int> successCount,
      Value<DateTime?> nextAllowedAt,
    });
typedef $$RecommendationSyncStatesTableUpdateCompanionBuilder =
    RecommendationSyncStatesCompanion Function({
      Value<int> userId,
      Value<String> dayKey,
      Value<int> successCount,
      Value<DateTime?> nextAllowedAt,
    });

class $$RecommendationSyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $RecommendationSyncStatesTable> {
  $$RecommendationSyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAllowedAt => $composableBuilder(
    column: $table.nextAllowedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecommendationSyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $RecommendationSyncStatesTable> {
  $$RecommendationSyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAllowedAt => $composableBuilder(
    column: $table.nextAllowedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecommendationSyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecommendationSyncStatesTable> {
  $$RecommendationSyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextAllowedAt => $composableBuilder(
    column: $table.nextAllowedAt,
    builder: (column) => column,
  );
}

class $$RecommendationSyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecommendationSyncStatesTable,
          RecommendationSyncState,
          $$RecommendationSyncStatesTableFilterComposer,
          $$RecommendationSyncStatesTableOrderingComposer,
          $$RecommendationSyncStatesTableAnnotationComposer,
          $$RecommendationSyncStatesTableCreateCompanionBuilder,
          $$RecommendationSyncStatesTableUpdateCompanionBuilder,
          (
            RecommendationSyncState,
            BaseReferences<
              _$AppDatabase,
              $RecommendationSyncStatesTable,
              RecommendationSyncState
            >,
          ),
          RecommendationSyncState,
          PrefetchHooks Function()
        > {
  $$RecommendationSyncStatesTableTableManager(
    _$AppDatabase db,
    $RecommendationSyncStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecommendationSyncStatesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$RecommendationSyncStatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RecommendationSyncStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<String> dayKey = const Value.absent(),
                Value<int> successCount = const Value.absent(),
                Value<DateTime?> nextAllowedAt = const Value.absent(),
              }) => RecommendationSyncStatesCompanion(
                userId: userId,
                dayKey: dayKey,
                successCount: successCount,
                nextAllowedAt: nextAllowedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                required String dayKey,
                Value<int> successCount = const Value.absent(),
                Value<DateTime?> nextAllowedAt = const Value.absent(),
              }) => RecommendationSyncStatesCompanion.insert(
                userId: userId,
                dayKey: dayKey,
                successCount: successCount,
                nextAllowedAt: nextAllowedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecommendationSyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecommendationSyncStatesTable,
      RecommendationSyncState,
      $$RecommendationSyncStatesTableFilterComposer,
      $$RecommendationSyncStatesTableOrderingComposer,
      $$RecommendationSyncStatesTableAnnotationComposer,
      $$RecommendationSyncStatesTableCreateCompanionBuilder,
      $$RecommendationSyncStatesTableUpdateCompanionBuilder,
      (
        RecommendationSyncState,
        BaseReferences<
          _$AppDatabase,
          $RecommendationSyncStatesTable,
          RecommendationSyncState
        >,
      ),
      RecommendationSyncState,
      PrefetchHooks Function()
    >;
typedef $$CachedResponsesTableCreateCompanionBuilder =
    CachedResponsesCompanion Function({
      required String cacheKey,
      Value<int?> accountUserId,
      required int codecVersion,
      required String payload,
      required DateTime updatedAt,
      required DateTime lastAccessedAt,
      Value<int> rowid,
    });
typedef $$CachedResponsesTableUpdateCompanionBuilder =
    CachedResponsesCompanion Function({
      Value<String> cacheKey,
      Value<int?> accountUserId,
      Value<int> codecVersion,
      Value<String> payload,
      Value<DateTime> updatedAt,
      Value<DateTime> lastAccessedAt,
      Value<int> rowid,
    });

class $$CachedResponsesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get accountUserId => $composableBuilder(
    column: $table.accountUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedResponsesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get accountUserId => $composableBuilder(
    column: $table.accountUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedResponsesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<int> get accountUserId => $composableBuilder(
    column: $table.accountUserId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => column,
  );
}

class $$CachedResponsesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedResponsesTable,
          CachedResponse,
          $$CachedResponsesTableFilterComposer,
          $$CachedResponsesTableOrderingComposer,
          $$CachedResponsesTableAnnotationComposer,
          $$CachedResponsesTableCreateCompanionBuilder,
          $$CachedResponsesTableUpdateCompanionBuilder,
          (
            CachedResponse,
            BaseReferences<
              _$AppDatabase,
              $CachedResponsesTable,
              CachedResponse
            >,
          ),
          CachedResponse,
          PrefetchHooks Function()
        > {
  $$CachedResponsesTableTableManager(
    _$AppDatabase db,
    $CachedResponsesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedResponsesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedResponsesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedResponsesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<int?> accountUserId = const Value.absent(),
                Value<int> codecVersion = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime> lastAccessedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedResponsesCompanion(
                cacheKey: cacheKey,
                accountUserId: accountUserId,
                codecVersion: codecVersion,
                payload: payload,
                updatedAt: updatedAt,
                lastAccessedAt: lastAccessedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                Value<int?> accountUserId = const Value.absent(),
                required int codecVersion,
                required String payload,
                required DateTime updatedAt,
                required DateTime lastAccessedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedResponsesCompanion.insert(
                cacheKey: cacheKey,
                accountUserId: accountUserId,
                codecVersion: codecVersion,
                payload: payload,
                updatedAt: updatedAt,
                lastAccessedAt: lastAccessedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedResponsesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedResponsesTable,
      CachedResponse,
      $$CachedResponsesTableFilterComposer,
      $$CachedResponsesTableOrderingComposer,
      $$CachedResponsesTableAnnotationComposer,
      $$CachedResponsesTableCreateCompanionBuilder,
      $$CachedResponsesTableUpdateCompanionBuilder,
      (
        CachedResponse,
        BaseReferences<_$AppDatabase, $CachedResponsesTable, CachedResponse>,
      ),
      CachedResponse,
      PrefetchHooks Function()
    >;
typedef $$StoredPlaybackQueuesTableCreateCompanionBuilder =
    StoredPlaybackQueuesCompanion Function({
      Value<int> userId,
      required int codecVersion,
      required String payload,
      required DateTime updatedAt,
    });
typedef $$StoredPlaybackQueuesTableUpdateCompanionBuilder =
    StoredPlaybackQueuesCompanion Function({
      Value<int> userId,
      Value<int> codecVersion,
      Value<String> payload,
      Value<DateTime> updatedAt,
    });

class $$StoredPlaybackQueuesTableFilterComposer
    extends Composer<_$AppDatabase, $StoredPlaybackQueuesTable> {
  $$StoredPlaybackQueuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredPlaybackQueuesTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredPlaybackQueuesTable> {
  $$StoredPlaybackQueuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredPlaybackQueuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredPlaybackQueuesTable> {
  $$StoredPlaybackQueuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get codecVersion => $composableBuilder(
    column: $table.codecVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StoredPlaybackQueuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredPlaybackQueuesTable,
          StoredPlaybackQueue,
          $$StoredPlaybackQueuesTableFilterComposer,
          $$StoredPlaybackQueuesTableOrderingComposer,
          $$StoredPlaybackQueuesTableAnnotationComposer,
          $$StoredPlaybackQueuesTableCreateCompanionBuilder,
          $$StoredPlaybackQueuesTableUpdateCompanionBuilder,
          (
            StoredPlaybackQueue,
            BaseReferences<
              _$AppDatabase,
              $StoredPlaybackQueuesTable,
              StoredPlaybackQueue
            >,
          ),
          StoredPlaybackQueue,
          PrefetchHooks Function()
        > {
  $$StoredPlaybackQueuesTableTableManager(
    _$AppDatabase db,
    $StoredPlaybackQueuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredPlaybackQueuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredPlaybackQueuesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StoredPlaybackQueuesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<int> codecVersion = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => StoredPlaybackQueuesCompanion(
                userId: userId,
                codecVersion: codecVersion,
                payload: payload,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                required int codecVersion,
                required String payload,
                required DateTime updatedAt,
              }) => StoredPlaybackQueuesCompanion.insert(
                userId: userId,
                codecVersion: codecVersion,
                payload: payload,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredPlaybackQueuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredPlaybackQueuesTable,
      StoredPlaybackQueue,
      $$StoredPlaybackQueuesTableFilterComposer,
      $$StoredPlaybackQueuesTableOrderingComposer,
      $$StoredPlaybackQueuesTableAnnotationComposer,
      $$StoredPlaybackQueuesTableCreateCompanionBuilder,
      $$StoredPlaybackQueuesTableUpdateCompanionBuilder,
      (
        StoredPlaybackQueue,
        BaseReferences<
          _$AppDatabase,
          $StoredPlaybackQueuesTable,
          StoredPlaybackQueue
        >,
      ),
      StoredPlaybackQueue,
      PrefetchHooks Function()
    >;
typedef $$AudioDownloadsTableCreateCompanionBuilder =
    AudioDownloadsCompanion Function({
      Value<int> id,
      required int owner,
      required String songId,
      required String songData,
      required String requestedQuality,
      required bool allowLower,
      required String resourceVersion,
      required String state,
      Value<String?> actualQuality,
      Value<String?> extensionName,
      Value<int> receivedBytes,
      Value<int?> totalBytes,
      Value<String?> entityTag,
      Value<String?> sourceIdentity,
      Value<String?> digest,
      Value<String?> problem,
      Value<int> priority,
      required DateTime createdAt,
    });
typedef $$AudioDownloadsTableUpdateCompanionBuilder =
    AudioDownloadsCompanion Function({
      Value<int> id,
      Value<int> owner,
      Value<String> songId,
      Value<String> songData,
      Value<String> requestedQuality,
      Value<bool> allowLower,
      Value<String> resourceVersion,
      Value<String> state,
      Value<String?> actualQuality,
      Value<String?> extensionName,
      Value<int> receivedBytes,
      Value<int?> totalBytes,
      Value<String?> entityTag,
      Value<String?> sourceIdentity,
      Value<String?> digest,
      Value<String?> problem,
      Value<int> priority,
      Value<DateTime> createdAt,
    });

final class $$AudioDownloadsTableReferences
    extends BaseReferences<_$AppDatabase, $AudioDownloadsTable, AudioDownload> {
  $$AudioDownloadsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$DownloadMembersTable, List<DownloadMember>>
  _downloadMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.downloadMembers,
    aliasName: 'audio_downloads__id__download_members__download_id',
  );

  $$DownloadMembersTableProcessedTableManager get downloadMembersRefs {
    final manager = $$DownloadMembersTableTableManager(
      $_db,
      $_db.downloadMembers,
    ).filter((f) => f.downloadId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _downloadMembersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AudioDownloadsTableFilterComposer
    extends Composer<_$AppDatabase, $AudioDownloadsTable> {
  $$AudioDownloadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get owner => $composableBuilder(
    column: $table.owner,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songData => $composableBuilder(
    column: $table.songData,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestedQuality => $composableBuilder(
    column: $table.requestedQuality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowLower => $composableBuilder(
    column: $table.allowLower,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resourceVersion => $composableBuilder(
    column: $table.resourceVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actualQuality => $composableBuilder(
    column: $table.actualQuality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extensionName => $composableBuilder(
    column: $table.extensionName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityTag => $composableBuilder(
    column: $table.entityTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceIdentity => $composableBuilder(
    column: $table.sourceIdentity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get digest => $composableBuilder(
    column: $table.digest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> downloadMembersRefs(
    Expression<bool> Function($$DownloadMembersTableFilterComposer f) f,
  ) {
    final $$DownloadMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadMembers,
      getReferencedColumn: (t) => t.downloadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadMembersTableFilterComposer(
            $db: $db,
            $table: $db.downloadMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AudioDownloadsTableOrderingComposer
    extends Composer<_$AppDatabase, $AudioDownloadsTable> {
  $$AudioDownloadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get owner => $composableBuilder(
    column: $table.owner,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songData => $composableBuilder(
    column: $table.songData,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestedQuality => $composableBuilder(
    column: $table.requestedQuality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowLower => $composableBuilder(
    column: $table.allowLower,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resourceVersion => $composableBuilder(
    column: $table.resourceVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actualQuality => $composableBuilder(
    column: $table.actualQuality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extensionName => $composableBuilder(
    column: $table.extensionName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityTag => $composableBuilder(
    column: $table.entityTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceIdentity => $composableBuilder(
    column: $table.sourceIdentity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get digest => $composableBuilder(
    column: $table.digest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AudioDownloadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AudioDownloadsTable> {
  $$AudioDownloadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get owner =>
      $composableBuilder(column: $table.owner, builder: (column) => column);

  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<String> get songData =>
      $composableBuilder(column: $table.songData, builder: (column) => column);

  GeneratedColumn<String> get requestedQuality => $composableBuilder(
    column: $table.requestedQuality,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowLower => $composableBuilder(
    column: $table.allowLower,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resourceVersion => $composableBuilder(
    column: $table.resourceVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get actualQuality => $composableBuilder(
    column: $table.actualQuality,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extensionName => $composableBuilder(
    column: $table.extensionName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityTag =>
      $composableBuilder(column: $table.entityTag, builder: (column) => column);

  GeneratedColumn<String> get sourceIdentity => $composableBuilder(
    column: $table.sourceIdentity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get digest =>
      $composableBuilder(column: $table.digest, builder: (column) => column);

  GeneratedColumn<String> get problem =>
      $composableBuilder(column: $table.problem, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> downloadMembersRefs<T extends Object>(
    Expression<T> Function($$DownloadMembersTableAnnotationComposer a) f,
  ) {
    final $$DownloadMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadMembers,
      getReferencedColumn: (t) => t.downloadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.downloadMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AudioDownloadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AudioDownloadsTable,
          AudioDownload,
          $$AudioDownloadsTableFilterComposer,
          $$AudioDownloadsTableOrderingComposer,
          $$AudioDownloadsTableAnnotationComposer,
          $$AudioDownloadsTableCreateCompanionBuilder,
          $$AudioDownloadsTableUpdateCompanionBuilder,
          (AudioDownload, $$AudioDownloadsTableReferences),
          AudioDownload,
          PrefetchHooks Function({bool downloadMembersRefs})
        > {
  $$AudioDownloadsTableTableManager(
    _$AppDatabase db,
    $AudioDownloadsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AudioDownloadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AudioDownloadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AudioDownloadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> owner = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<String> songData = const Value.absent(),
                Value<String> requestedQuality = const Value.absent(),
                Value<bool> allowLower = const Value.absent(),
                Value<String> resourceVersion = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> actualQuality = const Value.absent(),
                Value<String?> extensionName = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<String?> entityTag = const Value.absent(),
                Value<String?> sourceIdentity = const Value.absent(),
                Value<String?> digest = const Value.absent(),
                Value<String?> problem = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => AudioDownloadsCompanion(
                id: id,
                owner: owner,
                songId: songId,
                songData: songData,
                requestedQuality: requestedQuality,
                allowLower: allowLower,
                resourceVersion: resourceVersion,
                state: state,
                actualQuality: actualQuality,
                extensionName: extensionName,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                entityTag: entityTag,
                sourceIdentity: sourceIdentity,
                digest: digest,
                problem: problem,
                priority: priority,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int owner,
                required String songId,
                required String songData,
                required String requestedQuality,
                required bool allowLower,
                required String resourceVersion,
                required String state,
                Value<String?> actualQuality = const Value.absent(),
                Value<String?> extensionName = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<String?> entityTag = const Value.absent(),
                Value<String?> sourceIdentity = const Value.absent(),
                Value<String?> digest = const Value.absent(),
                Value<String?> problem = const Value.absent(),
                Value<int> priority = const Value.absent(),
                required DateTime createdAt,
              }) => AudioDownloadsCompanion.insert(
                id: id,
                owner: owner,
                songId: songId,
                songData: songData,
                requestedQuality: requestedQuality,
                allowLower: allowLower,
                resourceVersion: resourceVersion,
                state: state,
                actualQuality: actualQuality,
                extensionName: extensionName,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                entityTag: entityTag,
                sourceIdentity: sourceIdentity,
                digest: digest,
                problem: problem,
                priority: priority,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AudioDownloadsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({downloadMembersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (downloadMembersRefs) db.downloadMembers,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (downloadMembersRefs)
                    await $_getPrefetchedData<
                      AudioDownload,
                      $AudioDownloadsTable,
                      DownloadMember
                    >(
                      currentTable: table,
                      referencedTable: $$AudioDownloadsTableReferences
                          ._downloadMembersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$AudioDownloadsTableReferences(
                            db,
                            table,
                            p0,
                          ).downloadMembersRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.downloadId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AudioDownloadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AudioDownloadsTable,
      AudioDownload,
      $$AudioDownloadsTableFilterComposer,
      $$AudioDownloadsTableOrderingComposer,
      $$AudioDownloadsTableAnnotationComposer,
      $$AudioDownloadsTableCreateCompanionBuilder,
      $$AudioDownloadsTableUpdateCompanionBuilder,
      (AudioDownload, $$AudioDownloadsTableReferences),
      AudioDownload,
      PrefetchHooks Function({bool downloadMembersRefs})
    >;
typedef $$DownloadGroupsTableCreateCompanionBuilder =
    DownloadGroupsCompanion Function({
      Value<int> id,
      required int owner,
      required String title,
      Value<bool> paused,
      required DateTime createdAt,
    });
typedef $$DownloadGroupsTableUpdateCompanionBuilder =
    DownloadGroupsCompanion Function({
      Value<int> id,
      Value<int> owner,
      Value<String> title,
      Value<bool> paused,
      Value<DateTime> createdAt,
    });

final class $$DownloadGroupsTableReferences
    extends BaseReferences<_$AppDatabase, $DownloadGroupsTable, DownloadGroup> {
  $$DownloadGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$DownloadMembersTable, List<DownloadMember>>
  _downloadMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.downloadMembers,
    aliasName: 'download_groups__id__download_members__group_id',
  );

  $$DownloadMembersTableProcessedTableManager get downloadMembersRefs {
    final manager = $$DownloadMembersTableTableManager(
      $_db,
      $_db.downloadMembers,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _downloadMembersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DownloadGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadGroupsTable> {
  $$DownloadGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get owner => $composableBuilder(
    column: $table.owner,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get paused => $composableBuilder(
    column: $table.paused,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> downloadMembersRefs(
    Expression<bool> Function($$DownloadMembersTableFilterComposer f) f,
  ) {
    final $$DownloadMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadMembers,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadMembersTableFilterComposer(
            $db: $db,
            $table: $db.downloadMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DownloadGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadGroupsTable> {
  $$DownloadGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get owner => $composableBuilder(
    column: $table.owner,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get paused => $composableBuilder(
    column: $table.paused,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadGroupsTable> {
  $$DownloadGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get owner =>
      $composableBuilder(column: $table.owner, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get paused =>
      $composableBuilder(column: $table.paused, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> downloadMembersRefs<T extends Object>(
    Expression<T> Function($$DownloadMembersTableAnnotationComposer a) f,
  ) {
    final $$DownloadMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadMembers,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.downloadMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DownloadGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadGroupsTable,
          DownloadGroup,
          $$DownloadGroupsTableFilterComposer,
          $$DownloadGroupsTableOrderingComposer,
          $$DownloadGroupsTableAnnotationComposer,
          $$DownloadGroupsTableCreateCompanionBuilder,
          $$DownloadGroupsTableUpdateCompanionBuilder,
          (DownloadGroup, $$DownloadGroupsTableReferences),
          DownloadGroup,
          PrefetchHooks Function({bool downloadMembersRefs})
        > {
  $$DownloadGroupsTableTableManager(
    _$AppDatabase db,
    $DownloadGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> owner = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<bool> paused = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DownloadGroupsCompanion(
                id: id,
                owner: owner,
                title: title,
                paused: paused,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int owner,
                required String title,
                Value<bool> paused = const Value.absent(),
                required DateTime createdAt,
              }) => DownloadGroupsCompanion.insert(
                id: id,
                owner: owner,
                title: title,
                paused: paused,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DownloadGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({downloadMembersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (downloadMembersRefs) db.downloadMembers,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (downloadMembersRefs)
                    await $_getPrefetchedData<
                      DownloadGroup,
                      $DownloadGroupsTable,
                      DownloadMember
                    >(
                      currentTable: table,
                      referencedTable: $$DownloadGroupsTableReferences
                          ._downloadMembersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DownloadGroupsTableReferences(
                            db,
                            table,
                            p0,
                          ).downloadMembersRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.groupId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DownloadGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadGroupsTable,
      DownloadGroup,
      $$DownloadGroupsTableFilterComposer,
      $$DownloadGroupsTableOrderingComposer,
      $$DownloadGroupsTableAnnotationComposer,
      $$DownloadGroupsTableCreateCompanionBuilder,
      $$DownloadGroupsTableUpdateCompanionBuilder,
      (DownloadGroup, $$DownloadGroupsTableReferences),
      DownloadGroup,
      PrefetchHooks Function({bool downloadMembersRefs})
    >;
typedef $$DownloadMembersTableCreateCompanionBuilder =
    DownloadMembersCompanion Function({
      required int groupId,
      required int downloadId,
      required int position,
      Value<int> rowid,
    });
typedef $$DownloadMembersTableUpdateCompanionBuilder =
    DownloadMembersCompanion Function({
      Value<int> groupId,
      Value<int> downloadId,
      Value<int> position,
      Value<int> rowid,
    });

final class $$DownloadMembersTableReferences
    extends
        BaseReferences<_$AppDatabase, $DownloadMembersTable, DownloadMember> {
  $$DownloadMembersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DownloadGroupsTable _groupIdTable(_$AppDatabase db) => db
      .downloadGroups
      .createAlias('download_members__group_id__download_groups__id');

  $$DownloadGroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<int>('group_id')!;

    final manager = $$DownloadGroupsTableTableManager(
      $_db,
      $_db.downloadGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AudioDownloadsTable _downloadIdTable(_$AppDatabase db) => db
      .audioDownloads
      .createAlias('download_members__download_id__audio_downloads__id');

  $$AudioDownloadsTableProcessedTableManager get downloadId {
    final $_column = $_itemColumn<int>('download_id')!;

    final manager = $$AudioDownloadsTableTableManager(
      $_db,
      $_db.audioDownloads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_downloadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DownloadMembersTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadMembersTable> {
  $$DownloadMembersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$DownloadGroupsTableFilterComposer get groupId {
    final $$DownloadGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.downloadGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadGroupsTableFilterComposer(
            $db: $db,
            $table: $db.downloadGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AudioDownloadsTableFilterComposer get downloadId {
    final $$AudioDownloadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.downloadId,
      referencedTable: $db.audioDownloads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AudioDownloadsTableFilterComposer(
            $db: $db,
            $table: $db.audioDownloads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadMembersTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadMembersTable> {
  $$DownloadMembersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$DownloadGroupsTableOrderingComposer get groupId {
    final $$DownloadGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.downloadGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.downloadGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AudioDownloadsTableOrderingComposer get downloadId {
    final $$AudioDownloadsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.downloadId,
      referencedTable: $db.audioDownloads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AudioDownloadsTableOrderingComposer(
            $db: $db,
            $table: $db.audioDownloads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadMembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadMembersTable> {
  $$DownloadMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$DownloadGroupsTableAnnotationComposer get groupId {
    final $$DownloadGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.downloadGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DownloadGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.downloadGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AudioDownloadsTableAnnotationComposer get downloadId {
    final $$AudioDownloadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.downloadId,
      referencedTable: $db.audioDownloads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AudioDownloadsTableAnnotationComposer(
            $db: $db,
            $table: $db.audioDownloads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadMembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadMembersTable,
          DownloadMember,
          $$DownloadMembersTableFilterComposer,
          $$DownloadMembersTableOrderingComposer,
          $$DownloadMembersTableAnnotationComposer,
          $$DownloadMembersTableCreateCompanionBuilder,
          $$DownloadMembersTableUpdateCompanionBuilder,
          (DownloadMember, $$DownloadMembersTableReferences),
          DownloadMember,
          PrefetchHooks Function({bool groupId, bool downloadId})
        > {
  $$DownloadMembersTableTableManager(
    _$AppDatabase db,
    $DownloadMembersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadMembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> groupId = const Value.absent(),
                Value<int> downloadId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadMembersCompanion(
                groupId: groupId,
                downloadId: downloadId,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int groupId,
                required int downloadId,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => DownloadMembersCompanion.insert(
                groupId: groupId,
                downloadId: downloadId,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DownloadMembersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false, downloadId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.groupId,
                                referencedTable:
                                    $$DownloadMembersTableReferences
                                        ._groupIdTable(db),
                                referencedColumn:
                                    $$DownloadMembersTableReferences
                                        ._groupIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (downloadId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.downloadId,
                                referencedTable:
                                    $$DownloadMembersTableReferences
                                        ._downloadIdTable(db),
                                referencedColumn:
                                    $$DownloadMembersTableReferences
                                        ._downloadIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DownloadMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadMembersTable,
      DownloadMember,
      $$DownloadMembersTableFilterComposer,
      $$DownloadMembersTableOrderingComposer,
      $$DownloadMembersTableAnnotationComposer,
      $$DownloadMembersTableCreateCompanionBuilder,
      $$DownloadMembersTableUpdateCompanionBuilder,
      (DownloadMember, $$DownloadMembersTableReferences),
      DownloadMember,
      PrefetchHooks Function({bool groupId, bool downloadId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$StoredSongsTableTableManager get storedSongs =>
      $$StoredSongsTableTableManager(_db, _db.storedSongs);
  $$StoredPlaylistsTableTableManager get storedPlaylists =>
      $$StoredPlaylistsTableTableManager(_db, _db.storedPlaylists);
  $$LibraryPinsTableTableManager get libraryPins =>
      $$LibraryPinsTableTableManager(_db, _db.libraryPins);
  $$StoredPlaylistTracksTableTableManager get storedPlaylistTracks =>
      $$StoredPlaylistTracksTableTableManager(_db, _db.storedPlaylistTracks);
  $$LibrarySyncStatesTableTableManager get librarySyncStates =>
      $$LibrarySyncStatesTableTableManager(_db, _db.librarySyncStates);
  $$StoredRecommendationProfilesTableTableManager
  get storedRecommendationProfiles =>
      $$StoredRecommendationProfilesTableTableManager(
        _db,
        _db.storedRecommendationProfiles,
      );
  $$RecommendationSyncStatesTableTableManager get recommendationSyncStates =>
      $$RecommendationSyncStatesTableTableManager(
        _db,
        _db.recommendationSyncStates,
      );
  $$CachedResponsesTableTableManager get cachedResponses =>
      $$CachedResponsesTableTableManager(_db, _db.cachedResponses);
  $$StoredPlaybackQueuesTableTableManager get storedPlaybackQueues =>
      $$StoredPlaybackQueuesTableTableManager(_db, _db.storedPlaybackQueues);
  $$AudioDownloadsTableTableManager get audioDownloads =>
      $$AudioDownloadsTableTableManager(_db, _db.audioDownloads);
  $$DownloadGroupsTableTableManager get downloadGroups =>
      $$DownloadGroupsTableTableManager(_db, _db.downloadGroups);
  $$DownloadMembersTableTableManager get downloadMembers =>
      $$DownloadMembersTableTableManager(_db, _db.downloadMembers);
}
