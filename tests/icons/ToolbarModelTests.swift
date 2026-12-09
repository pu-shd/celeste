// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Native test for skychart/macos/Toolbar.swift. Build it together with Toolbar.swift;
// see scripts/about-credit.sh.
import AppKit

@MainActor
final class RecordingActions: NSObject, ToolbarActions {
    var searches: [String] = []
    var steps: [Int] = []
    var units: [Int] = []
    func search(_ text: String) { searches.append(text) }
    func timeStepChanged(_ value: Int) { steps.append(value) }
    func timeUnitChanged(_ index: Int) { units.append(index) }
}

@main
enum ToolbarModelTests {
    @MainActor static func main() {
        var failures = 0
        func check(_ condition: Bool, _ message: String) {
            if !condition {
                failures += 1
                print("FAILED: \(message)")
            }
        }
        let actions = RecordingActions()
        let model = ToolbarModel.make(
            actions: actions, searchPrompt: "Search", searchHelp: "Search help",
            stepHelp: "Step help", unitHelp: "Unit help")

        // Values pushed from Pascal never call back into Pascal.
        model.setHistory(["M31", "Vega"])
        model.setTimeStep(5)
        model.setUnits(["Hour", "Minute", "Second"], selected: 2)
        check(model.history == ["M31", "Vega"], "history is pushed")
        check(model.step == 5, "step is pushed")
        check(model.unitIndex == 2, "unit is pushed")
        model.setUnits(["Hour"], selected: 7)
        check(model.unitIndex == 0, "an out-of-range unit falls back to the first")
        model.setUnits(["Hour", "Minute", "Second"], selected: 0)
        check(actions.steps.isEmpty && actions.units.isEmpty, "pushes do not echo")

        // Search trims text and ignores blank input.
        model.submit("  M42 ")
        model.submit("   ")
        check(actions.searches == ["M42"], "search submits trimmed, non-blank text")
        check(model.searchText == "", "blank search clears the field")

        // Steps skip zero and stay within the Pascal up-down range.
        model.enterStep(1)
        model.stepBy(-1)
        check(model.step == -1, "stepping down from 1 skips 0")
        model.stepBy(1)
        check(model.step == 1, "stepping up from -1 skips 0")
        model.enterStep(0)
        check(model.step == 1, "zero becomes one")
        model.enterStep(5000)
        check(model.step == 999, "large steps clamp to 999")
        model.enterStep(-5000)
        check(model.step == -999, "small steps clamp to -999")
        check(actions.steps == [1, -1, 1, 999, -999], "each changed step reaches Pascal once")

        // Unit selection reports changes only.
        model.selectUnit(1)
        model.selectUnit(1)
        model.selectUnit(9)
        check(actions.units == [1], "only a new, valid unit reaches Pascal")

        // Each control is a hosting view that resizes with its Pascal host.
        for view in [model.searchView, model.timeStepView, model.timeUnitView] {
            check(view.autoresizingMask.contains([.width, .height]), "host view resizes")
            check(String(describing: type(of: view)).contains("NSHostingView"), "SwiftUI host")
        }
        model.endStepEditing()  // No window: must do nothing.

        print("toolbar model: failures=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
