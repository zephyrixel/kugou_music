import 'package:flutter/material.dart';

enum MusicDestination {
  home('/', '首页', Icons.home_outlined, Icons.home_rounded),
  discover(
    '/discover',
    '发现',
    Icons.grid_view_outlined,
    Icons.grid_view_rounded,
  ),
  radio('/radio', '电台', Icons.podcasts_outlined, Icons.podcasts_rounded),
  library(
    '/library',
    '资料库',
    Icons.library_music_outlined,
    Icons.library_music_rounded,
  ),
  search('/search', '搜索', Icons.search_rounded, Icons.search_rounded);

  const MusicDestination(this.path, this.label, this.icon, this.selectedIcon);

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  bool matches(String location) =>
      location == path || (this != home && location.startsWith('$path/'));
}
