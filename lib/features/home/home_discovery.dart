import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/models/discovery_card.dart';

// UI placement of the known catalog slots; no semantic claim about their
// remote music/metadata is inferred from the IDs.
const featuredDiscoveryCard = 3001;
const homeDiscoveryCards = [featuredDiscoveryCard, 3014];
const discoveryCollections = [3014, 3102];
const discoverySongLists = [3004, 3005, 3101];
const homeDiscoveryPageSize = 30;

final homeDiscoveryCardProvider = StreamProvider.family<DiscoveryCard, int>((
  ref,
  cardId,
) {
  final userId = ref.watch(
    authControllerProvider.select((auth) => auth.snapshot.userId),
  );
  return ref
      .watch(musicRepositoryProvider)
      .discoveryCard(cardId, userId: userId, pageSize: homeDiscoveryPageSize);
});
