import 'package:drift/drift.dart';

@DataClassName('AudioDownload')
class AudioDownloads extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get owner => integer()();
  TextColumn get songId => text()();
  TextColumn get songData => text()();
  TextColumn get requestedQuality => text()();
  BoolColumn get allowLower => boolean()();
  TextColumn get resourceVersion => text()();
  TextColumn get state => text()();
  TextColumn get actualQuality => text().nullable()();
  TextColumn get extensionName => text().nullable()();
  IntColumn get receivedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().nullable()();
  TextColumn get entityTag => text().nullable()();
  TextColumn get sourceIdentity => text().nullable()();
  TextColumn get digest => text().nullable()();
  TextColumn get problem => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {owner, songId, resourceVersion, requestedQuality, allowLower},
  ];
}

@DataClassName('DownloadGroup')
class DownloadGroups extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get owner => integer()();
  TextColumn get title => text()();
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('DownloadMember')
class DownloadMembers extends Table {
  IntColumn get groupId => integer().references(DownloadGroups, #id)();
  IntColumn get downloadId => integer().references(AudioDownloads, #id)();
  IntColumn get position => integer()();

  @override
  Set<Column<Object>> get primaryKey => {groupId, downloadId};
}
