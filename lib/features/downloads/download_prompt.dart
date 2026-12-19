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
  late Future<List<Song>> _songs = _loadSongs();
  late AudioQuality _quality = widget.defaultQuality;
  bool _allowLower = false;
  final _selected = <String>{};

  Future<List<Song>> _loadSongs() async => {
    for (final song in await widget.prepare()) song.id: song,
  }.values.toList();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 520),
    child: FutureBuilder<List<Song>>(
      future: _songs,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final failed = !loading && snapshot.hasError;
        final songs = loading ? const <Song>[] : snapshot.data ?? const [];
        final selection = widget.selectTracks
            ? songs.where((song) => _selected.contains(song.id)).toList()
            : songs;
        final allSelected = selection.length == songs.length;
        final hasLowerQuality = _quality != AudioQuality.standard;
        final buttonTitle = switch ((loading, failed, songs.isEmpty)) {
          (true, _, _) => '正在准备歌曲清单',
          (_, true, _) => '加载失败，重试',
          (_, _, true) => '没有可下载的歌曲',
          _ => '下载 ${selection.length} 首',
        };

        // The fitted sheet measures this same form before and after loading.
        // Only the track list may grow; quality never waits for pagination.
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: CustomScrollView(
                shrinkWrap: true,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              widget.title,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.selectionHint case final hint?) Text(hint),
                          const SizedBox(height: 8),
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
                          if (widget.selectTracks && songs.isNotEmpty)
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
                  onPressed: failed
                      ? () => setState(() {
                          _songs = _loadSongs();
                        })
                      : selection.isEmpty
                      ? null
                      : () => Navigator.pop(context, (
                          songs: List<Song>.unmodifiable(selection),
                          quality: _quality,
                          allowLower: hasLowerQuality && _allowLower,
                        )),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading) ...[
                        const ExcludeSemantics(
                          child: KgBusyIndicator(size: 16),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          buttonTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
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
