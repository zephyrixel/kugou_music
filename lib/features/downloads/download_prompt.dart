import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

Future<void> showDownloadPrompt(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required Future<List<Song>> Function() songs,
  bool selectTracks = false,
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
    ),
  );
  if (request == null || !context.mounted) return;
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
      showAppMessage(context, '已将 ${request.songs.length} 首加入下载队列');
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
  });
  final String title;
  final Future<List<Song>> Function() prepare;
  final AudioQuality defaultQuality;
  final bool selectTracks;

  @override
  State<_DownloadPicker> createState() => _DownloadPickerState();
}

class _DownloadPickerState extends State<_DownloadPicker> {
  late Future<List<Song>> _songs = widget.prepare();
  late AudioQuality _quality = widget.defaultQuality;
  bool _allowLower = false;
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: widget.selectTracks ? 0.76 : 0.54,
    child: FutureBuilder<List<Song>>(
      future: _songs,
      builder: (context, state) {
        final songs = state.data;
        if (state.hasError) {
          return Center(
            child: KgErrorView(
              message: '无法取得完整歌曲清单',
              onRetry: () async => setState(() => _songs = widget.prepare()),
            ),
          );
        }
        if (songs == null) {
          return const KgLoadingView(label: '正在准备歌曲清单', compact: true);
        }
        final selected = widget.selectTracks
            ? [
                for (final song in songs)
                  if (_selected.contains(song.id)) song,
              ]
            : songs;
        return Column(
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (widget.selectTracks)
              TextButton(
                onPressed: () => setState(() {
                  if (_selected.length == songs.length) {
                    _selected.clear();
                  } else {
                    _selected.addAll(songs.map((song) => song.id));
                  }
                }),
                child: Text(
                  _selected.length == songs.length
                      ? '取消全选'
                      : '全选 ${songs.length} 首',
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: 1 + (widget.selectTracks ? songs.length : 0),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '下载音质',
                            style: TextStyle(
                              color: KgColors.of(context).textMuted,
                            ),
                          ),
                          trailing: KgGlassMenuButton<AudioQuality>(
                            tooltip: '选择下载音质',
                            initialValue: _quality,
                            onSelected: (quality) =>
                                setState(() => _quality = quality),
                            itemBuilder: (_) => [
                              for (final quality in AudioQuality.values)
                                KgGlassMenuItem(
                                  value: quality,
                                  label: quality.label,
                                ),
                            ],
                            child: Text(_quality.label),
                          ),
                        ),
                        KgToggleRow(
                          title: '首选不可用时允许较低音质',
                          value: _allowLower,
                          onChanged: (value) =>
                              setState(() => _allowLower = value),
                        ),
                      ],
                    );
                  }
                  final song = songs[index - 1];
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _selected.contains(song.id),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      song.artistLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        _selected.add(song.id);
                      } else {
                        _selected.remove(song.id);
                      }
                    }),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, (
                          songs: List<Song>.unmodifiable(selected),
                          quality: _quality,
                          allowLower: _allowLower,
                        )),
                  child: Text('下载 ${selected.length} 首'),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
