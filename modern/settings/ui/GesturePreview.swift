import SwiftUI

/// Hover animation for a gesture assignment.
///
/// The original preference pane drew these hints with `GesturePreviewView`
/// (retained from the official v2.82.1 tree). The modern settings window is
/// SwiftUI, so this file hosts that same hand/stroke animation inside a small
/// popover instead of re-implementing every gesture path.
enum GesturePreviewSupport {
    static func supports(_ gesture: String, kind: DeviceKind) -> Bool {
        guard gesture != "All Unassigned Gestures" else { return false }
        return kind.gestureCatalog.contains(gesture)
    }
}

struct GesturePreviewPlayer: NSViewRepresentable {
    let gesture: String
    let device: Int32
    let mirrored: Bool

    func makeNSView(context: Context) -> GesturePreviewView {
        // The legacy initializer is unannotated (`id`), so Swift imports it as
        // failable. It always returns `self`; a failure here would be fatal.
        guard let view = GesturePreviewView(device: device) else {
            fatalError("Unable to create GesturePreviewView")
        }
        view.handed = mirrored ? 1 : 0
        view.create(gesture, forDevice: device)
        if view.hasGesture() {
            view.startTimer()
        }
        return view
    }

    func updateNSView(_ view: GesturePreviewView, context: Context) {
        view.handed = mirrored ? 1 : 0
    }

    static func dismantleNSView(_ view: GesturePreviewView, coordinator: ()) {
        view.stopTimer()
    }
}

struct GesturePreviewBubble: View {
    let gesture: String
    let kind: DeviceKind
    let mirrored: Bool

    private var isMagicMouse: Bool { kind == .magicMouse }

    private var previewWidth: CGFloat { isMagicMouse ? 104 : 180 }
    private var previewHeight: CGFloat { isMagicMouse ? 180 : 135 }

    private var detail: String {
        switch kind {
        case .trackpad: return "Trackpad gesture preview"
        case .magicMouse: return "Magic Mouse gesture preview"
        case .drawing: return "Draw this gesture on the trackpad"
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            GesturePreviewPlayer(
                gesture: gesture,
                device: isMagicMouse ? 1 : 0,
                mirrored: mirrored && kind != .drawing
            )
            .frame(width: previewWidth, height: previewHeight)
            .id("\(gesture)|\(kind.rawValue)|\(mirrored)")

            Text(gesture)
                .font(.system(size: 13, weight: .semibold))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }
}
