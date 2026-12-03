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
    func checkForUpdates()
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

    @objc func checkForUpdates() {
        actions.checkForUpdates()
    }

    func refresh() {
        objectWillChange.send()
    }
}

private struct SettingsView: View {
    @ObservedObject var model: SettingsModel
    let appearanceLabel: String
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
        VStack(alignment: .leading, spacing: 20) {
            Form {
                Picker(appearanceLabel, selection: $model.appearanceSelection) {
                    Text("Light").tag(0)
                    Text("Dark").tag(1)
                    Text("Auto").tag(2)
                }
                .pickerStyle(MenuPickerStyle())
                .accessibilityLabel(Text(appearanceLabel))
                .accessibilityIdentifier("settings.appearance")
            }
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Automatically check for updates", isOn: $model.automaticChecksEnabled)
                        .disabled(!model.updatesAvailable)
                    Toggle("Automatically download updates", isOn: $model.automaticDownloadsEnabled)
                        .disabled(!model.automaticChecksEnabled)
                    Text(updateMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Button(checkForUpdatesLabel, action: model.checkForUpdates)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text("Software Updates")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .padding(20)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}

@MainActor
@objc(CDCSettingsWindow)
final class SettingsWindow: NSWindow {
    @objc let settingsModel: SettingsModel

    private init(actions: SettingsActions, appearanceLabel: String, checkForUpdatesLabel: String) {
        settingsModel = SettingsModel(actions: actions)
        super.init(
            contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        title = "Settings"
        isReleasedWhenClosed = false
        contentViewController = NSHostingController(
            rootView: SettingsView(
                model: settingsModel,
                appearanceLabel: appearanceLabel,
                checkForUpdatesLabel: checkForUpdatesLabel
            ))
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
        makeKeyAndOrderFront(nil)
    }
}
