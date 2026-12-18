import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/home/home_discovery.dart';
import 'package:kgmusic/features/home/home_discovery_section.dart';
import 'package:kgmusic/features/home/recommendation_cards.dart';

/// Browse the existing catalog sections, independently of personal history.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: KgContentWidth(
      child: CustomScrollView(
        key: const PageStorageKey('discovery-catalog'),
        slivers: [
          const KgLargeTitleSliver(
            title: '发现',
            actions: [AccountAvatarButton()],
          ),
          const SliverToBoxAdapter(
            child: HomeDiscoverySection(
              cardId: featuredDiscoveryCard,
              layout: DiscoverySectionLayout.featured,
            ),
          ),
          SliverList.list(
            children: [
              for (final id in discoveryCollections)
                HomeDiscoverySection(cardId: id),
              for (final id in discoverySongLists)
                HomeDiscoverySection(
                  cardId: id,
                  layout: DiscoverySectionLayout.songs,
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: PlaybackInsets.scrollPadding(context)),
          ),
        ],
      ),
    ),
  );
}

class RadioScreen extends StatelessWidget {
  const RadioScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: KgContentWidth(
      child: ListView(
        key: const PageStorageKey('radio-catalog'),
        padding: EdgeInsets.fromLTRB(
          KgSpacing.lg,
          0,
          KgSpacing.lg,
          PlaybackInsets.scrollPadding(context),
        ),
        children: const [
          KgPageHeader(
            title: '电台',
            subtitle: '从你的收听和喜爱出发，发现更多音乐。',
            padding: EdgeInsets.only(top: 24, bottom: 20),
          ),
          RecommendationCards(minCardHeight: 95),
        ],
      ),
    ),
  );
}
