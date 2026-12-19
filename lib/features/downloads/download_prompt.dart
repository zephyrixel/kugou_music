import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/downloads/download_selection.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

Future<void> downloadAtPreferredQuality(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required Future<List<Song>> Function() songs,
  bool showPreparation = false,
}) async {
  final manager = ref.read(downloadManagerProvider);
  if (manager == null) return;
  final owner = manager.session.generation;
  final quality = ref
      .read(appSettingsControllerProvider)
      .settings
      .defaultDownloadQuality;
  try {
    if (showPreparation) showAppMessage(context, '正在准备完整歌曲清单');
    final snapshot = await songs();
    if (!context.mounted) return;
    await _enqueue(context, manager, owner, title, (
      songs: snapshot,
      quality: quality,
      allowLower: false,
    ));
  } catch (_) {
    if (context.mounted) showAppError(context, '无法取得完整歌曲清单，请重试');
  }
}

Future<void> showDownloadPrompt(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required Future<List<Song>> Function() songs,
  bool selectTracks = false,
  String? selectionHint,
}) async {
  final manager = ref.read(downloadManagerProvider);
  if (manager == null) return;
  final owner = manager.session.generation;
  final initial = ref
      .read(appSettingsControllerProvider)
      .settings
      .defaultDownloadQuality;
  final request = await showKgModalBottomSheet<_Request>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DownloadPicker(
      title: title,
      prepare: songs,
      defaultQuality: initial,
      selectTracks: selectTracks,
      selectionHint: selectionHint,
    ),
  );
  if (request == null || !context.mounted) return;
  await _enqueue(context, manager, owner, title, request);
}

Future<void> _enqueue(
  BuildContext context,
  DownloadManager manager,
  int owner,
  String title,
  _Request request,
) async {
  try {
    if (!manager.session.isCurrent(owner)) {
      throw const DownloadFailure(DownloadProblem.unavailable);
    }
    await manager.enqueue(
      title,
      request.songs,
      quality: request.quality,
      allowLower: request.allowLower,
    );
    if (context.mounted) {
      showAppMessage(
        context,
        '下载请求已提交 · ${request.songs.length} 首 · ${request.quality.label}',
      );
    }
  } on DownloadFailure catch (error) {
    if (context.mounted) showAppError(context, error.problem.label);
  } catch (_) {
    if (context.mounted) showAppError(context, '未能加入下载队列，请重试');
  }
}

typedef _Request = ({List<Song> songs, AudioQuality quality, bool allowLower});

class _DownloadPicker extends StatefulWidget {
  const _DownloadPicker({
    required this.title,
    required this.prepare,
    required this.defaultQuality,
    required this.selectTracks,
    this.selectionHint,
  });
  final String title;
  final Future<List<Song>> Function() prepare;
  final AudioQuality defaultQuality;
  final bool selectTracks;
  final String? selectionHint;

  @override
  State<_DownloadPicker> createState() => _DownloadPickerState();
}

class _DownloadPickerState extends State<_DownloadPicker> {
  late Future<List<Song>> _songs = Future.sync(widget.prepare);
  late AudioQuality _quality = widget.defaultQuality;
  bool _allowLower = false;
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 620, maxWidth: 520),
    child: FutureBuilder<List<Song>>(
      future: _songs,
      builder: (context, state) {
        if (state.hasError) {
          return KgErrorView(
            message: '无法取得完整歌曲清单',
            onRetry: () async =>
                setState(() => _songs = Future.sync(widget.prepare)),
          );
        }
        final data = state.data;
        if (data == null) {
          return const KgLoadingView(label: '正在准备歌曲清单', compact: true);
        }
        final songs = {for (final song in data) song.id: song}.values.toList();
        if (songs.isEmpty) return const KgEmptyView('没有可选择的歌曲');
        final selection = widget.selectTracks
            ? songs.where((song) => _selected.contains(song.id)).toList()
            : songs;
        final allSelected = selection.length == songs.length;
        final hasLowerQuality = _quality != AudioQuality.values.first;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: CustomScrollView(
                shrinkWrap: true,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KgSettingsGroup(
                            children: [
                              KgSettingsTile(
                                icon: Icons.graphic_eq_rounded,
                                title: '下载音质',
                                subtitle: _quality.label,
                                onTap: _chooseQuality,
                              ),
                              KgToggleRow(
                                title: '允许较低音质',
                                subtitle: hasLowerQuality
                                    ? '仅在所选音质不可用时'
                                    : '当前已是标准音质',
                                value: hasLowerQuality && _allowLower,
                                onChanged: hasLowerQuality
                                    ? (value) =>
                                          setState(() => _allowLower = value)
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.title,
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.selectionHint case final hint?) Text(hint),
                          if (widget.selectTracks)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: KgGlassAction(
                                onPressed: () => setState(() {
                                  _selected.clear();
                                  if (!allSelected) {
                                    _selected.addAll(
                                      songs.map((song) => song.id),
                                    );
                                  }
                                }),
                                child: Text(
                                  allSelected ? '取消全选' : '全选 ${songs.length} 首',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.selectTracks)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.builder(
                        itemCount: songs.length,
                        itemBuilder: (_, index) => _songRow(songs[index]),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: KgGlassAction(
                  kind: KgGlassActionKind.primary,
                  onPressed: selection.isEmpty
                      ? null
                      : () => Navigator.pop(context, (
                          songs: List<Song>.unmodifiable(selection),
                          quality: _quality,
                          allowLower: hasLowerQuality && _allowLower,
                        )),
                  child: Text('下载 ${selection.length} 首'),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Future<void> _chooseQuality() async {
    final selected = await showQualityPicker(
      context,
      selected: _quality,
      title: '选择下载音质',
    );
    if (mounted && selected != null) {
      setState(() => _quality = selected);
    }
  }

  Widget _songRow(Song song) {
    final selected = _selected.contains(song.id);
    return Semantics(
      container: true,
      checked: selected,
      child: KgGlassRow(
        leading: SongArtwork(
          url: song.artworkUrl,
          cacheId: 'song:${song.id}',
          size: 38,
          radius: 7,
        ),
        title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          song.artistLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: DownloadSelection(selected: selected),
        onTap: () => setState(() {
          if (!_selected.remove(song.id)) _selected.add(song.id);
        }),
      ),
    );
  }
}
