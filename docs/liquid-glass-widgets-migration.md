# Liquid Glass Widgets migration

The app uses the [liquid_glass_widgets 1.31.0 package](https://pub.dev/packages/liquid_glass_widgets/versions/1.31.0) under its iOS 27 theme. The package owns the rendering, corner shapes, highlights, refraction, press feedback and most gestures. KGMusic owns navigation, accessible labels, asynchronous operations, surface roles and content.

| Entry | Package components | KGMusic responsibilities |
| --- | --- | --- |
| Main navigation, desktop navigation, mini-player | `GlassTabBar.minimizable`, `GlassButton`, `GlassContainer` | Route branches, safe insets, first-pointer commit/cancel, layout alongside the mini-player |
| Home, Discover, Library, playlists, account, downloads | `GlassButton`, `GlassListTile`, `GlassAppBar`, `GlassMenu`, `GlassProgressIndicator` | Content layout, playback/actions, list and route state |
| Login, search, song picker, settings | `GlassTextField`, `GlassFormField`, `GlassSwitch`, `GlassSlider`, `GlassSegmentedControl`, `GlassGroupedSection`, `GlassEditMenu` | Input identity, validation, autofill, settings and IME layout |
| Player and lyrics | `GlassSlider`, `GlassButton`, `GlassContainer`, `GlassModalSheet` | Transport, focused lyrics, playback state, album art, offline behavior |
| Context actions, confirmations, modal tasks and transient feedback | `GlassMenu`, `GlassDialog`, `GlassModalSheet`, `GlassToast` | Typed outcomes, navigation and focus, deduplication, asynchronous feedback |
| Diagnostics | `GlassDisclosureGroup`, `GlassMenu`, `GlassEditMenu` | Filtering, file/share actions, text selection |

The old KGMusic shaders and private custom glass widgets were removed, as were
tests of their exact pixel kernels, animation strengths and private keys.
User-facing route, cancel, keyboard, reduced-motion and accessibility tests
remain. Timeline scrubbing follows the library's drag and arrow-key controls.
Its arbitrary point taps do not jump the timeline by design.

MaterialApp, Scaffold/Overlay, focus/semantics, the invisible
RefreshIndicator gesture controller, and basic Flutter widgets are still
infrastructure. The platform owns the keyboard, OS permission prompts and
native file picker. Album-art tint/blur and lyric fades are content
presentation, not reimplementations of glass.

To render actual routes with fixtures, use Flutter's software Impeller test
renderer and the platform's test Vulkan device:

```sh
flutter test --enable-impeller --no-pub tool/preview_ui_test.dart \
  --dart-define=UI_REVIEW_LAYOUT=phone \
  --dart-define=UI_REQUIRE_REFRACTION=true
```

Add `--dart-define=UI_REVIEW_DARK=true` for dark and set distinct
`UI_REVIEW_DIR` output paths. The optional `UI_ARTWORK_DIR` accepts sample
`forest.jpg`, `sea.jpg` and `mountain.jpg` images. The preview aliases two
already-compiled package assets inside the generated test bundle because
1.31.0 uses unprefixed asset names under `FLUTTER_TEST`. App bundles use the
library's package names; no source GLSL is copied.

The software Vulkan output does not establish visual parity on an Android
GLES/Vulkan device, Windows or Linux hardware. On non-Impeller backends the
package chooses its fallback; the explicit KGMusic Reduce Transparency
setting also chooses opaque chrome and disables navigation refraction.
