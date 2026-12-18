import 'dart:async';

import 'package:kgmusic/core/auth/account_session.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show ChangeNotifierProvider;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/cache/cache_coordinator.dart';
import 'package:kgmusic/core/cache/lyrics_repository.dart';
import 'package:kgmusic/core/cache/music_repository.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_repository.dart';
import 'package:kgmusic/core/logging/app_logging_controller.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/native/lyrics_sdk.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue_sources.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:kgmusic/core/recommendation/recommendation_playback.dart';
import 'package:kgmusic/core/recommendation/recommendation_reporter.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';

final accountSessionProvider = Provider<AccountSession>((ref) {
  final session = AccountSession();
  ref.onDispose(() => unawaited(session.dispose()));
  return session;
});

final musicSdkProvider = Provider<MusicSdk>(
  (ref) => throw UnimplementedError('musicSdkProvider must be overridden'),
);

final lyricsSdkProvider = Provider<LyricsSdk>(
  (ref) => throw UnimplementedError('lyricsSdkProvider must be overridden'),
);

final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) =>
      throw UnimplementedError('libraryRepositoryProvider must be overridden'),
);

final musicRepositoryProvider = Provider<MusicRepository>(
  (ref) =>
      MusicRepository(ref.watch(musicSdkProvider), ref.watch(databaseProvider)),
);

final lyricsRepositoryProvider = Provider<LyricsRepository>(
  (ref) => LyricsRepository(
    ref.watch(lyricsSdkProvider),
    ref.watch(databaseProvider),
  ),
);

final audioHandlerProvider = Provider<MusicAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider must be overridden'),
);

final playbackQueueFactoryProvider = Provider<PlaybackQueueSourceFactory>(
  (ref) => throw UnimplementedError(
    'playbackQueueFactoryProvider must be overridden',
  ),
);

final downloadManagerProvider = Provider<DownloadManager?>((ref) => null);

final downloadViewProvider = StreamProvider<DownloadView>((ref) {
  final manager = ref.watch(downloadManagerProvider);
  final owner = ref.watch(
    authControllerProvider.select((auth) => auth.snapshot.userId),
  );
  if (owner == null || manager == null) {
    return Stream.value((jobs: [], groups: []));
  }
  return manager.watch(owner);
});

final audioCacheProvider = Provider<AudioCacheManager>(
  (ref) => throw UnimplementedError('audioCacheProvider must be overridden'),
);

final appErrorBusProvider = Provider<AppErrorBus>(
  (ref) => throw UnimplementedError('appErrorBusProvider must be overridden'),
);

final appLoggingControllerProvider =
    ChangeNotifierProvider<AppLoggingController>(
      (ref) => throw UnimplementedError(
        'appLoggingControllerProvider must be overridden',
      ),
    );

final appSettingsControllerProvider =
    ChangeNotifierProvider<AppSettingsController>(
      (ref) => throw UnimplementedError(
        'appSettingsControllerProvider must be overridden',
      ),
    );

final recommendationReporterProvider = Provider<RecommendationReporter>(
  (ref) => throw UnimplementedError(
    'recommendationReporterProvider must be overridden',
  ),
);

final recommendationPlaybackProvider = Provider<RecommendationPlayback>(
  (ref) => throw UnimplementedError(
    'recommendationPlaybackProvider must be overridden',
  ),
);

final cacheCoordinatorProvider = Provider<CacheCoordinator>(
  (ref) => CacheCoordinator(
    ref.watch(databaseProvider),
    ref.watch(audioCacheProvider),
  ),
);

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

final authControllerProvider = ChangeNotifierProvider<AuthController>((ref) {
  final controller = AuthController(
    ref.watch(musicSdkProvider),
    ref.watch(secureStorageProvider),
    ref.watch(databaseProvider),
    ref.watch(libraryRepositoryProvider),
    accountSession: ref.watch(accountSessionProvider),
    onSessionCleared: () => ref.read(audioHandlerProvider).clearQueue(),
  );
  unawaited(controller.initialize());
  return controller;
});

final dailyRecommendationsProvider = StreamProvider<List<Song>>((ref) {
  final userId = ref.watch(
    authControllerProvider.select((auth) => auth.snapshot.userId),
  );
  return ref
      .watch(musicRepositoryProvider)
      .everydayRecommendations(userId: userId);
});

final libraryReadyProvider = Provider<bool>((ref) {
  ref.watch(librarySyncStatusProvider);
  return ref.watch(libraryRepositoryProvider).ready;
});

final favoriteSongsProvider = StreamProvider<List<Song>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchFavorites(),
);

final favoriteSongIdsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchFavoriteIds(),
);

/// Per-song view of [favoriteSongIdsProvider]. Song rows watch this instead of
/// the whole set so a heart tap only rebuilds the two rows that changed.
final songIsFavoriteProvider = Provider.autoDispose
    .family<AsyncValue<bool>, String>(
      (ref, songId) => ref.watch(
        favoriteSongIdsProvider.select(
          (ids) => ids.whenData((value) => value.contains(songId)),
        ),
      ),
    );

final historyEntriesProvider = StreamProvider<List<HistoryEntry>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchHistory(),
);

final libraryPlaylistsProvider = StreamProvider<List<Playlist>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchPlaylists(),
);

final libraryPinsProvider = StreamProvider.autoDispose
    .family<List<String>, int>(
      (ref, userId) =>
          ref.watch(libraryRepositoryProvider).watchPinnedPlaylistIds(userId),
    );

final libraryPlaylistWindowProvider = StreamProvider.autoDispose
    .family<LibraryPlaylistWindow, String>(
      (ref, localId) =>
          ref.watch(libraryRepositoryProvider).watchPlaylistWindow(localId),
    );

final librarySyncStatusProvider = StreamProvider<LibrarySyncStatus>(
  (ref) => ref.watch(libraryRepositoryProvider).syncStatuses,
);

final userProfileProvider = StreamProvider<UserProfile>((ref) {
  final userId = ref.watch(
    authControllerProvider.select((auth) => auth.snapshot.userId),
  );
  if (userId == null) return const Stream.empty();
  return ref.watch(musicRepositoryProvider).userProfile(userId);
});

final userVipProvider = StreamProvider<UserVip>((ref) {
  final userId = ref.watch(
    authControllerProvider.select((auth) => auth.snapshot.userId),
  );
  if (userId == null) return const Stream.empty();
  return ref.watch(musicRepositoryProvider).userVip(userId);
});
