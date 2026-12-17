# Local customization notes

This checkout keeps the official upstream history as its base:

- Upstream: <https://github.com/JitouchApp/Jitouch>
- Base commit/tag: `v2.82.1` (`f8e8d6713f6c71c0af037feb6406bb990c47d5c7`)
- Working branch: `custom/macos27`
- License: GNU GPL v3.0 (see `LICENSE` and the upstream copyright notices)

## Compatibility layer

The legacy `NSPreferencePane` settings bundle is unreliable on macOS 27 and can
open as an empty pane. The first customization pass therefore integrates a
native arm64 menu-bar app with its own programmatic settings window and keeps
the established `com.jitouch.Jitouch` gesture preferences. The reliability
fixes in the engine and the modern app shell come from the GPL-3.0
[Jitouch Modern](https://github.com/kitjub/Jitouch) community fork
(`8c1dcbe4`, 2026-10-01); thanks to its author. The original `jitouch/` and
`prefpane/` sources remain in the tree so the official baseline stays
recoverable.

Local build adjustment: `scripts/build-clt.sh` now automatically falls back to
an older installed SDK when the active Command Line Tools SDK declares
SwiftUI's `@State` as a `SwiftUIMacros.StateMacro` but the CLT toolchain does
not ship that macro plugin. Set `JITOUCH_SDK=/path/to/MacOSX.sdk` to pin one
explicitly.

## Hover gesture hints

The original preference pane animated a hand or stroke when the pointer rested
on a gesture row. The first SwiftUI port dropped that behavior and showed only
static symbols. The restored version reuses the official
`prefpane/GesturePreviewView` renderer inside a hover popover
(`modern/settings/ui/GesturePreview.swift`), honours the left/right hand
preference, covers scroll and side-scrub gestures, and guards unknown gesture
names. `tools/GesturePreviewProbe.m` is run by `make test` to check all 93
built-in animation mappings and confirm each paints frames.

## Simplified Chinese interface
+
+The modern settings window, status-bar menu, preview captions, validation
+messages and shortcut recorder are localized to Simplified Chinese. Gesture and
+action names are translated only for display in
+`modern/settings/ui/ChineseStrings.swift`; the raw English identifiers remain
+the on-disk preference format so existing assignments continue to load and
+save unchanged.
+
+## Local build

```sh
make          # build/build/Jitouch Modern.app (native arm64, ad-hoc signed)
make verify   # check bundle identity and signature
make test     # run the policy / settings / engine / gesture-preview tests
```
