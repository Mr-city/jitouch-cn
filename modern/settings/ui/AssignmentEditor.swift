import AppKit
import SwiftUI

struct AppChoice: Hashable {
    let name: String
    let path: String

    static let all = AppChoice(name: allApplicationsName, path: "")
    static let other = AppChoice(name: "\u{0}other", path: "")
}

enum ActionChoice: Hashable {
    case builtIn(String)
    case shortcut
    case file
    case url
}

/// Installed applications, scanned once per launch off the main thread.
@MainActor
final class InstalledApplications: ObservableObject {
    static let shared = InstalledApplications()
    @Published private(set) var apps: [AppChoice] = []
    private var loading = false

    func load() {
        guard apps.isEmpty, !loading else { return }
        loading = true
        Task.detached(priority: .userInitiated) {
            let found = Self.scan()
            await MainActor.run {
                self.apps = found
                self.loading = false
            }
        }
    }

    nonisolated private static func scan() -> [AppChoice] {
        let roots = ["/Applications", "/System/Applications",
                     ("~/Applications" as NSString).expandingTildeInPath]
        var seen = Set<String>()
        var result: [AppChoice] = []
        for root in roots {
            guard let enumerator = FileManager.default.enumerator(
                at: URL(fileURLWithPath: root, isDirectory: true),
                includingPropertiesForKeys: [.isApplicationKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }
            for case let url as URL in enumerator {
                guard (try? url.resourceValues(forKeys: [.isApplicationKey]))?.isApplication == true,
                      seen.insert(url.path).inserted else { continue }
                result.append(AppChoice(name: displayName(of: url), path: url.path))
            }
        }
        return result.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    nonisolated static func displayName(of url: URL) -> String {
        let bundle = Bundle(url: url)
        return bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ??
            bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String ??
            url.deletingPathExtension().lastPathComponent
    }
}

/// Holds the AppKit shortcut recorder so its recorded value survives re-renders.
final class ShortcutRecorderBox: ObservableObject {
    let field: JTShortcutRecorderField = {
        let field = JTShortcutRecorderField(frame: .zero)
        field.isBezeled = true
        field.bezelStyle = .roundedBezel
        return field
    }()
}

struct ShortcutRecorderView: NSViewRepresentable {
    let field: JTShortcutRecorderField

    func makeNSView(context: Context) -> JTShortcutRecorderField { field }
    func updateNSView(_ nsView: JTShortcutRecorderField, context: Context) {}
}

struct AssignmentEditor: View {
    @ObservedObject var model: SettingsModel
    let kind: DeviceKind
    let original: Assignment?

    @Environment(\.dismiss) private var dismiss
    @StateObject private var installed = InstalledApplications.shared
    @StateObject private var recorder = ShortcutRecorderBox()

    @State private var application: AppChoice = .all
    @State private var extraApps: [AppChoice] = []
    @State private var gesture = ""
    // Most people open this sheet to bind a gesture to their own shortcut.
    // Start there so the recorder is immediately visible instead of hiding it
    // at the bottom of the built-in action list.
    @State private var action: ActionChoice = .shortcut
    @State private var filePath = ""
    @State private var urlText = ""
    @State private var enabled = true
    @State private var validationMessage: String?
    @State private var confirmingReplace = false
    @State private var confirmingDelete = false
    @State private var loaded = false

    private var isNew: Bool { original == nil }
    private var requiredAction: String? { AssignmentRules.requiredAction(for: gesture, kind: kind) }
    private var applicationTitle: String {
        application == .other ? L10n.otherApplication : L10n.application(application.name)
    }

    private var applicationOptions: [AppChoice] {
        var options: [AppChoice] = []
        var names = Set<String>()
        for choice in extraApps + model.groups(for: kind).map({ AppChoice(name: $0.application, path: $0.path) })
            + installed.apps where names.insert(choice.name).inserted && choice.name != allApplicationsName {
            options.append(choice)
        }
        return options.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var gestureOptions: [String] {
        var options = kind.gestureCatalog
        if let old = original?.gesture, !old.isEmpty, !options.contains(old) { options.append(old) }
        return options
    }

    private var actionOptions: [String] {
        var options = kind.builtInActions
        if case .builtIn(let name) = action, !options.contains(name) { options.insert(name, at: 0) }
        if let required = requiredAction, !options.contains(required) { options.insert(required, at: 0) }
        return options
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                GestureGlyph(gesture: gesture, kind: kind)
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.accentColor.gradient))
                VStack(alignment: .leading, spacing: 2) {
                    Text(isNew ? "新建手势分配" : "编辑手势分配")
                        .font(.headline)
                    Text("\(kind.title) · \(applicationTitle)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding([.horizontal, .top], 20)
            .padding(.bottom, 4)

            Form {
                Section {
                    Picker("应用程序", selection: $application) {
                        Label(L10n.allApplications, systemImage: "square.grid.2x2").tag(AppChoice.all)
                        Divider()
                        ForEach(applicationOptions, id: \.self) { choice in
                            Text(choice.name).tag(choice)
                        }
                        Divider()
                        Text("其他应用…").tag(AppChoice.other)
                    }
                    .disabled(!isNew)
                    Picker("手势", selection: $gesture) {
                        ForEach(gestureOptions, id: \.self) { name in
                            Label(L10n.gesture(name), systemImage: AssignmentRules.symbol(for: name, kind: kind)).tag(name)
                        }
                    }
                    .disabled(requiredAction != nil && !isNew)
                }

                Section {
                    Picker("执行动作", selection: $action) {
                        Text("键盘快捷键（自定义）").tag(ActionChoice.shortcut)
                        Text("打开文件").tag(ActionChoice.file)
                        Text("打开网页").tag(ActionChoice.url)
                        Divider()
                        ForEach(actionOptions, id: \.self) { name in
                            Text(AssignmentRules.actionTitle(name)).tag(ActionChoice.builtIn(name))
                        }
                    }
                    .disabled(requiredAction != nil)

                    if requiredAction == nil {
                        LabeledContent("自定义快捷键") {
                            ShortcutRecorderView(field: recorder.field)
                                .frame(width: 180, height: 22)
                        }
                        Text(action == .shortcut
                             ? "点击输入框后直接按下你的组合键，Jitouch 会原样发送这个快捷键，不套用内置动作逻辑。"
                             : "想按自己的快捷键？直接点击上面的输入框并按下组合键，执行动作会自动切换为自定义快捷键。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    switch action {
                    case .shortcut:
                        EmptyView()
                    case .file:
                        LabeledContent("文件") {
                            HStack {
                                Text(filePath.isEmpty ? "未选择" : (filePath as NSString).lastPathComponent)
                                    .foregroundStyle(filePath.isEmpty ? .secondary : .primary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Button("选择…", action: chooseFile)
                            }
                        }
                    case .url:
                        TextField("网址", text: $urlText, prompt: Text("https://example.com"))
                    case .builtIn:
                        EmptyView()
                    }

                    Toggle("启用", isOn: $enabled)
                } footer: {
                    if let validationMessage {
                        Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    } else if kind == .trackpad && model.dragProtectionOn {
                        Text("三指拖移保护已开启，涉及三指移动或点击的手势暂时不会生效。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                if let original {
                    Button("删除", role: .destructive) { confirmingDelete = true }
                        .confirmationDialog("删除这个手势分配？", isPresented: $confirmingDelete) {
                            Button("删除", role: .destructive) {
                                model.delete(original, kind: kind)
                                dismiss()
                            }
                        }
                }
                Spacer()
                Button("取消", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isNew ? "添加" : "保存", action: save)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear(perform: loadOriginal)
        .onChange(of: application) { newValue in
            if newValue == .other { chooseOtherApp() }
        }
        .onChange(of: gesture) { newValue in
            if let required = AssignmentRules.requiredAction(for: newValue, kind: kind) {
                action = .builtIn(required)
            }
        }
        .onChange(of: action) { newValue in
            // A recorded shortcut is only staged for saving in shortcut mode.
            // Leaving that mode must not make an old value look active.
            if newValue != .shortcut {
                recorder.field.clearShortcut()
            }
        }
        .alert("替换已有手势分配？", isPresented: $confirmingReplace) {
            Button("替换", role: .destructive) { commit(replacingDuplicate: true) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("“\(applicationTitle)”已经为“\(L10n.gesture(gesture))”分配了动作。")
        }
    }

    // MARK: Loading

    private func loadOriginal() {
        guard !loaded else { return }
        loaded = true
        installed.load()
        recorder.field.recordingHandler = { _ in
            if requiredAction == nil { action = .shortcut }
        }
        guard let original else {
            gesture = kind.gestureCatalog.first ?? ""
            recorder.field.clearShortcut()
            return
        }
        let command = original.command
        application = AppChoice(name: original.application, path: original.path)
        extraApps = [application]
        gesture = original.gesture
        enabled = original.isEnabled
        let isAction = (command["IsAction"] as? NSNumber)?.boolValue ?? false
        if !isAction {
            action = .shortcut
            recorder.field.setModifierFlags(
                (command["ModifierFlags"] as? NSNumber)?.uintValue ?? 0,
                keyCode: CGKeyCode((command["KeyCode"] as? NSNumber)?.uint16Value ?? 0))
        } else if let path = command["OpenFilePath"] as? String {
            action = .file
            filePath = path
        } else if let url = command["OpenURL"] as? String {
            action = .url
            urlText = url
        } else {
            action = .builtIn(command["Command"] as? String ?? "-")
        }
        if isAction { recorder.field.clearShortcut() }
    }

    private func chooseOtherApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择应用"
        guard panel.runModal() == .OK, let url = panel.url,
              Bundle(url: url)?.bundleIdentifier?.isEmpty == false else {
            application = .all
            return
        }
        let choice = AppChoice(name: InstalledApplications.displayName(of: url), path: url.path)
        if !extraApps.contains(choice) { extraApps.append(choice) }
        application = choice
    }

    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        if panel.runModal() == .OK, let url = panel.url { filePath = url.path }
    }

    // MARK: Saving

    private func save() {
        validationMessage = nil
        if gesture.isEmpty { return fail("请选择一个手势。") }
        if AssignmentRules.requiresAllApplications(gesture, kind: kind) && application != .all {
            return fail(AssignmentRules.allApplicationsMessage(for: gesture))
        }
        if enabled && AssignmentRules.isBlockedByDragProtection(gesture, kind: kind,
                                                                protectionOn: model.dragProtectionOn) {
            return fail(AssignmentRules.dragConflictMessage(for: gesture))
        }
        if duplicate() != nil {
            confirmingReplace = true
            return
        }
        commit(replacingDuplicate: false)
    }

    private func fail(_ message: String) {
        validationMessage = message
    }

    private func duplicate() -> Assignment? {
        model.groups(for: kind)
            .flatMap(\.assignments)
            .first { $0.application == application.name && $0.gesture == gesture && $0.id != original?.id }
    }

    private func buildCommand() -> [String: Any]? {
        var command = original?.command ?? [:]
        command["Gesture"] = gesture
        command["Enable"] = NSNumber(value: enabled)
        command.removeValue(forKey: "OpenFilePath")
        command.removeValue(forKey: "OpenURL")
        let chosen = requiredAction.map(ActionChoice.builtIn) ?? action
        switch chosen {
        case .shortcut:
            let field = recorder.field
            let hadShortcut = original.map { !(($0.command["IsAction"] as? NSNumber)?.boolValue ?? false) } ?? false
            if !field.hasRecordedShortcut && !hadShortcut {
                fail("请点击快捷键输入框，然后按下要使用的组合键。")
                return nil
            }
            if field.hasRecordedShortcut {
                if field.keyCode >= 128 {
                    fail("这个按键无法用 Jitouch 的快捷键格式保存。")
                    return nil
                }
                command["Command"] = field.stringValue
                command["ModifierFlags"] = NSNumber(value: field.modifierFlags)
                command["KeyCode"] = NSNumber(value: field.keyCode)
            }
            command["IsAction"] = NSNumber(value: false)
        case .file:
            if filePath.isEmpty {
                fail("请选择要打开的文件。")
                return nil
            }
            command["Command"] = "Open File"
            command["IsAction"] = NSNumber(value: true)
            command["ModifierFlags"] = NSNumber(value: 0)
            command["KeyCode"] = NSNumber(value: 0)
            command["OpenFilePath"] = filePath
        case .url:
            guard let url = URL(string: urlText.trimmingCharacters(in: .whitespaces)),
                  let scheme = url.scheme, !scheme.isEmpty else {
                fail("请输入完整的网址，包括 https://。")
                return nil
            }
            command["Command"] = "Open Website"
            command["IsAction"] = NSNumber(value: true)
            command["ModifierFlags"] = NSNumber(value: 0)
            command["KeyCode"] = NSNumber(value: 0)
            command["OpenURL"] = url.absoluteString
        case .builtIn(let name):
            command["Command"] = name
            command["IsAction"] = NSNumber(value: true)
            command["ModifierFlags"] = NSNumber(value: 0)
            command["KeyCode"] = NSNumber(value: 0)
        }
        return command
    }

    private func commit(replacingDuplicate: Bool) {
        guard let command = buildCommand() else { return }
        let key = kind.commandsKey
        let existing = replacingDuplicate ? duplicate() : nil
        // Renaming onto another row's gesture removes that row first. The store
        // has no multi-row transaction, so restore it if the upsert fails.
        let renamedOntoDuplicate = existing != nil && original != nil && original?.gesture != gesture
        if renamedOntoDuplicate, let existing,
           !model.perform({ try model.store.removeCommand(forApplication: existing.application,
                                                         gesture: existing.gesture, forKey: key) }) {
            return
        }
        let saved = model.perform {
            try model.store.upsertCommand(command, application: application.name,
                                          path: application.path,
                                          replacingGesture: original?.gesture, forKey: key)
        }
        if !saved {
            if renamedOntoDuplicate, let existing {
                try? model.store.upsertCommand(existing.command, application: existing.application,
                                               path: existing.path, replacingGesture: nil, forKey: key)
            }
            return
        }
        dismiss()
    }
}
