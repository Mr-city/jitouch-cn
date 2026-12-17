import AppKit
import SwiftUI

/// Hover animation for a gesture assignment.
///
/// The original preference pane drew these hints with `GesturePreviewView`
/// (retained from the official v2.82.1 tree). The modern settings window is
/// SwiftUI, so this file hosts that same hand/stroke animation inside a small
/// floating preview card instead of re-implementing every gesture path.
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
        case .trackpad: return "触控板手势动画预览"
        case .magicMouse: return "妙控鼠标手势动画预览"
        case .drawing: return "在触控板上绘制此手势"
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

            Text(L10n.gesture(gesture))
                .font(.system(size: 13, weight: .semibold))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .frame(width: GesturePreviewController.panelWidth,
               height: GesturePreviewController.panelHeight(for: kind))
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(nsColor: NSColor.windowBackgroundColor))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.8)
        }
    }
}

/// Borderless panel that never becomes key and never receives mouse events.
/// Unlike a SwiftUI `.popover`, this does not dismiss itself on the next click
/// and cannot swallow double-clicks aimed at the gesture row underneath.
private final class GesturePreviewPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Owns the single floating preview. The card follows the pointer on entry and
/// is placed to its left (or right near the screen edge), leaving the hovered
/// row uncovered while `ignoresMouseEvents` passes every click straight through
/// to the settings window.
final class GesturePreviewController: NSObject {
    static let shared = GesturePreviewController()

    static let panelWidth: CGFloat = 220

    static func panelHeight(for kind: DeviceKind) -> CGFloat {
        kind == .magicMouse ? 250 : 204
    }

    private var panel: GesturePreviewPanel?
    private var currentKey: String?

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hidePreview),
            name: NSApplication.didResignActiveNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func show(key: String, gesture: String, kind: DeviceKind, mirrored: Bool) {
        precondition(Thread.isMainThread)
        // A fresh hosting view restarts the animation for the new gesture.
        hidePreview()
        currentKey = key

        let size = NSSize(width: Self.panelWidth, height: Self.panelHeight(for: kind))
        let root = GesturePreviewBubble(gesture: gesture, kind: kind, mirrored: mirrored)
            .frame(width: size.width, height: size.height)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: size)

        let newPanel = GesturePreviewPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true
        newPanel.ignoresMouseEvents = true
        newPanel.hidesOnDeactivate = true
        newPanel.isFloatingPanel = true
        newPanel.becomesKeyOnlyIfNeeded = true
        newPanel.level = .floating
        newPanel.collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
        newPanel.isReleasedWhenClosed = false
        newPanel.animationBehavior = .none
        newPanel.contentView = hosting

        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        if let visible = screen?.visibleFrame {
            let gap: CGFloat = 28
            var x = pointer.x - size.width - gap
            if x < visible.minX + 8 {
                x = pointer.x + gap
            }
            x = min(max(x, visible.minX + 8), visible.maxX - size.width - 8)
            let y = min(max(pointer.y - size.height / 2, visible.minY + 8),
                        visible.maxY - size.height - 8)
            newPanel.setFrameOrigin(NSPoint(x: x, y: y))
        } else {
            newPanel.setFrameOrigin(NSPoint(x: pointer.x - size.width - 28,
                                            y: pointer.y - size.height / 2))
        }
        newPanel.orderFrontRegardless()
        panel = newPanel
    }

    /// Pass a row key to ignore a late exit event from a previously hovered
    /// row after the pointer has already entered its neighbour.
    func hide(matching key: String? = nil) {
        precondition(Thread.isMainThread)
        if let key, currentKey != key { return }
        currentKey = nil
        panel?.orderOut(nil)
        // Releasing the hosting view dismantles GesturePreviewView and stops
        // its animation timer.
        panel?.contentView = nil
        panel = nil
    }

    @objc func hidePreview() {
        hide(matching: nil)
    }
}
