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
    let arrowOnRight: Bool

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
        .frame(width: GesturePreviewController.cardWidth,
               height: GesturePreviewController.panelHeight(for: kind))
        .frame(width: GesturePreviewController.totalWidth,
               height: GesturePreviewController.panelHeight(for: kind),
               alignment: arrowOnRight ? .leading : .trailing)
        .background {
            GesturePreviewBubbleShape(arrowOnRight: arrowOnRight)
                .fill(Color(nsColor: NSColor.windowBackgroundColor))
        }
        .overlay {
            GesturePreviewBubbleShape(arrowOnRight: arrowOnRight)
                .stroke(Color.primary.opacity(0.12), lineWidth: 0.8)
        }
    }
}

/// Rounded card plus a small triangular pointer on the side facing the row.
/// The pointer tip sits at the vertical centre so the panel can align it with
/// the hovered row's centre line.
struct GesturePreviewBubbleShape: Shape {
    let arrowOnRight: Bool

    func path(in rect: CGRect) -> Path {
        let cardWidth = rect.width - GesturePreviewController.arrowLength
        let radius = min(16, rect.height / 2)
        let halfBase = GesturePreviewController.arrowHalfBase
        let midY = rect.midY
        let maxY = rect.maxY

        var path = Path()
        path.move(to: CGPoint(x: radius, y: rect.minY))
        path.addLine(to: CGPoint(x: cardWidth - radius, y: rect.minY))
        path.addArc(center: CGPoint(x: cardWidth - radius, y: rect.minY + radius),
                    radius: radius, startAngle: .degrees(-90), endAngle: .degrees(0),
                    clockwise: false)
        path.addLine(to: CGPoint(x: cardWidth, y: midY - halfBase))
        path.addLine(to: CGPoint(x: rect.maxX, y: midY))
        path.addLine(to: CGPoint(x: cardWidth, y: midY + halfBase))
        path.addLine(to: CGPoint(x: cardWidth, y: maxY - radius))
        path.addArc(center: CGPoint(x: cardWidth - radius, y: maxY - radius),
                    radius: radius, startAngle: .degrees(0), endAngle: .degrees(90),
                    clockwise: false)
        path.addLine(to: CGPoint(x: radius, y: maxY))
        path.addArc(center: CGPoint(x: radius, y: maxY - radius),
                    radius: radius, startAngle: .degrees(90), endAngle: .degrees(180),
                    clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addArc(center: CGPoint(x: radius, y: rect.minY + radius),
                    radius: radius, startAngle: .degrees(180), endAngle: .degrees(270),
                    clockwise: false)
        path.closeSubpath()
        if arrowOnRight { return path }
        // Mirror horizontally around the rect's vertical centre line so the
        // pointer is on the left and the card sits on its right.
        let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1,
                                       tx: rect.minX + rect.maxX, ty: 0)
        return path.applying(mirror)
    }
}

/// Invisible AppKit anchor embedded behind each gesture label. It reports its
/// exact rectangle in screen coordinates, so the preview arrow can follow the
/// row rather than the pointer (which may enter near its far edge).
final class GesturePreviewAnchorView: NSView {
    var previewKey = ""
    var onFrameChange: ((String, NSRect) -> Void)?
    private var lastReported = NSRect.null

    /// Always compute from the view's current window geometry. SwiftUI can
    /// move rows during layout, scrolling or pane switches without notifying
    /// the embedded NSView, so a cached rectangle may belong to an older row
    /// position (the arrow then points one row too low).
    var currentScreenFrame: NSRect? {
        guard let window, bounds.width > 0, bounds.height > 0 else { return nil }
        let inWindow = convert(bounds, to: nil)
        return window.convertToScreen(inWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        reportFrame()
    }

    override func layout() {
        super.layout()
        reportFrame()
    }

    func reportFrame() {
        guard let onScreen = currentScreenFrame else { return }
        guard !NSEqualRects(onScreen, lastReported) else { return }
        lastReported = onScreen
        onFrameChange?(previewKey, onScreen)
    }
}

struct GesturePreviewAnchor: NSViewRepresentable {
    let key: String
    let onFrameChange: (String, NSRect) -> Void

    func makeNSView(context: Context) -> GesturePreviewAnchorView {
        let view = GesturePreviewAnchorView()
        view.previewKey = key
        view.onFrameChange = onFrameChange
        GesturePreviewController.shared.registerAnchor(view, key: key)
        return view
    }

    func updateNSView(_ view: GesturePreviewAnchorView, context: Context) {
        let previousKey = view.previewKey
        view.previewKey = key
        view.onFrameChange = onFrameChange
        if previousKey != key {
            GesturePreviewController.shared.unregisterAnchor(view, key: previousKey)
            GesturePreviewController.shared.registerAnchor(view, key: key)
        }
        view.reportFrame()
    }

    static func dismantleNSView(_ view: GesturePreviewAnchorView, coordinator: ()) {
        GesturePreviewController.shared.unregisterAnchor(view, key: view.previewKey)
    }
}

/// Borderless panel that never becomes key and never receives mouse events.
/// Unlike a SwiftUI `.popover`, this does not dismiss itself on the next click
/// and cannot swallow double-clicks aimed at the gesture row underneath.
private final class GesturePreviewPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Owns the single floating preview. The card sits beside the actual hovered
/// row with a small arrow tip pointing back at that row's centre line. Because
/// the panel ignores mouse events, clicks and double-clicks pass straight
/// through to the settings window underneath.
final class GesturePreviewController: NSObject {
    static let shared = GesturePreviewController()

    static let cardWidth: CGFloat = 220
    static let arrowLength: CGFloat = 12
    static let arrowHalfBase: CGFloat = 9
    static let totalWidth: CGFloat = cardWidth + arrowLength

    static func panelHeight(for kind: DeviceKind) -> CGFloat {
        kind == .magicMouse ? 250 : 204
    }

    private var panel: GesturePreviewPanel?
    private var currentKey: String?
    private var rowFrames: [String: NSRect] = [:]
    private struct WeakAnchor {
        weak var view: GesturePreviewAnchorView?
    }
    private var anchorViews: [String: WeakAnchor] = [:]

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

    func updateRowFrame(key: String, frame: NSRect) {
        precondition(Thread.isMainThread)
        rowFrames[key] = frame
    }

    func registerAnchor(_ view: GesturePreviewAnchorView, key: String) {
        precondition(Thread.isMainThread)
        anchorViews[key] = WeakAnchor(view: view)
        updateRowFrame(key: key, frame: view.currentScreenFrame ?? .null)
    }

    func unregisterAnchor(_ view: GesturePreviewAnchorView, key: String) {
        precondition(Thread.isMainThread)
        if anchorViews[key]?.view === view {
            anchorViews.removeValue(forKey: key)
            rowFrames.removeValue(forKey: key)
        }
    }

    func removeRowFrame(key: String) {
        precondition(Thread.isMainThread)
        rowFrames.removeValue(forKey: key)
    }

    func show(key: String, gesture: String, kind: DeviceKind, mirrored: Bool) {
        precondition(Thread.isMainThread)
        // A fresh hosting view restarts the animation for the new gesture.
        hidePreview()
        currentKey = key

        let height = Self.panelHeight(for: kind)
        let pointer = NSEvent.mouseLocation
        // Query the live NSView geometry at the moment of hover; cached frames
        // can lag behind a layout or scroll and make the arrow point at the
        // neighbouring row.
        let row = anchorViews[key]?.view?.currentScreenFrame
            ?? rowFrames[key]
            ?? NSRect(x: pointer.x, y: pointer.y, width: 1, height: 1)
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let edgePadding: CGFloat = 8
        let tipGap: CGFloat = 4
        let maxY = visible.maxY - edgePadding - height
        let originY = min(max(row.midY - height / 2, visible.minY + edgePadding), maxY)

        let leftOriginX = row.minX - tipGap - Self.totalWidth
        let arrowOnRight = leftOriginX >= visible.minX + edgePadding
        let originX = arrowOnRight ? leftOriginX : row.minX + tipGap
        let size = NSSize(width: Self.totalWidth, height: height)
        let root = GesturePreviewBubble(gesture: gesture, kind: kind, mirrored: mirrored,
                                        arrowOnRight: arrowOnRight)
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

        newPanel.setFrameOrigin(NSPoint(x: originX, y: originY))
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
