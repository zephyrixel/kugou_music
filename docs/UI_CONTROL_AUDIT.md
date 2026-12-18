# iOS-inspired control review

This is an evaluation of KGMusic's own Flutter UI, not a claim of Apple Music
iOS 27 pixel parity. It compares against the source of the published RC4
(`e1d3e43`). Retain a framework widget when it supplies behavior/semantics
without drawing an unstyled Material control.

| Surface | Finding and acceptance |
| --- | --- |
| Startup, SMS, account return | Cold guest/expired, actual avatar-to-account and sign-out confirmation all use the grouped SMS form; the auth controller and route rules are unchanged. Check real next/done keyboard actions, SMS hints, validation, sending/cooldown/failure and focus, dark at 320dp/large type/IME. An early startup failure remains readable in short windows. |
| Home, Discover, Radio, Search, Library collections, playlists | Existing content shelves, search capsule, playlist overlays and bottom dock already have app-specific designs. Replace spinner-based pull refresh where supplied and style text editing popovers, grouped playlist entry and Back affordances consistently. |
| Player, lyrics and queue | Existing glass menu, seek/volume lens, sheets and animations keep their geometry/behavior; use consistent transport and account symbols. Test loading, buffering, switching, menus and language/Reduced Motion through existing routes. |
| Settings, Account, Diagnostics | Avoid stock discrete marks/value balloon on cache slider. Keep its step/commit semantics and format the accessible value in bytes. Existing adaptive toggles, grouped rows and alert sheets stay. Replace all three diagnostics dropdowns with the shared keyboard-operable glass selection menu. |
| Download management | Existing custom quality/batch/queue and dialogs are retained. The common progress, wait, feedback and Back styling apply without changing transfer behavior. Use the existing real-route download regression suite. |
| Wide window | Preserve the mobile dock; replace the default tall icon rail with a compact leading sidebar and keep the player insets aligned. Destination choice, focus, screen-reader state and short-window scrolling remain available. |
| Feedback | Wheel-style activity, a continuous progress track, and shared lightweight inline/notice treatment replace platform-independent MD3 defaults without faking a percentage. Reduced Motion and screen reader labels are preserved. |

Android notification and system permission/IME UI, desktop system sharing/save
windows and the desktop window frame are platform-owned. Internal `Material`,
`ScaffoldMessenger`, editing widgets, sliders, route containers, and adaptive
switches retain accessibility and input behavior. The local fixture suite
does not certify OEM appearances, a real SMS/backend, native OS permissions or
performance on physical devices.
