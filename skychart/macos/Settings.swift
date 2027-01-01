// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import Combine
import SwiftUI

@MainActor
@objc(CDCSettingsActions)
protocol SettingsActions: NSObjectProtocol {
    var appearanceSelection: Int { get set }
    var updatesAvailable: Bool { get }
    var automaticChecksEnabled: Bool { get set }
    var automaticDownloadsEnabled: Bool { get set }
    var promptsToSaveOnExit: Bool { get set }
    var promptsToSaveOnChartClose: Bool { get set }
    /// Whether the active chart's telescope has connected, so it may
    /// connect at startup.
    var telescopeAutoconnectAvailable: Bool { get }
    var telescopeAutoconnect: Bool { get set }
    var nativeKeyboardShortcuts: Bool { get set }
    func checkForUpdates()
    var databaseFile: String { get }
    /// Returns an empty string, or why the file was refused.
    func useDatabaseFile(_ path: String) -> String
    func checkDatabase() -> String
    var personalDataFolder: String { get }
    /// Saves the folder and restarts Celeste; returns why it was refused otherwise.
    func usePersonalDataFolder(_ path: String) -> String
    /// Changing it saves the configuration and restarts Celeste.
    var screenScaling: Bool { get set }
    /// The language choices, one per line; the system default comes first.
    var languageNames: String { get }
    var languageSelection: Int { get set }
    /// The Simbad and Vizier mirrors, one per line.
    var mirrorNames: String { get }
    var mirrorSelection: Int { get set }
    var serverEnabled: Bool { get set }
    var serverAddress: String { get }
    /// Returns an empty string, or why the address was refused.
    func useServerAddress(_ value: String) -> String
    var serverPort: String { get }
    /// Returns an empty string, or why the port was refused.
    func useServerPort(_ value: String) -> String
    /// 0 forces J2000; 1 uses the chart's coordinate system.
    var serverCoordinates: Int { get set }
    /// A SAMP choice by key, such as "autoconnect" or "confirmImage".
    @objc(sampFlag:) func sampFlag(_ key: String) -> Bool
    /// Whether a SAMP choice applies: asking first and keeping apply only
    /// to what is received.
    @objc(sampFlagAvailable:) func sampFlagAvailable(_ key: String) -> Bool
    @objc(setSampFlag:key:) func setSampFlag(_ value: Bool, key: String)
    /// Opens Data > Data Status.
    func showDataStatus()
    /// One of Appearance's chart switches by key, such as "chartInfo".
    @objc(settingFlag:) func settingFlag(_ key: String) -> Bool
    @objc(setSettingFlag:key:) func setSettingFlag(_ value: Bool, key: String)
    /// A chart choice's names, one per line: "theme" or "nightColor".
    @objc(settingChoices:) func settingChoices(_ key: String) -> String
    @objc(settingChoice:) func settingChoice(_ key: String) -> Int
    @objc(setSettingChoice:key:) func setSettingChoice(_ value: Int, key: String)
    /// A text setting by key, such as "animFolder" or "archiveFolder".
    @objc(settingText:) func settingText(_ key: String) -> String
    /// Returns an empty string, or why the value was refused.
    @objc(useSettingText:key:) func useSettingText(_ value: String, key: String) -> String
}

@MainActor
@objc(CDCSettingsModel)
final class SettingsModel: NSObject, @preconcurrency ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private let actions: SettingsActions

    init(actions: SettingsActions) {
        self.actions = actions
    }

    @objc var appearanceSelection: Int {
        get { actions.appearanceSelection }
        set {
            objectWillChange.send()
            actions.appearanceSelection = newValue
        }
    }

    @objc var updatesAvailable: Bool { actions.updatesAvailable }

    @objc var automaticChecksEnabled: Bool {
        get { actions.automaticChecksEnabled }
        set {
            objectWillChange.send()
            actions.automaticChecksEnabled = newValue
        }
    }

    @objc var automaticDownloadsEnabled: Bool {
        get { actions.automaticDownloadsEnabled }
        set {
            objectWillChange.send()
            actions.automaticDownloadsEnabled = newValue
        }
    }

    @objc var promptsToSaveOnExit: Bool {
        get { actions.promptsToSaveOnExit }
        set {
            objectWillChange.send()
            actions.promptsToSaveOnExit = newValue
        }
    }

    @objc var promptsToSaveOnChartClose: Bool {
        get { actions.promptsToSaveOnChartClose }
        set {
            objectWillChange.send()
            actions.promptsToSaveOnChartClose = newValue
        }
    }

    @objc var telescopeAutoconnectAvailable: Bool { actions.telescopeAutoconnectAvailable }

    @objc var telescopeAutoconnect: Bool {
        get { actions.telescopeAutoconnect }
        set {
            objectWillChange.send()
            actions.telescopeAutoconnect = newValue
        }
    }

    @objc var nativeKeyboardShortcuts: Bool {
        get { actions.nativeKeyboardShortcuts }
        set {
            objectWillChange.send()
            actions.nativeKeyboardShortcuts = newValue
        }
    }

    @objc func checkForUpdates() {
        actions.checkForUpdates()
    }

    @objc var databaseFile: String { actions.databaseFile }

    @objc func useDatabaseFile(_ path: String) -> String {
        objectWillChange.send()
        return actions.useDatabaseFile(path)
    }

    @objc func checkDatabase() -> String {
        actions.checkDatabase()
    }

    @objc var personalDataFolder: String { actions.personalDataFolder }

    @objc func usePersonalDataFolder(_ path: String) -> String {
        objectWillChange.send()
        return actions.usePersonalDataFolder(path)
    }

    @objc var screenScaling: Bool {
        get { actions.screenScaling }
        set {
            objectWillChange.send()
            actions.screenScaling = newValue
        }
    }

    @objc var languageNames: String { actions.languageNames }

    @objc var languageSelection: Int {
        get { actions.languageSelection }
        set {
            objectWillChange.send()
            actions.languageSelection = newValue
        }
    }

    @objc var mirrorNames: String { actions.mirrorNames }

    @objc var mirrorSelection: Int {
        get { actions.mirrorSelection }
        set {
            objectWillChange.send()
            actions.mirrorSelection = newValue
        }
    }

    @objc var serverEnabled: Bool {
        get { actions.serverEnabled }
        set {
            objectWillChange.send()
            actions.serverEnabled = newValue
        }
    }

    @objc var serverAddress: String { actions.serverAddress }

    @objc func useServerAddress(_ value: String) -> String {
        objectWillChange.send()
        return actions.useServerAddress(value)
    }

    @objc var serverPort: String { actions.serverPort }

    @objc func useServerPort(_ value: String) -> String {
        objectWillChange.send()
        return actions.useServerPort(value)
    }

    @objc var serverCoordinates: Int {
        get { actions.serverCoordinates }
        set {
            objectWillChange.send()
            actions.serverCoordinates = newValue
        }
    }

    func sampFlag(_ key: String) -> Binding<Bool> {
        Binding(
            get: { self.actions.sampFlag(key) },
            set: {
                self.objectWillChange.send()
                self.actions.setSampFlag($0, key: key)
            })
    }

    func sampFlagAvailable(_ key: String) -> Bool { actions.sampFlagAvailable(key) }

    func showDataStatus() { actions.showDataStatus() }

    func settingFlag(_ key: String) -> Binding<Bool> {
        Binding(
            get: { self.actions.settingFlag(key) },
            set: {
                self.objectWillChange.send()
                self.actions.setSettingFlag($0, key: key)
            })
    }

    func settingText(_ key: String) -> String { actions.settingText(key) }

    func useSettingText(_ key: String) -> (String) -> String {
        { value in
            self.objectWillChange.send()
            return self.actions.useSettingText(value, key: key)
        }
    }

    func settingChoices(_ key: String) -> [String] {
        choices(actions.settingChoices(key))
    }

    func settingChoice(_ key: String) -> Binding<Int> {
        Binding(
            get: { self.actions.settingChoice(key) },
            set: {
                self.objectWillChange.send()
                self.actions.setSettingChoice($0, key: key)
            })
    }

    /// Settings > Data and the proxy: the Chart > Update page, which Pascal
    /// reads again from the running configuration as the window opens.
    private(set) var data: SetupModel?

    func attachData(_ controls: SetupControls?) {
        objectWillChange.send()
        guard let controls = controls else {
            data = nil
            return
        }
        if let data = data, data.controls === controls {
            data.reload()
        } else {
            data = SetupModel(controls: controls)
        }
    }

    /// Text being typed into a field and not yet handed over, by field. Kept
    /// here rather than in view state, which the build VM's toolchain cannot
    /// compile.
    private var drafts: [String: String] = [:]

    func draft(_ field: String) -> String? { drafts[field] }

    func setDraft(_ field: String, _ value: String?) {
        objectWillChange.send()
        drafts[field] = value
    }

    func refresh() {
        objectWillChange.send()
    }
}

/// Splits a list handed over from Pascal, one choice per line.
private func choices(_ lines: String) -> [String] {
    lines.isEmpty ? [] : lines.components(separatedBy: "\n")
}

/// A label and a popup menu on one line, as in Safari's General settings.
private struct MenuRow: View {
    let title: String
    let choices: [String]
    let identifier: String
    @Binding var selection: Int

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .fixedSize()
            Picker(title, selection: $selection) {
                ForEach(choices.indices, id: \.self) { index in
                    Text(choices[index]).tag(index)
                }
            }
            .labelsHidden()
            .pickerStyle(MenuPickerStyle())
            .fixedSize()
            .accessibilityLabel(Text(title))
            .accessibilityIdentifier(identifier)
            Spacer(minLength: 0)
        }
    }
}

/// One toggle with a short explanation underneath, as in the panes of
/// System Settings and Safari's Settings.
private struct DescribedToggle: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let identifier: String
    @Binding var isOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(title, isOn: $isOn)
                .accessibilityIdentifier(identifier)
            Text(detail)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 20)
        }
    }
}

private struct GeneralSettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                MenuRow(
                    title: "Language",
                    choices: choices(model.languageNames),
                    identifier: "settings.general.language",
                    selection: $model.languageSelection)
                Text("Celeste's menus, windows and charts use this language.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            DescribedToggle(
                title: "Native Keyboard Shortcuts",
                detail: """
                    Menu shortcuts use Command (⌘), like other Mac apps. \
                    Turn off to use Control (⌃) as on Linux and Windows.
                    """,
                identifier: "settings.general.nativeShortcuts",
                isOn: $model.nativeKeyboardShortcuts)
            DescribedToggle(
                title: "Prompt for save on exit",
                detail: """
                    Ask before saving the current configuration when you quit. \
                    When off, Celeste saves it and restores it at the next launch.
                    """,
                identifier: "settings.general.promptSave",
                isOn: $model.promptsToSaveOnExit)
            DescribedToggle(
                title: "Prompt for save on chart close",
                detail: """
                    Ask to save a chart before closing its tab or window. \
                    When off, closing a chart discards it.
                    """,
                identifier: "settings.general.promptSaveChart",
                isOn: $model.promptsToSaveOnChartClose)
            DescribedToggle(
                title: "Connect telescope automatically on startup",
                detail: """
                    Connect to the telescope when Celeste starts. Available once \
                    the telescope has connected from Telescope > Telescope Connection.
                    """,
                identifier: "settings.general.telescopeAutoconnect",
                isOn: $model.telescopeAutoconnect
            )
            .disabled(!model.telescopeAutoconnectAvailable)
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Sheets and alerts for the Settings window's panes.
@MainActor
private enum SettingsSheet {
    static var window: NSWindow? {
        NSApp.windows.first { $0 is SettingsWindow && $0.isVisible } ?? NSApp.keyWindow
    }

    static func open(
        folders: Bool, message: String, startingAt path: String,
        then use: @escaping (String) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !folders
        panel.canChooseDirectories = folders
        panel.canCreateDirectories = folders
        panel.allowsMultipleSelection = false
        panel.message = message
        if !path.isEmpty {
            let url = URL(fileURLWithPath: path)
            panel.directoryURL = folders ? url : url.deletingLastPathComponent()
        }
        let done: (NSApplication.ModalResponse) -> Void = { response in
            if response == .OK, let url = panel.url { use(url.path) }
        }
        if let window = window {
            panel.beginSheetModal(for: window, completionHandler: done)
        } else {
            done(panel.runModal())
        }
    }

    static func alert(
        _ message: String, detail: String, confirm: String? = nil,
        then confirmed: @escaping () -> Void = {}
    ) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = detail
        if let confirm = confirm {
            alert.addButton(withTitle: confirm)
            alert.addButton(withTitle: "Cancel")
        }
        let done: (NSApplication.ModalResponse) -> Void = { response in
            if confirm == nil || response == .alertFirstButtonReturn { confirmed() }
        }
        if let window = window {
            alert.beginSheetModal(for: window, completionHandler: done)
        } else {
            done(alert.runModal())
        }
    }
}

private struct AppearanceSettingsView: View {
    @ObservedObject var model: SettingsModel
    let appearanceLabel: String

    /// Asks before the restart that a new scaling choice needs.
    private var screenScaling: Binding<Bool> {
        Binding(
            get: { model.screenScaling },
            set: { value in
                SettingsSheet.alert(
                    "Restart Celeste to change the window size?",
                    detail: "Celeste saves its configuration and restarts now.",
                    confirm: "Restart"
                ) {
                    model.screenScaling = value
                }
            })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            appearanceRow
            ChartAppearance(model: model)
            VStack(alignment: .leading, spacing: 8) {
                Text("Screen Resolution")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                DescribedToggle(
                    title: "Adjust the window size to the screen DPI",
                    detail: "Changing this restarts Celeste.",
                    identifier: "settings.appearance.screenScaling",
                    isOn: screenScaling)
            }
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var appearanceRow: some View {
        // An explicit row keeps the label on one line and on the popup's
        // text baseline; Form squeezed the label column when the popup was
        // sized to fit, so "Appearance" wrapped onto two lines.
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(appearanceLabel)
                .fixedSize()
            Picker(appearanceLabel, selection: $model.appearanceSelection) {
                Text("Light").tag(0)
                Text("Dark").tag(1)
                Text("Auto").tag(2)
            }
            .labelsHidden()
            .pickerStyle(MenuPickerStyle())
            .fixedSize()
            .accessibilityLabel(Text(appearanceLabel))
            .accessibilityIdentifier("settings.appearance")
            Spacer(minLength: 0)
        }
    }
}

/// The app-wide choices of Chart > Display on other systems: for every
/// chart, not the one in front.
private struct ChartAppearance: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Charts")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            // No Icon Theme: macOS has one icon set, drawn with SF Symbols.
            // The "theme" choice stays in the bridge for when there are more.
            MenuRow(
                title: "Night Vision Color",
                choices: model.settingChoices("nightColor"),
                identifier: "settings.appearance.nightColor",
                selection: model.settingChoice("nightColor"))
            // The chart's details in a menu bar icon's panel, not as text in
            // the menu bar, where they crowd the menus.
            Toggle("Show menu bar icon", isOn: model.settingFlag("menuBarIcon"))
                .accessibilityIdentifier("settings.appearance.menuBarIcon")
            Toggle(
                "Show the chart's position in the title bar",
                isOn: model.settingFlag("titlePosition")
            )
            .accessibilityIdentifier("settings.appearance.titlePosition")
            Toggle("Show only text in object details", isOn: model.settingFlag("textOnlyDetail"))
                .accessibilityIdentifier("settings.appearance.textOnlyDetail")
            Text(
                """
                The menu bar icon shows the chart in front: its coordinates, \
                date and time, limiting magnitude and field of view. Night \
                vision is turned on and off in the View menu.
                """
            )
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One file or folder, shown by its full path, with the buttons that act on it.
private struct PathSection<Buttons: View>: View {
    let title: LocalizedStringKey
    let path: String
    let detail: LocalizedStringKey
    let identifier: String
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(path.isEmpty ? "—" : path)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(path)
                .accessibilityIdentifier(identifier)
            HStack(spacing: 8) { buttons() }
            Text(detail)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct AdvancedSettingsView: View {
    @ObservedObject var model: SettingsModel

    // One column, as every pane: the files, then the picture archive and the
    // movie recording.
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            files
            PictureArchive(model: model)
            MovieRecording(model: model)
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var files: some View {
        VStack(alignment: .leading, spacing: 20) {
            PathSection(
                title: "SQLite Database",
                path: model.databaseFile,
                detail: "Comet and asteroid elements, image lists and observing locations.",
                identifier: "settings.advanced.database"
            ) {
                Button("Choose…", action: chooseDatabase)
                    .accessibilityIdentifier("settings.advanced.chooseDatabase")
                Button("Check Database", action: checkDatabase)
                    .accessibilityIdentifier("settings.advanced.checkDatabase")
            }
            PathSection(
                title: "Personal Data",
                path: model.personalDataFolder,
                detail: """
                    Celeste keeps its catalogs, pictures and downloads here. \
                    Choosing another folder restarts Celeste; files are not moved.
                    """,
                identifier: "settings.advanced.personalData"
            ) {
                Button("Choose…", action: choosePersonalData)
                    .accessibilityIdentifier("settings.advanced.choosePersonalData")
            }
        }
    }

    private func chooseDatabase() {
        SettingsSheet.open(
            folders: false, message: "Choose the SQLite database Celeste uses.",
            startingAt: model.databaseFile
        ) { path in
            let problem = model.useDatabaseFile(path)
            if !problem.isEmpty {
                SettingsSheet.alert("Celeste cannot use this database.", detail: problem)
            }
        }
    }

    private func checkDatabase() {
        SettingsSheet.alert(
            "Database Check",
            detail: model.checkDatabase().trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func choosePersonalData() {
        SettingsSheet.open(
            folders: true, message: "Choose the folder for Celeste's personal data.",
            startingAt: model.personalDataFolder
        ) { path in
            SettingsSheet.alert(
                "Restart Celeste to use this folder?",
                detail: "Celeste saves its configuration and restarts now.",
                confirm: "Restart"
            ) {
                let problem = model.usePersonalDataFolder(path)
                if !problem.isEmpty {
                    SettingsSheet.alert("Celeste cannot use this folder.", detail: problem)
                }
            }
        }
    }
}

/// A folder or program kept by key, shown by its path, with Choose….
private struct ChosenPath: View {
    @ObservedObject var model: SettingsModel
    let title: String
    let key: String
    let folders: Bool
    let message: String

    private var path: String { model.settingText(key) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .fixedSize()
            Text(path.isEmpty ? "—" : path)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(path)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("settings.advanced." + key)
            Button("Choose…") {
                SettingsSheet.open(folders: folders, message: message, startingAt: path) {
                    let problem = model.useSettingText(key)($0)
                    if !problem.isEmpty {
                        SettingsSheet.alert("Celeste cannot use this.", detail: problem)
                    }
                }
            }
            .accessibilityIdentifier("settings.advanced.choose." + key)
        }
    }
}

/// Where Celeste keeps the DSS pictures it downloads: Pictures' archive
/// on other systems.
private struct PictureArchive: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DSS Picture Archive")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Toggle("Keep downloaded DSS pictures", isOn: model.settingFlag("archive"))
                .accessibilityIdentifier("settings.advanced.archive")
            ChosenPath(
                model: model, title: "Folder", key: "archiveFolder", folders: true,
                message: "Choose the folder Celeste keeps DSS pictures in.")
            Toggle("Ask before keeping each picture", isOn: model.settingFlag("archivePrompt"))
                .disabled(!model.settingFlag("archive").wrappedValue)
                .accessibilityIdentifier("settings.advanced.archivePrompt")
        }
    }
}

/// How an animation is recorded to a movie: Date, Time, & Calendar's
/// Animation tab on other systems, which keeps its speed and Record switch.
private struct MovieRecording: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Animation Recording")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ChosenPath(
                model: model, title: "Folder", key: "animFolder", folders: true,
                message: "Choose the folder Celeste records animations in.")
            field("File Name Prefix", "animPrefix")
            field("Format", "animFormat", width: 70)
            field("Frames per Second", "animFps", width: 50)
            MenuRow(
                title: "Size",
                choices: model.settingChoices("animSize"),
                identifier: "settings.advanced.animSize",
                selection: model.settingChoice("animSize"))
            if model.settingChoice("animSize").wrappedValue == 5 {
                field("Width", "animWidth", width: 70)
                field("Height", "animHeight", width: 70)
            }
            field("ffmpeg Options", "animOptions", width: 200)
            ChosenPath(
                model: model, title: "ffmpeg", key: "ffmpeg", folders: false,
                message: "Choose the ffmpeg program Celeste records with.")
            Text(
                """
                Turn on Record animation in Chart > Date, Time, & Calendar > \
                Animation to record. Empty ffmpeg Options take the default.
                """
            )
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func field(_ title: String, _ key: String, width: CGFloat = 140) -> some View {
        CommittedField(
            model: model, title: title, saved: model.settingText(key),
            identifier: "settings.advanced." + key, width: width,
            use: model.useSettingText(key))
    }
}

/// A text field that hands its value over when editing ends, and puts back
/// the saved value, with the reason, when it is refused.
private struct CommittedField: View {
    @ObservedObject var model: SettingsModel
    let title: String
    let saved: String
    let identifier: String
    var width: CGFloat = 140
    let use: (String) -> String

    private var draft: String? { model.draft(identifier) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .fixedSize()
            TextField(
                title,
                text: Binding(
                    get: { draft ?? saved }, set: { model.setDraft(identifier, $0) }),
                onEditingChanged: { editing in
                    if !editing { commit() }
                },
                onCommit: commit
            )
            .labelsHidden()
            .frame(width: width)
            .accessibilityLabel(Text(title))
            .accessibilityIdentifier(identifier)
            Spacer(minLength: 0)
        }
    }

    private func commit() {
        guard let value = draft, value != saved else {
            model.setDraft(identifier, nil)
            return
        }
        let problem = use(value)
        model.setDraft(identifier, nil)
        if !problem.isEmpty {
            SettingsSheet.alert("Celeste cannot use “\(value)”.", detail: problem)
        }
    }
}

/// How Celeste reaches the internet: the Simbad & Vizier mirror, the proxy
/// and FTP.
private struct NetworkSettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            mirror
            proxy
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var proxy: some View {
        if let data = model.data {
            ProxyControls(model: data)
        }
    }

    private var mirror: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Simbad & Vizier Mirror")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            MenuRow(
                title: "Mirror",
                choices: choices(model.mirrorNames),
                identifier: "settings.network.mirror",
                selection: $model.mirrorSelection)
            Text("Celeste looks up object names and catalog data on this server.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// How other programs reach Celeste: the TCP/IP server they control it
/// through, and SAMP, through which they exchange coordinates, images and
/// tables with it.
private struct SharingSettingsView: View {
    @ObservedObject var model: SettingsModel

    private let serverDetail: LocalizedStringKey = """
        Other programs can control Celeste through this server. \
        127.0.0.1 accepts them from this Mac only; 0.0.0.0 accepts \
        them from any computer on the network. Client Coordinates \
        sets the coordinates the server sends and applies at once; \
        the other server settings apply the next time Celeste opens.
        """

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            server
            SampSettings(model: model)
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var server: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TCP/IP Server")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Toggle("Use TCP/IP Server", isOn: $model.serverEnabled)
                .accessibilityIdentifier("settings.sharing.server")
            CommittedField(
                model: model,
                title: "Server IP Interface",
                saved: model.serverAddress,
                identifier: "settings.sharing.address",
                use: model.useServerAddress)
            CommittedField(
                model: model,
                title: "Server IP Port",
                saved: model.serverPort,
                identifier: "settings.sharing.port",
                use: model.useServerPort)
            MenuRow(
                title: "Client Coordinates",
                choices: ["Always J2000", "Same as the Chart"],
                identifier: "settings.sharing.coordinates",
                selection: $model.serverCoordinates)
            Text(serverDetail)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// What Celeste takes from other programs over SAMP, and whether it asks
/// first; the choices of Telescope Settings' SAMP page on other systems.
private struct SampSettings: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SAMP")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            flag("Connect to a SAMP hub when Celeste opens", "autoconnect")
            flag("Receive coordinates from other programs", "subscribeCoord")
            flag("Ask before going to them", "confirmCoord").padding(.leading, 20)
            flag("Receive FITS images from other programs", "subscribeImage")
            flag("Ask before loading them", "confirmImage").padding(.leading, 20)
            flag("Keep them for later use", "keepImages").padding(.leading, 20)
            flag("Receive VO tables from other programs", "subscribeTable")
            flag("Ask before loading them", "confirmTable").padding(.leading, 20)
            flag("Keep them for later use", "keepTables").padding(.leading, 20)
            Text(
                """
                SAMP lets Celeste exchange coordinates, FITS images and VO tables \
                with other astronomy programs, through a SAMP hub.
                """
            )
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func flag(_ title: LocalizedStringKey, _ key: String) -> some View {
        Toggle(title, isOn: model.sampFlag(key))
            .disabled(!model.sampFlagAvailable(key))
            .accessibilityIdentifier("settings.sharing.samp." + key)
    }
}

/// Where Celeste downloads comet, asteroid and satellite elements and DSS
/// pictures: Chart > Update on other systems.
private struct DataSettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Group {
            if let data = model.data {
                DataSettingsContent(settings: model, model: data)
            } else {
                Text("Data settings are not available.")
                    .foregroundColor(.secondary)
                    .padding(20)
                    .frame(width: SettingsPane.width, alignment: .leading)
            }
        }
    }
}

private struct DataSettingsContent: View {
    let settings: SettingsModel
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TabView(selection: model.choice("PageControl1")) {
                ElementsPage(model: model)
                    .padding(16)
                    .tabItem { Text(model.label("PageElem")) }
                    .tag(0)
                SatellitesPage(model: model)
                    .padding(16)
                    .tabItem { Text(model.label("PageArtSat")) }
                    .tag(2)
                OnlinePicturesPage(model: model)
                    .padding(16)
                    .tabItem { Text(model.label("PagePict")) }
                    .tag(1)
            }
            .frame(height: 430)
            HStack(alignment: .firstTextBaseline) {
                SetupToggle(model: model, name: "CheckBox1")
                Spacer()
                Button("Data Status…", action: settings.showDataStatus)
                    .accessibilityIdentifier("settings.data.status")
            }
            Text(
                """
                Data > Update All downloads from the first address in each list \
                that answers. Changes are saved as you make them.
                """
            )
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 680, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct UpdatesSettingsView: View {
    @ObservedObject var model: SettingsModel
    let checkForUpdatesLabel: String

    private var updateMessage: LocalizedStringKey {
        if model.updatesAvailable {
            return "Disk images are saved to Downloads."
        }
        if #available(macOS 12, *) {
            return "Automatic updates are unavailable."
        }
        return "Automatic updates require macOS 12 or later."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Software Updates")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Toggle("Automatically check for updates", isOn: $model.automaticChecksEnabled)
                .disabled(!model.updatesAvailable)
            Toggle("Automatically download updates", isOn: $model.automaticDownloadsEnabled)
                .disabled(!model.automaticChecksEnabled)
            Text(updateMessage)
                .font(.footnote)
                .foregroundColor(.secondary)
            Button(checkForUpdatesLabel, action: model.checkForUpdates)
        }
        .padding(20)
        .frame(width: SettingsPane.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The panes along the top of the Settings window, like Safari's Settings.
@MainActor
enum SettingsPane: Int, CaseIterable {
    case general, appearance, data, network, sharing, updates, advanced

    static let width: CGFloat = 460

    var title: String {
        switch self {
        case .general: return "General"
        case .appearance: return "Appearance"
        case .data: return "Data"
        case .network: return "Network"
        case .sharing: return "Sharing"
        case .updates: return "Updates"
        case .advanced: return "Advanced"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .appearance: return "paintpalette"
        case .data: return "tray.and.arrow.down"
        case .network: return "network"
        case .sharing: return "arrow.left.arrow.right.circle"
        case .updates: return "arrow.triangle.2.circlepath"
        case .advanced: return "gearshape.2"
        }
    }

    var identifier: String { "settings.pane.\(title.lowercased())" }
}

/// Resizes the window to each pane, as Settings windows do.
@MainActor
private final class SettingsTabViewController: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitWindow(animate: view.window?.isVisible ?? false)
    }

    func fitWindow(animate: Bool) {
        guard tabViewItems.indices.contains(selectedTabViewItemIndex), let window = view.window
        else { return }
        let item = tabViewItems[selectedTabViewItemIndex]
        guard let pane = item.viewController else { return }
        let size = pane.view.fittingSize
        let content = window.contentRect(forFrameRect: window.frame)
        let target = window.frameRect(
            forContentRect: NSRect(
                x: content.minX, y: content.maxY - size.height,
                width: size.width, height: size.height))
        window.setFrame(target, display: true, animate: animate)
        window.title = item.label
    }
}

@MainActor
@objc(CDCSettingsWindow)
final class SettingsWindow: NSWindow {
    @objc let settingsModel: SettingsModel

    @objc let tabViewController: NSTabViewController

    private init(actions: SettingsActions, appearanceLabel: String, checkForUpdatesLabel: String) {
        settingsModel = SettingsModel(actions: actions)
        let panes = SettingsTabViewController()
        tabViewController = panes
        super.init(
            contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        if #available(macOS 11, *) {
            toolbarStyle = .preference
        }
        tabViewController.tabStyle = .toolbar
        for pane in SettingsPane.allCases {
            let controller: NSViewController
            switch pane {
            case .general:
                controller = NSHostingController(
                    rootView: GeneralSettingsView(model: settingsModel))
            case .appearance:
                controller = NSHostingController(
                    rootView: AppearanceSettingsView(
                        model: settingsModel, appearanceLabel: appearanceLabel))
            case .data:
                controller = NSHostingController(
                    rootView: DataSettingsView(model: settingsModel))
            case .network:
                controller = NSHostingController(
                    rootView: NetworkSettingsView(model: settingsModel))
            case .sharing:
                controller = NSHostingController(
                    rootView: SharingSettingsView(model: settingsModel))
            case .updates:
                controller = NSHostingController(
                    rootView: UpdatesSettingsView(
                        model: settingsModel, checkForUpdatesLabel: checkForUpdatesLabel))
            case .advanced:
                controller = NSHostingController(
                    rootView: AdvancedSettingsView(model: settingsModel))
            }
            controller.title = pane.title
            let item = NSTabViewItem(viewController: controller)
            item.label = pane.title
            item.identifier = pane.identifier
            item.image = NSImage(
                systemSymbolName: pane.symbol, accessibilityDescription: pane.title)
            tabViewController.addTabViewItem(item)
        }
        contentViewController = tabViewController
        title = SettingsPane.general.title
        panes.fitWindow(animate: false)
        center()
    }

    @objc(makeWithActions:appearanceLabel:checkForUpdatesLabel:)
    static func make(
        actions: SettingsActions,
        appearanceLabel: String,
        checkForUpdatesLabel: String
    ) -> SettingsWindow {
        SettingsWindow(
            actions: actions,
            appearanceLabel: appearanceLabel,
            checkForUpdatesLabel: checkForUpdatesLabel
        )
    }

    @objc func showSettings() {
        settingsModel.refresh()
        (tabViewController as? SettingsTabViewController)?.fitWindow(animate: false)
        makeKeyAndOrderFront(nil)
    }

    /// Settings > Data and the proxy show the page these controls reach.
    @objc(attachDataControls:) func attachDataControls(_ controls: NSObject?) {
        settingsModel.attachData(controls as? SetupControls)
    }

    /// Selects a pane by its position in the toolbar; used by tests.
    @objc func selectPane(_ index: Int) {
        guard tabViewController.tabViewItems.indices.contains(index) else { return }
        tabViewController.selectedTabViewItemIndex = index
    }
}
