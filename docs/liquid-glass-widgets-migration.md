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

Further review against the pinned package removed local overrides for button
press feel, Flutter's duplicate platform input-handle selection, and a
transparent Material ancestor inside sheets. The mini-player open action and
lyric focus/selection now live on the library button. Flat cards use
`GlassContainer.card(solid)`; explicit editorial or membership imagery is
still content styling.

The remaining adapters do not reproduce the library's glass:
- The dock validates route commits around the package's eager and cancel
  callbacks and aligns the mini-player with the actual scrolling layout.
- Sliders filter Flutter's cancel-as-end case, without competing for a gesture.
- Sheet task mode preserves IME space and prevents accidental dismissal;
  context menus wait for the close before navigation or destructive actions.
- The custom header uses the actual sliver shrink offset and one accessible
  title/action group; the package large-title pattern uses a separate app bar.
- App Reduce Transparency uses a solid surface; the library's fallback can
  still blur/transmit background. Unknown progress stays silent about percent
  under Reduce Motion. Track swipe and held seek are playback commands, not
  glass gestures supplied by the package.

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
library's package names; no source GLSL is copied. The view DPR and
`RepaintBoundary.toImage` capture ratio must match. In software Vulkan, a 1×
view captured at 2× can expose the package's interleaved frost rows, including
in an upstream-only bar. This is not a reason to downgrade the glass tier.

The software Vulkan output does not establish visual parity on an Android
GLES/Vulkan device, Windows or Linux hardware. On non-Impeller backends the
package chooses its fallback; the explicit KGMusic Reduce Transparency
setting also chooses opaque chrome and disables navigation refraction.
