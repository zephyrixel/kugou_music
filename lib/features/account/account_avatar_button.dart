import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';

class AccountAvatarButton extends ConsumerWidget {
  const AccountAvatarButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    return KgGlassAction.icon(
      tooltip: '账号与会员',
      onPressed: () => context.push('/account'),
      padding: const EdgeInsets.all(5),
      icon: SongArtwork(
        url: profile?.avatarUrl,
        cacheId: 'user:${profile?.userId}',
        placeholderIcon: CupertinoIcons.person_crop_circle,
        size: 36,
        radius: 18,
      ),
    );
  }
}
