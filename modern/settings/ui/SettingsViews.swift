import AppKit
import SwiftUI

enum SettingsPane: String, CaseIterable, Identifiable {
    case general
    case trackpad
    case magicMouse
    case drawing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "通用"
        case .trackpad: return "触控板"
        case .magicMouse: return "妙控鼠标"
        case .drawing: return "手势绘制"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .trackpad: return "rectangle.and.hand.point.up.left.fill"
        case .magicMouse: return "magicmouse.fill"
        case .drawing: return "scribble.variable"
        }
    }

    var tint: Color {
        switch self {
        case .general: return .gray
        case .trackpad: return .blue
        case .magicMouse: return .indigo
        case .drawing: return .orange
        }
    }

    var device: DeviceKind? {
        switch self {
        case .general: return nil
        case .trackpad: return .trackpad
        case .magicMouse: return .magicMouse
        case .drawing: return .drawing
        }
    }
}

/// A rounded, filled icon like the ones in System Settings' sidebar.
struct SettingsIcon: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 20

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.55, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .fill(tint.gradient)
            )
    }
}

struct SettingsRootView: View {
    @ObservedObject var model: SettingsModel
    @AppStorage("SettingsPane") private var storedPane = SettingsPane.general.rawValue

    private var selection: SettingsPane? {
        SettingsPane(rawValue: storedPane) ?? .general
    }

    private var selectionBinding: Binding<SettingsPane?> {
        Binding(get: { selection }, set: { if let pane = $0 { storedPane = pane.rawValue } })
    }

    var body: some View {
        NavigationSplitView {
            List(SettingsPane.allCases, selection: selectionBinding) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    SettingsIcon(symbol: pane.symbol, tint: pane.tint)
                }
                .tag(pane)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            Group {
                switch selection ?? .general {
                case .general:
                    GeneralPane(model: model)
                case .trackpad:
                    DevicePane(model: model, kind: .trackpad)
                case .magicMouse:
                    DevicePane(model: model, kind: .magicMouse)
                case .drawing:
                    DevicePane(model: model, kind: .drawing)
                }
            }
        }
        .background(WindowTitle(title: (selection ?? .general).title))
        .frame(minWidth: 720, minHeight: 520)
        .alert("Jitouch", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

// MARK: - General

struct GeneralPane: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image(nsImage: Bundle.main.image(forResource: "jitouchicon") ?? NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Jitouch")
                            .font(.title2.weight(.semibold))
                        HStack(spacing: 6) {
                            Circle()
                                .fill(model.status.color)
                                .frame(width: 8, height: 8)
                            Text(model.status.title)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Toggle("启用手势", isOn: model.enabledBinding)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.large)
                }
                .padding(.vertical, 6)
            }

            if model.status.needsAttention {
                Section {
                    Label {
                        Text(model.status.detail ?? "")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                    HStack {
                        Button("打开“隐私与安全性”…") { model.openPrivacySettings() }
                        Button("重试") { model.retryEngine() }
                    }
                }
            }

            Section("手势") {
                CommittingSlider(
                    title: "轻点速度",
                    value: 0.5 - model.double("ClickSpeed", default: 0.25),
                    range: 0.1...0.4, step: 0.03,
                    minimumLabel: "慢", maximumLabel: "快"
                ) { model.store.setDouble(0.5 - $0, forKey: "ClickSpeed") }
                CommittingSlider(
                    title: "灵敏度",
                    value: model.double("Sensitivity", default: 4.6666),
                    range: 4.0...10.0, step: 6.0 / 9.0,
                    minimumLabel: "轻", maximumLabel: "重"
                ) { model.store.setDouble($0, forKey: "Sensitivity") }
            }
            .disabled(!model.isEnabled)

            Section {
                if model.installerLaunchAgentPresent {
                    LabeledContent("登录时自动启动") {
                        Text("已开启（由 make install 配置）")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Toggle(isOn: model.launchAtLoginBinding) {
                        Text("登录时自动启动")
                        if model.launchAtLoginStatus == .requiresApproval {
                            Text("请在系统设置 › 通用 › 登录项中允许 Jitouch Modern。")
                        }
                    }
                }
                Toggle("在菜单栏中显示图标", isOn: model.boolBinding("ShowIcon", default: true))
                Picker("日志级别", selection: model.integerBinding("LogLevel", default: 0)) {
                    Text("静默").tag(-1)
                    Text("默认").tag(0)
                    Text("信息").tag(1)
                    Text("调试").tag(2)
                }
            } footer: {
                Text("随时按 ⌃⌥⌘⎋ 可紧急暂停所有手势。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .toolbar { ToolbarPlaceholder() }
    }
}

/// An invisible toolbar item. Without any item, macOS drops the toolbar and
/// this page gets a thin title bar while the other pages keep a full toolbar.
struct ToolbarPlaceholder: ToolbarContent {
    var body: some ToolbarContent {
        if #available(macOS 26.0, *) {
            item.sharedBackgroundVisibility(.hidden)
        } else {
            item
        }
    }

    private var item: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Color.clear
                .frame(width: 1, height: 1)
                .accessibilityHidden(true)
        }
    }
}

/// Writes only when the drag ends, so the engine reloads once per change.
struct CommittingSlider: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let minimumLabel: String
    let maximumLabel: String
    let commit: (Double) -> Void
    @State private var draft: Double?

    var body: some View {
        Slider(
            value: Binding(get: { draft ?? value }, set: { draft = $0 }),
            in: range, step: step
        ) {
            Text(title)
        } minimumValueLabel: {
            Text(minimumLabel).font(.caption).foregroundStyle(.secondary)
        } maximumValueLabel: {
            Text(maximumLabel).font(.caption).foregroundStyle(.secondary)
        } onEditingChanged: { editing in
            if !editing, let final = draft {
                commit(final)
                draft = nil
            }
        }
    }
}

// MARK: - Devices

struct DevicePane: View {
    @ObservedObject var model: SettingsModel
    let kind: DeviceKind
    @State private var search = ""
    @State private var editing: EditorRequest?
    @State private var confirmingProtectionOff = false

    var body: some View {
        Form {
            deviceSection
            AssignmentSections(model: model, kind: kind, search: search) { assignment in
                editing = EditorRequest(assignment: assignment)
            }
        }
        .formStyle(.grouped)
        .searchable(text: $search, placement: .toolbar, prompt: "搜索手势")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editing = EditorRequest(assignment: nil)
                } label: {
                    Label("添加手势", systemImage: "plus")
                }
                .help("添加一个手势分配")
            }
        }
        .sheet(item: $editing) { request in
            AssignmentEditor(model: model, kind: kind, original: request.assignment)
        }
        .confirmationDialog("关闭三指拖移保护？",
                            isPresented: $confirmingProtectionOff) {
            Button("关闭保护", role: .destructive) {
                model.store.setBool(false, forKey: JTNativeThreeFingerDragProtectionKey)
            }
            Button("保留保护", role: .cancel) {}
        } message: {
            Text("请先关闭 macOS 自带的三指拖移功能。两者同时运行可能导致拖移和点击异常。")
        }
    }

    @ViewBuilder
    private var deviceSection: some View {
        switch kind {
        case .trackpad:
            Section {
                Toggle("启用触控板手势", isOn: model.boolBinding("enTPAll", default: true))
                Group {
                    Picker("惯用手", selection: model.integerBinding("Handed", default: 0)) {
                        Text("右手").tag(0)
                        Text("左手").tag(1)
                    }
                    .pickerStyle(.segmented)
                    Toggle(isOn: Binding(
                        get: { model.dragProtectionOn },
                        set: { on in
                            if on {
                                model.store.setBool(true, forKey: JTNativeThreeFingerDragProtectionKey)
                            } else {
                                confirmingProtectionOff = true
                            }
                        }
                    )) {
                        Text("三指拖移保护")
                        Text("保持 macOS 三指拖移正常可用，三指轻点仍可使用。")
                    }
                }
                .disabled(!model.bool("enTPAll", default: true))
            }
            .disabled(!model.isEnabled)
        case .magicMouse:
            Section {
                Toggle("启用妙控鼠标手势", isOn: model.boolBinding("enMMAll", default: true))
                Picker("惯用手", selection: model.integerBinding("MMHanded", default: 0)) {
                    Text("右手").tag(0)
                    Text("左手").tag(1)
                }
                .pickerStyle(.segmented)
                .disabled(!model.bool("enMMAll", default: true))
            }
            .disabled(!model.isEnabled)
        case .drawing:
            Section {
                Toggle("在触控板上绘制手势", isOn: model.boolBinding("enCharRegTP", default: false))
                Toggle("在妙控鼠标上绘制手势", isOn: model.boolBinding("enCharRegMM", default: false))
            } footer: {
                Text("画出字母或笔画，即可执行对应动作。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .disabled(!model.isEnabled)
            if model.bool("enCharRegTP", default: false) {
                Section {
                    Picker("触控板书写方式", selection: model.drawingModeBinding) {
                        Text("单指书写（推荐）").tag(0)
                        Text("双指书写").tag(1)
                    }
                    .pickerStyle(.segmented)
                    CommittingSlider(
                        title: "两指触发间距",
                        value: model.double(model.drawingDistanceKey, default: model.drawingDistanceDefault),
                        range: 0.04...0.34, step: 0.005,
                        minimumLabel: "更近", maximumLabel: "更远"
                    ) { model.store.setDouble($0, forKey: model.drawingDistanceKey) }
                    Text(model.drawingMode == 0
                         ? "两指轻触触控板，抬起其中一指后，用剩下的一指书写。两指稍微分开即可触发，不再需要张得很开。"
                         : "两指一起按住并移动书写。双指书写仍需要比普通滚动更明显的指距，否则容易与双指滚动同时触发；建议优先使用单指书写。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("手绘手感")
                }
                .disabled(!model.isEnabled)
            }
        }
    }
}

struct EditorRequest: Identifiable {
    let id = UUID()
    let assignment: Assignment?
}

struct AssignmentSections: View {
    @ObservedObject var model: SettingsModel
    let kind: DeviceKind
    let search: String
    let edit: (Assignment) -> Void
    @State private var pendingDelete: Assignment?

    private var filteredGroups: [AssignmentGroup] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return model.groups(for: kind) }
        return model.groups(for: kind).compactMap { group in
            var filtered = group
            filtered.assignments = group.assignments.filter {
                L10n.gesture($0.gesture).localizedCaseInsensitiveContains(query) ||
                    $0.gesture.localizedCaseInsensitiveContains(query) ||
                    AssignmentRules.describe(command: $0.command).localizedCaseInsensitiveContains(query) ||
                    group.application.localizedCaseInsensitiveContains(query) ||
                    L10n.application(group.application).localizedCaseInsensitiveContains(query)
            }
            return filtered.assignments.isEmpty ? nil : filtered
        }
    }

    var body: some View {
        let groups = filteredGroups
        if groups.isEmpty {
            Section {
                Text(search.isEmpty ? "还没有分配手势，点击 + 添加一个。" : "没有匹配的手势。")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            }
        }
        ForEach(groups) { group in
            Section {
                ForEach(group.assignments) { assignment in
                    AssignmentRow(model: model, kind: kind, assignment: assignment, edit: edit) {
                        pendingDelete = assignment
                    }
                }
            } header: {
                ApplicationHeader(name: group.application, path: group.path)
            }
        }
        .confirmationDialog(
            "删除这个手势分配？",
            isPresented: Binding(get: { pendingDelete != nil },
                                 set: { if !$0 { pendingDelete = nil } }),
            presenting: pendingDelete
        ) { assignment in
            Button("删除", role: .destructive) { model.delete(assignment, kind: kind) }
        } message: { assignment in
            Text("\(L10n.application(assignment.application)) — \(L10n.gesture(assignment.gesture))")
        }
    }
}

struct ApplicationHeader: View {
    let name: String
    let path: String

    var body: some View {
        HStack(spacing: 6) {
            if name == allApplicationsName || path.isEmpty {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundStyle(.secondary)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                    .resizable()
                    .frame(width: 16, height: 16)
            }
            Text(L10n.application(name))
        }
    }
}

struct AssignmentRow: View {
    @ObservedObject var model: SettingsModel
    let kind: DeviceKind
    let assignment: Assignment
    let edit: (Assignment) -> Void
    let delete: () -> Void

    private var previewMirrored: Bool {
        model.integer(kind == .magicMouse ? "MMHanded" : "Handed", default: 0) != 0
    }

    private var previewKey: String {
        "\(kind.rawValue)|\(assignment.id)|\(assignment.gesture)|\(previewMirrored)"
    }

    private func requestEdit() {
        // Never leave a floating hint above the sheet that is about to open.
        GesturePreviewController.shared.hidePreview()
        edit(assignment)
    }

    private var warning: String? {
        if AssignmentRules.isBlockedByDragProtection(assignment.gesture, kind: kind,
                                                     protectionOn: model.dragProtectionOn) {
            return "已被三指拖移保护暂停"
        }
        if AssignmentRules.requiresAllApplications(assignment.gesture, kind: kind) &&
            assignment.application != allApplicationsName {
            return "仅在“所有应用程序”下生效"
        }
        return nil
    }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                GestureGlyph(gesture: assignment.gesture, kind: kind)
                    .foregroundStyle(assignment.isEnabled ? Color.accentColor : Color.secondary)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.gesture(assignment.gesture))
                    if let warning {
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                Spacer(minLength: 0)
            }
            .background(
                GesturePreviewAnchor(key: previewKey) { key, frame in
                    GesturePreviewController.shared.updateRowFrame(key: key, frame: frame)
                }
            )
            .contentShape(Rectangle())
            // Keep double-click reliable on the gesture name/icon itself:
            // this area also owns the hover-preview gesture, while the outer
            // row also contains switches and buttons.
            .onTapGesture(count: 2) { requestEdit() }
            .onHover { hovering in
                if hovering, GesturePreviewSupport.supports(assignment.gesture, kind: kind) {
                    GesturePreviewController.shared.show(
                        key: previewKey,
                        gesture: assignment.gesture,
                        kind: kind,
                        mirrored: previewMirrored
                    )
                } else {
                    GesturePreviewController.shared.hide(matching: previewKey)
                }
            }
            .onDisappear {
                GesturePreviewController.shared.hide(matching: previewKey)
                GesturePreviewController.shared.removeRowFrame(key: previewKey)
            }
            Spacer(minLength: 12)
            Text(AssignmentRules.describe(command: assignment.command))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { requestEdit() }
            Toggle("启用", isOn: Binding(
                get: { assignment.isEnabled },
                set: { model.setEnabled($0, for: assignment, kind: kind) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.mini)
            Button {
                requestEdit()
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("编辑")
            .help("编辑这个手势分配")
        }
        .opacity(assignment.isEnabled ? 1 : 0.6)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { requestEdit() }
        .contextMenu {
            Button("编辑…") { requestEdit() }
            Divider()
            Button("删除", role: .destructive, action: delete)
        }
    }
}

/// A drawn letter shows the letter itself; everything else gets a symbol.
struct GestureGlyph: View {
    let gesture: String
    let kind: DeviceKind

    var body: some View {
        if kind == .drawing && gesture.count == 1 {
            Text(gesture)
                .font(.system(size: 14, weight: .bold, design: .rounded))
        } else {
            Image(systemName: AssignmentRules.symbol(for: gesture, kind: kind))
                .font(.system(size: 13, weight: .medium))
        }
    }
}
