// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import Combine
import SwiftUI

/// Pascal receives the user's toolbar edits through this protocol.
@MainActor
@objc(CDCToolbarActions)
protocol ToolbarActions: NSObjectProtocol {
    func search(_ text: String)
    func timeStepChanged(_ value: Int)
    func timeUnitChanged(_ index: Int)
}

/// State for the SwiftUI search box, time step and time unit controls.
///
/// The Pascal controls stay the source of truth for search history, the time step and
/// the selected unit. Pascal pushes their values here, and user edits go back through
/// `ToolbarActions` to the same handlers the Pascal controls use.
@MainActor
@objc(CDCToolbarModel)
final class ToolbarModel: NSObject, ObservableObject {
    static let stepLimit = 999

    @Published var searchText = ""
    @Published private(set) var history: [String] = []
    @Published private(set) var step = 1
    @Published private(set) var units: [String] = []
    @Published private(set) var unitIndex = 0

    let searchPrompt: String
    let searchHelp: String
    let stepHelp: String
    let unitHelp: String
    private let actions: ToolbarActions

    @objc private(set) var searchView = NSView()
    @objc private(set) var timeStepView = NSView()
    @objc private(set) var timeUnitView = NSView()

    init(
        actions: ToolbarActions, searchPrompt: String, searchHelp: String, stepHelp: String,
        unitHelp: String
    ) {
        self.actions = actions
        self.searchPrompt = searchPrompt
        self.searchHelp = searchHelp
        self.stepHelp = stepHelp
        self.unitHelp = unitHelp
        super.init()
        searchView = Self.host(SearchBox(model: self))
        timeStepView = Self.host(TimeStepField(model: self))
        timeUnitView = Self.host(TimeUnitPicker(model: self))
    }

    @objc static func make(
        actions: ToolbarActions, searchPrompt: String, searchHelp: String, stepHelp: String,
        unitHelp: String
    ) -> ToolbarModel {
        ToolbarModel(
            actions: actions, searchPrompt: searchPrompt, searchHelp: searchHelp,
            stepHelp: stepHelp, unitHelp: unitHelp)
    }

    /// Views of the same controls for a window's native toolbar. Each window needs
    /// its own views; they all show and edit this model.
    @objc func makeSearchView() -> NSView { Self.toolbarHost(SearchBox(model: self)) }

    @objc func makeTimeStepView() -> NSView {
        let view = Self.toolbarHost(TimeStepField(model: self))
        stepViews.add(view)
        return view
    }

    @objc func makeTimeUnitView() -> NSView { Self.toolbarHost(TimeUnitPicker(model: self)) }

    private let stepViews = NSHashTable<NSView>.weakObjects()

    private static func toolbarHost<Content: View>(_ content: Content) -> NSView {
        let view = NSHostingView(rootView: content)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    private static func host<Content: View>(_ content: Content) -> NSView {
        // Fill the Pascal host panel and centre the control in the toolbar row.
        let view = NSHostingView(
            rootView: content.padding(.horizontal, 2)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center))
        view.autoresizingMask = [.width, .height]
        return view
    }

    // MARK: Values pushed from Pascal

    @objc func setHistory(_ items: [String]) {
        if history != items { history = items }
    }

    @objc func setTimeStep(_ value: Int) {
        let clamped = Self.valid(value)
        if step != clamped { step = clamped }
    }

    @objc func setUnits(_ items: [String], selected: Int) {
        if units != items { units = items }
        let index = items.indices.contains(selected) ? selected : 0
        if unitIndex != index { unitIndex = index }
    }

    /// End typing in the time step field, as clicking the chart does for Pascal controls.
    /// The search box keeps focus, so typing a search is never interrupted.
    @objc func endStepEditing() {
        for view in [timeStepView] + stepViews.allObjects {
            guard let window = view.window,
                let responder = window.firstResponder as? NSView,
                responder.isDescendant(of: view)
            else { continue }
            window.makeFirstResponder(nil)
        }
    }

    // MARK: User edits

    @objc func submit(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        searchText = trimmed
        if !trimmed.isEmpty { actions.search(trimmed) }
    }

    @objc func enterStep(_ value: Int) {
        let clamped = Self.valid(value)
        if step != clamped {
            step = clamped
            actions.timeStepChanged(clamped)
        } else {
            // Redraw the field so rejected text shows the kept value again.
            objectWillChange.send()
        }
    }

    /// Step up or down, skipping zero as the Pascal up-down control does.
    @objc func stepBy(_ delta: Int) {
        let next = step + delta
        enterStep(next == 0 ? delta.signum() : next)
    }

    @objc func selectUnit(_ index: Int) {
        guard units.indices.contains(index), index != unitIndex else { return }
        unitIndex = index
        actions.timeUnitChanged(index)
    }

    /// Whether `event` is the Return or Enter key that submits a search.
    @objc static func isReturnKey(_ event: NSEvent?) -> Bool {
        guard let event = event, event.type == .keyDown else { return false }
        return event.keyCode == 36 || event.keyCode == 76
    }

    private static func valid(_ value: Int) -> Int {
        // The Pascal handler treats zero as one.
        value == 0 ? 1 : min(max(value, -stepLimit), stepLimit)
    }
}

private struct SearchBox: View {
    @ObservedObject var model: ToolbarModel

    var body: some View {
        HStack(spacing: 4) {
            TextField(model.searchPrompt, text: $model.searchText) {
                // onCommit also runs when the field stops editing, for example
                // when the toolbar moves to another chart tab; only Return
                // searches, or that tab's chart would jump to the last search.
                if ToolbarModel.isReturnKey(NSApp.currentEvent) {
                    model.submit(model.searchText)
                }
            }
            .textFieldStyle(RoundedBorderTextFieldStyle())
            Menu {
                ForEach(model.history, id: \.self) { item in
                    Button(item) { model.submit(item) }
                }
            } label: {
                Image(systemName: "clock.arrow.circlepath")
            }
            .menuStyle(BorderlessButtonMenuStyle())
            .fixedSize()
            .disabled(model.history.isEmpty)
        }
        .help(model.searchHelp)
    }
}

private struct TimeStepField: View {
    @ObservedObject var model: ToolbarModel
    private let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .none
        formatter.minimum = NSNumber(value: -ToolbarModel.stepLimit)
        formatter.maximum = NSNumber(value: ToolbarModel.stepLimit)
        formatter.allowsFloats = false
        return formatter
    }()

    var body: some View {
        HStack(spacing: 2) {
            TextField(
                "",
                value: Binding(get: { model.step }, set: { model.enterStep($0) }),
                formatter: formatter
            )
            .textFieldStyle(RoundedBorderTextFieldStyle())
            .multilineTextAlignment(.trailing)
            Stepper(
                "", onIncrement: { model.stepBy(1) }, onDecrement: { model.stepBy(-1) }
            )
        }
        .labelsHidden()
        .help(model.stepHelp)
    }
}

private struct TimeUnitPicker: View {
    @ObservedObject var model: ToolbarModel

    var body: some View {
        Picker(
            "",
            selection: Binding(get: { model.unitIndex }, set: { model.selectUnit($0) })
        ) {
            ForEach(model.units.indices, id: \.self) { index in
                Text(model.units[index]).tag(index)
            }
        }
        .labelsHidden()
        .pickerStyle(MenuPickerStyle())
        .help(model.unitHelp)
    }
}
