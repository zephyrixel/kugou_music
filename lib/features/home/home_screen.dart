import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_refresh.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/cache_policy.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';
import 'package:kgmusic/features/home/discover_sections.dart';
import 'package:kgmusic/features/home/home_discovery.dart';
import 'package:kgmusic/features/home/home_discovery_section.dart';
import 'package:kgmusic/features/home/home_song_shelf.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendations = ref.watch(dailyRecommendationsProvider);
    final songs = recommendations.value ?? const <Song>[];
    return SafeArea(
      bottom: false,
      child: KgContentWidth(
        child: KgRefresh(
          onRefresh: () => _refresh(context, ref),
          child: CustomScrollView(
            key: const PageStorageKey('discover-scroll'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const KgLargeTitleSliver(
                title: '首页',
                actions: [AccountAvatarButton()],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  KgSpacing.lg,
                  KgSpacing.xs,
                  KgSpacing.lg,
                  KgSpacing.section,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DailyRecommendationHero(
                        songs: songs,
                        loading: recommendations.isLoading && songs.isEmpty,
                        failed: recommendations.hasError && songs.isEmpty,
                        onRetry: () =>
                            ref.invalidate(dailyRecommendationsProvider),
                        onPlay: songs.isEmpty
                            ? null
                            : () => _playHomeCollection(
                                context,
                                ref,
                                songs.first,
                                songs,
                                '每日推荐',
                                PlaybackQueueOriginKind.dailyRecommendations,
                              ),
                      ),
                      const _RecentlyPlayedShelf(),
                    ],
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: _homeCards.length,
                itemBuilder: (context, index) => HomeDiscoverySection(
                  cardId: _homeCards[index],
                  rowLayout: index.isOdd,
                ),
              ),
              SliverToBoxAdapter(
                child: Builder(
                  builder: (context) => SizedBox(
                    key: const ValueKey('home-playback-padding'),
                    height: PlaybackInsets.scrollPadding(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static final _homeCards = homeDiscoveryCardIds
      .take(2)
      .toList(growable: false);

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(authControllerProvider).snapshot.userId;
    final repository = ref.read(musicRepositoryProvider);
    try {
      await Future.wait<Object?>([
        repository
            .everydayRecommendations(
              userId: userId,
              mode: CacheLoadMode.forceRefresh,
            )
            .last,
        for (final cardId in _homeCards)
          repository
              .discoveryCard(
                cardId,
                userId: userId,
                pageSize: homeDiscoveryPageSize,
                mode: CacheLoadMode.forceRefresh,
              )
              .last,
      ]);
    } catch (_) {
      if (context.mounted) showAppError(context, '部分首页内容刷新失败，请稍后重试');
    }
    if (!context.mounted) return;
    ref.invalidate(dailyRecommendationsProvider);
    for (final cardId in _homeCards) {
      ref.invalidate(homeDiscoveryCardProvider(cardId));
    }
  }
}

/// Isolated leaf: `historyEntriesProvider` is a live Drift watch that fires on
/// every track change, so keeping it out of [HomeScreen.build] stops playback
/// from rebuilding the hero, the cards and the discovery sections.
class _RecentlyPlayedShelf extends ConsumerWidget {
  const _RecentlyPlayedShelf();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyEntriesProvider);
    if (history.isLoading && !history.hasValue) {
      return const Padding(
        padding: EdgeInsets.only(top: KgSpacing.section),
        child: HomeSongShelfSkeleton(title: '最近播放'),
      );
    }
    final songs = (history.value ?? const [])
        .take(8)
        .map((entry) => entry.song)
        .toList(growable: false);
    if (songs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: KgSpacing.section),
      child: HomeSongShelf(
        title: '最近播放',
        songs: songs,
        scrollKey: 'recent',
        onSongTap: (song) => _playHomeCollection(
          context,
          ref,
          song,
          songs,
          '最近播放',
          PlaybackQueueOriginKind.history,
        ),
        onPlayAll: () => _playHomeCollection(
          context,
          ref,
          songs.first,
          songs,
          '最近播放',
          PlaybackQueueOriginKind.history,
        ),
      ),
    );
  }
}

void _playHomeCollection(
  BuildContext context,
  WidgetRef ref,
  Song song,
  List<Song> songs,
  String title,
  PlaybackQueueOriginKind kind,
) => playSong(
  context,
  ref,
  song,
  queueRequest: PlaybackQueueRequest.snapshot(
    title: title,
    songs: songs,
    kind: kind,
  ),
);
