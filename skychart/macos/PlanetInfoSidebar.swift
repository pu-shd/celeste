// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// View > Solar System Information on macOS: a sidebar beside Celeste's own
/// picture, in place of the icon bar, the drawn time bar and the radio groups
/// (cu_planet_info_native.pas). It picks the view, plays time forward or back,
/// and sets what the picture shows. Hidden check boxes made for it say which
/// time-bar buttons are lit and which groups the view offers; it is read again
/// twice a second, as time plays.
struct PlanetInfoSidebar: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            group("View") {
                SetupPopup(model: model, name: "NativeView", maxWidth: .infinity)
            }
            group("Time") {
                timeBar
                Text(model.label("txtJDdx"))
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .accessibilityIdentifier("planetinfo.step")
            }
            if shown("LookAtShown") {
                group(model.label("rgTarget")) { radios("rgTarget") }
            }
            if shown("FromShown") {
                group(model.label("rgOrigin")) { radios("rgOrigin") }
            }
            group("Show") {
                if shown("LabelsShown") { SetupToggle(model: model, name: "cbLabels") }
                if shown("DistanceShown") { SetupToggle(model: model, name: "cbDistance") }
                if shown("RectangularShown") { SetupToggle(model: model, name: "cbRectangular") }
                SetupToggle(model: model, name: "cbChartSync")
                if shown("StartShown") {
                    let start = model.checked("CheckBox1")
                    SetupNSButton(
                        title: model.label("Label1"), identifier: "setup.CheckBox1",
                        checkbox: true, isOn: start.wrappedValue, enabled: true
                    ) { start.wrappedValue = $0 }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            if shown("FovShown") {
                Text(model.label("txtFOV"))
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .accessibilityIdentifier("planetinfo.fov")
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(width: 236, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func shown(_ name: String) -> Bool { model.checked(name).wrappedValue }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content)
        -> some View
    {
        VStack(alignment: .leading, spacing: 8) {
            Text(SetupModel.plain(title).trimmingCharacters(in: CharacterSet(charactersIn: ": ")))
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.secondary)
            content()
        }
    }

    private func radios(_ name: String) -> some View {
        let items = model.items(name)
        return Picker(model.label(name), selection: model.choice(name)) {
            ForEach(items.indices, id: \.self) { index in
                Text(items[index]).tag(index)
            }
        }
        .labelsHidden()
        .pickerStyle(RadioGroupPickerStyle())
        .accessibilityIdentifier("setup." + name)
    }

    /// The time bar's buttons; play becomes pause while time plays that way.
    /// While the view follows the chart's time they are unavailable.
    private var timeBar: some View {
        let following = shown("NavSyncLit")
        return HStack(spacing: 2) {
            nav("NavReset", "arrow.counterclockwise", "Back to the chart's time")
            nav("NavBack", "backward.frame.fill", "One step back")
            nav(
                "NavPlayBack", shown("NavPlayBackLit") ? "pause.fill" : "play.fill",
                shown("NavPlayBackLit") ? "Pause" : "Play backward",
                mirrored: !shown("NavPlayBackLit"))
            nav(
                "NavPlay", shown("NavPlayLit") ? "pause.fill" : "play.fill",
                shown("NavPlayLit") ? "Pause" : "Play")
            nav("NavForward", "forward.frame.fill", "One step forward")
            Spacer().frame(width: 6)
            nav("NavSlower", "tortoise.fill", "Slower")
            nav("NavFaster", "hare.fill", "Faster")
        }
        .disabled(following)
    }

    private func nav(_ name: String, _ symbol: String, _ help: String, mirrored: Bool = false)
        -> some View
    {
        PlanetNavButton(
            symbol: symbol, help: help, identifier: "planetinfo." + name, mirrored: mirrored
        ) { model.press(name) }
        .frame(width: 24, height: 22)
    }
}

/// A time-bar button: an SF Symbol in a borderless AppKit button, so it reads
/// as a Mac control and a test can click it as the mouse does.
struct PlanetNavButton: NSViewRepresentable {
    let symbol: String
    let help: String
    let identifier: String
    let mirrored: Bool
    let action: () -> Void

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }
        @objc func clicked(_ sender: NSButton) { action() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(
            title: "", target: context.coordinator, action: #selector(Coordinator.clicked(_:)))
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.identifier = NSUserInterfaceItemIdentifier(identifier)
        update(button)
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.action = action
        update(button)
    }

    private func update(_ button: NSButton) {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: help)
        button.image = mirrored ? image.map(Self.mirror) : image
        button.toolTip = help
        button.setAccessibilityLabel(help)
    }

    /// The play symbol turned to point left, for playing backward.
    private static func mirror(_ image: NSImage) -> NSImage {
        let flipped = NSImage(size: image.size, flipped: false) { rect in
            let transform = NSAffineTransform()
            transform.translateX(by: rect.width, yBy: 0)
            transform.scaleX(by: -1, yBy: 1)
            transform.concat()
            image.draw(in: rect)
            return true
        }
        flipped.isTemplate = true
        return flipped
    }
}
