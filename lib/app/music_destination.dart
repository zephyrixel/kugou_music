import 'package:flutter/cupertino.dart';

enum MusicDestination {
  home('/', '首页', CupertinoIcons.house, CupertinoIcons.house_fill),
  discover(
    '/discover',
    '发现',
    CupertinoIcons.square_grid_2x2,
    CupertinoIcons.square_grid_2x2_fill,
  ),
  radio(
    '/radio',
    '电台',
    CupertinoIcons.dot_radiowaves_left_right,
    CupertinoIcons.dot_radiowaves_left_right,
  ),
  library(
    '/library',
    '资料库',
    CupertinoIcons.music_albums,
    CupertinoIcons.music_albums_fill,
  ),
  search('/search', '搜索', CupertinoIcons.search, CupertinoIcons.search);

  const MusicDestination(this.path, this.label, this.icon, this.selectedIcon);

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  bool matches(String location) =>
      location == path || (this != home && location.startsWith('$path/'));
}
