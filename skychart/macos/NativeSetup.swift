// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// The Lazarus page behind a SwiftUI Setup window (cu_native_setup.pas).
/// Controls are named as on that page; setting one runs its own handler, so
/// the page keeps every rule it has, and the window applies the change.
@MainActor
@objc(CDCSetupControls)
protocol SetupControls: NSObjectProtocol {
    @objc(textOf:) func text(of name: String) -> String
    @objc(setText:of:) func setText(_ value: String, of name: String)
    @objc(checkedOf:) func checked(of name: String) -> Bool
    @objc(setChecked:of:) func setChecked(_ value: Bool, of name: String)
    @objc(indexOf:) func index(of name: String) -> Int
    @objc(setIndex:of:) func setIndex(_ value: Int, of name: String)
    @objc(itemsOf:) func items(of name: String) -> [String]
    @objc(pictureOf:) func picture(of name: String) -> Data
    @objc(itemCheckedOf:at:) func itemChecked(of name: String, at item: Int) -> Bool
    @objc(setItemChecked:of:at:) func setItemChecked(_ value: Bool, of name: String, at item: Int)
    @objc(positionOf:) func position(of name: String) -> Int
    @objc(setPosition:of:) func setPosition(_ value: Int, of name: String)
    @objc(minimumOf:) func minimum(of name: String) -> Int
    @objc(maximumOf:) func maximum(of name: String) -> Int
    @objc(enabledOf:) func enabled(of name: String) -> Bool
    @objc(shownOf:) func shown(of name: String) -> Bool
    @objc(press:) func press(_ name: String)
    @objc(step:up:) func step(_ name: String, up: Bool)
    @objc(closeWindow) func closeWindow()
    @objc(rowsOf:) func rows(of name: String) -> Int
    @objc(cellOf:column:row:) func cell(of name: String, column: Int, row: Int) -> String
    @objc(setCell:of:column:row:) func setCell(
        _ value: String, of name: String, column: Int, row: Int)
    @objc(pressCell:column:row:) func pressCell(_ name: String, column: Int, row: Int)
    @objc(pickListOf:column:) func pickList(of name: String, column: Int) -> [String]
    @objc(dayOf:) func day(of name: String) -> Double
    @objc(setDay:of:) func setDay(_ value: Double, of name: String)
    @objc(popup:row:) func popup(_ name: String, row: Int)
    @objc(colorOf:) func color(of name: String) -> Int
    @objc(hold:down:) func hold(_ name: String, down: Bool)
    @objc(fitWidth:height:) func fit(width: Double, height: Double)
}

/// Reads the page's controls, and redraws after each change, since a
/// handler often changes other controls too (Now fills in the date).
@MainActor
final class SetupModel: ObservableObject {
    let controls: SetupControls
    @Published private(set) var revision = 0
    /// Text being typed in a field, by control, until editing ends. View
    /// state lives here: the build VM's toolchain cannot expand @State.
    @Published var drafts: [String: String] = [:]
    /// The view the content is hosted in, so a sheet can find its window.
    weak var host: NSView?
    /// Numbers the view keeps, such as a map's zoom, by name.
    @Published var numbers: [String: Double] = [:]
    /// Pictures by control: large, so read once each time the window shows
    /// and after a button, which may load another.
    private var pictures: [String: NSImage] = [:]
    /// The bytes each live picture was made from.
    private var pictureData: [String: Data] = [:]

    init(controls: SetupControls) {
        self.controls = controls
    }

    func reload() { revision &+= 1 }

    func picture(_ name: String) -> NSImage? {
        if let image = pictures[name] { return image }
        let data = controls.picture(of: name)
        guard !data.isEmpty, let image = NSImage(data: data) else { return nil }
        pictures[name] = image
        return image
    }

    /// A picture the page redraws by itself, such as Pictures' preview of
    /// the background image: read each time, made again only when it changed.
    func livePicture(_ name: String) -> NSImage? {
        let data = controls.picture(of: name)
        guard !data.isEmpty else { return nil }
        if pictureData[name] != data || pictures[name] == nil {
            pictures[name] = NSImage(data: data)
            pictureData[name] = data
        }
        return pictures[name]
    }

    func forgetPictures() { pictures.removeAll() }

    func text(_ name: String) -> String { controls.text(of: name) }

    /// A caption as a label: no accelerator mark, trailing colon or spaces.
    func label(_ name: String) -> String { SetupModel.plain(controls.text(of: name)) }

    static func plain(_ caption: String) -> String {
        var text = caption.replacingOccurrences(of: "&", with: "")
            .trimmingCharacters(in: .whitespaces)
        while text.hasSuffix(":") {
            text = String(text.dropLast()).trimmingCharacters(in: .whitespaces)
        }
        return text
    }

    func enabled(_ name: String) -> Bool { controls.enabled(of: name) }
    func shown(_ name: String) -> Bool { controls.shown(of: name) }
    func items(_ name: String) -> [String] { controls.items(of: name) }
    func index(_ name: String) -> Int { controls.index(of: name) }

    func draft(_ name: String) -> Binding<String> {
        Binding(
            get: { self.drafts[name] ?? self.controls.text(of: name) },
            set: { self.drafts[name] = $0 })
    }

    /// Hands a field's typed text to the page, if any was typed.
    func commitDraft(_ name: String) {
        guard let value = drafts.removeValue(forKey: name) else { return }
        commit(name, value)
    }

    func commit(_ name: String, _ value: String) {
        controls.setText(value, of: name)
        reload()
    }

    func press(_ name: String) {
        controls.press(name)
        forgetPictures()
        reload()
    }

    func step(_ name: String, up: Bool) {
        controls.step(name, up: up)
        reload()
    }

    /// Holds a control down, as a press on a handpad arrow does, or lets it
    /// go. Held controls are kept by name, so one is let go only once.
    func hold(_ name: String, down: Bool) {
        let key = "held." + name
        guard (numbers[key] != nil) != down else { return }
        numbers[key] = down ? 1 : nil
        controls.hold(name, down: down)
        reload()
    }

    func held(_ name: String) -> Bool { numbers["held." + name] != nil }

    /// A string grid's rows, counting its title row.
    func rows(_ name: String) -> Int { controls.rows(of: name) }

    func cell(_ name: String, _ column: Int, _ row: Int) -> String {
        controls.cell(of: name, column: column, row: row)
    }

    func setCell(_ name: String, _ column: Int, _ row: Int, _ value: String) {
        controls.setCell(value, of: name, column: column, row: row)
        reload()
    }

    /// Clicks a cell: the page toggles, chooses or downloads, as for a click.
    func pressCell(_ name: String, _ column: Int, _ row: Int) {
        controls.pressCell(name, column: column, row: row)
        reload()
    }

    func pickList(_ name: String, _ column: Int) -> [String] {
        controls.pickList(of: name, column: column)
    }

    /// A date field's day. The page gives a TDateTime, days since 30
    /// December 1899, for a day that starts at 0h UT.
    func day(_ name: String) -> Binding<Date> {
        Binding(
            get: {
                let days = self.controls.day(of: name)
                return Date(timeIntervalSince1970: (days - SetupModel.unixDay) * 86_400)
            },
            set: {
                let days = ($0.timeIntervalSince1970 / 86_400).rounded(.down)
                self.controls.setDay(days + SetupModel.unixDay, of: name)
                self.reload()
            })
    }

    /// TDateTime of 1 January 1970.
    static let unixDay = 25_569.0

    /// Opens a list view's context menu at a row, so the page's menu items
    /// then act on that row's item.
    func popup(_ name: String, _ row: Int) {
        controls.popup(name, row: row)
    }

    /// A color swatch's color, or nil for none. The page keeps colors as
    /// TColor: blue in the high byte, red in the low.
    func color(_ name: String) -> Color? {
        let value = controls.color(of: name)
        guard value >= 0 else { return nil }
        return Color(
            red: Double(value & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
            blue: Double((value >> 16) & 0xFF) / 255)
    }

    func checked(_ name: String) -> Binding<Bool> {
        Binding(
            get: { self.controls.checked(of: name) },
            set: {
                self.controls.setChecked($0, of: name)
                self.reload()
            })
    }

    func choice(_ name: String) -> Binding<Int> {
        Binding(
            get: { self.controls.index(of: name) },
            set: {
                self.controls.setIndex($0, of: name)
                self.reload()
            })
    }

    func item(_ name: String, _ item: Int) -> Binding<Bool> {
        Binding(
            get: { self.controls.itemChecked(of: name, at: item) },
            set: {
                self.controls.setItemChecked($0, of: name, at: item)
                self.reload()
            })
    }

    func setPosition(_ name: String, _ value: Int) {
        controls.setPosition(value, of: name)
    }

    /// A slider's or up-down arrow's range.
    func minimum(_ name: String) -> Int { controls.minimum(of: name) }
    func maximum(_ name: String) -> Int { controls.maximum(of: name) }

    func position(_ name: String) -> Binding<Double> {
        Binding(
            get: { Double(self.controls.position(of: name)) },
            set: {
                self.controls.setPosition(Int($0.rounded()), of: name)
                self.reload()
            })
    }
}

extension HorizontalAlignment {
    private enum SetupColumn: AlignmentID {
        static func defaultValue(in dimensions: ViewDimensions) -> CGFloat {
            dimensions[.leading]
        }
    }

    /// Where the controls of a Setup form start, right of the labels.
    static let setupColumn = HorizontalAlignment(SetupColumn.self)
}

/// A form of labelled rows: labels right-aligned in one column, controls
/// left-aligned beside them, as in the Mac's own settings windows.
struct SetupForm<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .setupColumn, spacing: 10) {
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// One row: "Label:" and the controls. An empty title leaves the label out
/// and lines the controls up with the rows above.
struct SetupRow<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if !title.isEmpty {
                Text(title + ":")
                    .fixedSize()
                    .multilineTextAlignment(.trailing)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                content
            }
            .alignmentGuide(.setupColumn) { $0[.leading] }
        }
    }
}

/// A line between groups of rows.
struct SetupDivider: View {
    var body: some View {
        Divider()
            .frame(width: 460)
            .padding(.vertical, 2)
    }
}

/// A text field that hands its value to the page when editing ends (Return
/// or leaving the field), not at every key.
struct SetupField: View {
    @ObservedObject var model: SetupModel
    let name: String
    var width: CGFloat = 60
    var alignment: TextAlignment = .trailing

    var body: some View {
        TextField(
            model.label(name),
            text: model.draft(name),
            onEditingChanged: { editing in
                if !editing { model.commitDraft(name) }
            },
            onCommit: { model.commitDraft(name) }
        )
        .labelsHidden()
        .multilineTextAlignment(alignment)
        .frame(width: width)
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// An angle field, Celeste's TRaDec: shown as 10°30′00″ or 1h30m00s, and
/// typed as up to three numbers (degrees or hours, minutes, seconds) with any
/// marks between them. The page gets the angle as a decimal.
struct SetupAngleField: View {
    @ObservedObject var model: SetupModel
    let name: String
    let hours: Bool
    var width: CGFloat = 110

    var body: some View {
        let shown = SetupAngle.display(model.text(name), hours: hours)
        TextField(
            model.label(name),
            text: Binding(
                get: { model.drafts[name] ?? shown },
                set: { model.drafts[name] = $0 }),
            onEditingChanged: { editing in
                if !editing { commit() }
            },
            onCommit: commit
        )
        .labelsHidden()
        .multilineTextAlignment(.trailing)
        .frame(width: width)
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }

    private func commit() {
        guard let typed = model.drafts.removeValue(forKey: name) else { return }
        if let value = SetupAngle.value(typed) {
            model.commit(name, String(value))
        } else {
            model.reload()
        }
    }
}

enum SetupAngle {
    static func parts(_ text: String) -> [Double] {
        text.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
            .filter { !$0.isEmpty }
            .compactMap(Double.init)
    }

    /// TRaDec's text, 010d30m00s or 01h30m00s, with the Mac's marks.
    static func display(_ text: String, hours: Bool) -> String {
        let numbers = parts(text)
        guard numbers.count == 3 else { return text }
        let minutes = String(format: "%02d", Int(numbers[1]))
        let seconds = String(format: "%02d", Int(numbers[2].rounded()))
        return hours
            ? "\(Int(numbers[0]))h\(minutes)m\(seconds)s"
            : "\(Int(numbers[0]))°\(minutes)′\(seconds)″"
    }

    /// Degrees or hours, then minutes and seconds; nil when none was typed.
    static func value(_ typed: String) -> Double? {
        let numbers = parts(typed)
        guard let first = numbers.first else { return nil }
        let minutes = numbers.count > 1 ? numbers[1] : 0
        let seconds = numbers.count > 2 ? numbers[2] : 0
        return first + minutes / 60 + seconds / 3600
    }
}

/// A number field with the page's up-down arrows beside it.
struct SetupStepperField: View {
    @ObservedObject var model: SetupModel
    let name: String
    let arrows: String
    var width: CGFloat = 44

    var body: some View {
        HStack(spacing: 2) {
            SetupField(model: model, name: name, width: width)
            Stepper(
                model.label(name),
                onIncrement: { model.step(arrows, up: true) },
                onDecrement: { model.step(arrows, up: false) }
            )
            .labelsHidden()
            .disabled(!model.enabled(arrows))
            .accessibilityIdentifier("setup." + arrows)
        }
    }
}

/// A pop-up menu for a combo box or radio group.
struct SetupPopup: View {
    @ObservedObject var model: SetupModel
    let name: String
    /// The widest the popup gets; a list with long entries sets one so the
    /// popup does not widen the window to the longest of them.
    var maxWidth: CGFloat?

    var body: some View {
        let items = model.items(name)
        let picker = Picker(model.label(name), selection: model.choice(name)) {
            ForEach(items.indices, id: \.self) { index in
                Text(items[index]).tag(index)
            }
        }
        .labelsHidden()
        .pickerStyle(MenuPickerStyle())
        return Group {
            if let maxWidth = maxWidth {
                picker.frame(maxWidth: maxWidth)
            } else {
                picker.fixedSize()
            }
        }
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// A radio group as a segmented control, for two or three short choices.
struct SetupSegments: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        let items = model.items(name)
        Picker(model.label(name), selection: model.choice(name)) {
            ForEach(items.indices, id: \.self) { index in
                Text(items[index]).tag(index)
            }
        }
        .labelsHidden()
        .pickerStyle(SegmentedPickerStyle())
        .fixedSize()
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }
}

struct SetupToggle: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        let checked = model.checked(name)
        // A caption broken over lines on the page reads as one line beside a
        // Mac checkbox.
        let title = model.label(name).split(whereSeparator: \.isNewline).joined(separator: " ")
        SetupNSButton(
            title: title, identifier: "setup." + name, checkbox: true,
            isOn: checked.wrappedValue, enabled: model.enabled(name)
        ) { checked.wrappedValue = $0 }
        .fixedSize()
    }
}

struct SetupButton: View {
    @ObservedObject var model: SetupModel
    let name: String
    var title: String?

    var body: some View {
        SetupNSButton(
            title: title ?? model.label(name), identifier: "setup." + name, checkbox: false,
            isOn: false, enabled: model.enabled(name)
        ) { _ in model.press(name) }
        .fixedSize()
    }
}

/// A small button beside a list, such as + and −, that presses the page's
/// button and shows its caption as help.
struct SetupListButton: View {
    @ObservedObject var model: SetupModel
    let name: String
    let symbol: String

    var body: some View {
        Button {
            model.press(name)
        } label: {
            Image(systemName: symbol)
                .frame(width: 16, height: 16)
        }
        .disabled(!model.enabled(name))
        .help(model.label(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// An AppKit push button or check box. Unlike a SwiftUI one, the NSButton
/// carries its title and identifier, so tests and tools find it by them.
struct SetupNSButton: NSViewRepresentable {
    let title: String
    let identifier: String
    let checkbox: Bool
    let isOn: Bool
    let enabled: Bool
    let action: (Bool) -> Void

    @MainActor
    final class Coordinator: NSObject {
        var action: (Bool) -> Void
        init(action: @escaping (Bool) -> Void) { self.action = action }
        @objc func clicked(_ sender: NSButton) { action(sender.state == .on) }
    }

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(
            title: title, target: context.coordinator,
            action: #selector(Coordinator.clicked(_:)))
        if checkbox {
            button.setButtonType(.switch)
        } else {
            button.bezelStyle = .rounded
        }
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.action = action
        button.title = title
        button.identifier = NSUserInterfaceItemIdentifier(identifier)
        button.isEnabled = enabled
        if checkbox { button.state = isOn ? .on : .off }
    }
}

/// A check group or check list as check boxes in columns.
struct SetupChecks: View {
    @ObservedObject var model: SetupModel
    let name: String
    var columns = 3
    var width: CGFloat = 420

    var body: some View {
        let items = model.items(name)
        let rows = stride(from: 0, to: items.count, by: max(columns, 1)).map {
            Array($0..<min($0 + columns, items.count))
        }
        // One line holds the boxes at their own width; columns of several
        // lines share the width. Titles never wrap, and the first line's
        // baseline meets the row's label.
        let column: CGFloat? = rows.count > 1 ? width / CGFloat(columns) - 12 : nil
        VStack(alignment: .leading, spacing: 6) {
            ForEach(rows, id: \.self) { row in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    ForEach(row, id: \.self) { index in
                        Toggle(items[index], isOn: model.item(name, index))
                            .fixedSize()
                            .frame(minWidth: column, alignment: .leading)
                            .accessibilityIdentifier("setup.\(name).\(index)")
                    }
                }
            }
        }
        .disabled(!model.enabled(name))
    }
}

/// A path field with a Choose… button that opens the standard Open panel.
struct SetupPathField: View {
    @ObservedObject var model: SetupModel
    let name: String
    let folders: Bool
    var width: CGFloat = 260

    var body: some View {
        SetupField(model: model, name: name, width: width, alignment: .leading)
        Button("Choose…") {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = folders
            panel.canChooseFiles = !folders
            panel.allowsMultipleSelection = false
            let current = model.text(name)
            if !current.isEmpty {
                panel.directoryURL = URL(fileURLWithPath: current, isDirectory: folders)
            }
            if panel.runModal() == .OK, let url = panel.url {
                model.commit(name, url.path)
            }
        }
        .disabled(!model.enabled(name))
    }
}

/// Text the page computes, such as the time in UT, shown beside a row.
struct SetupNote: View {
    let text: String
    var body: some View {
        Text(text.trimmingCharacters(in: .whitespaces))
            .foregroundColor(.secondary)
            .fixedSize()
    }
}

/// A memo the page writes its messages to, as it loads or downloads, kept
/// scrolled to its end.
struct SetupMessages: View {
    @ObservedObject var model: SetupModel
    let name: String
    /// The most lines shown; a long load writes many more.
    var limit = 400

    var body: some View {
        let lines = model.text(name).replacingOccurrences(of: "\r\n", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
        let text = lines.suffix(limit).joined(separator: "\n")
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(text)
                        .font(.system(size: 11, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(6)
            }
            .onAppear { proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: text) { _ in proxy.scrollTo("end", anchor: .bottom) }
        }
        .background(Color(NSColor.textBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 4).stroke(Color(NSColor.separatorColor))
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("setup." + name)
    }
}

/// A color swatch: the page's shape, whose click opens the page's color
/// dialog.
struct SetupColorWell: View {
    @ObservedObject var model: SetupModel
    let name: String
    var help: String?

    var body: some View {
        Button {
            model.press(name)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(model.color(name) ?? Color.clear)
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.secondary.opacity(0.6), lineWidth: 1)
            }
            .frame(width: 44, height: 22)
        }
        .buttonStyle(BorderlessButtonStyle())
        .disabled(!model.enabled(name))
        .help(help ?? "")
        .accessibilityIdentifier("setup." + name)
    }
}

/// A number field with arrows that step it within an up-down arrow's
/// range: the page reads the field, which the arrow is tied to.
struct SetupNumberStepper: View {
    @ObservedObject var model: SetupModel
    let field: String
    let arrows: String
    var width: CGFloat = 40

    var body: some View {
        HStack(spacing: 2) {
            SetupField(model: model, name: field, width: width)
            Stepper(
                model.label(field),
                onIncrement: { step(1) },
                onDecrement: { step(-1) }
            )
            .labelsHidden()
            .disabled(!model.enabled(field))
            .accessibilityIdentifier("setup." + arrows)
        }
    }

    private func step(_ by: Int) {
        let low = model.minimum(arrows)
        let high = max(low, model.maximum(arrows))
        let value = (Int(model.text(field).trimmingCharacters(in: .whitespaces)) ?? low) + by
        let kept = min(max(value, low), high)
        model.setPosition(arrows, kept)
        model.commit(field, String(kept))
    }
}

/// A date field: a date edit or a Julian day picker, shown as a Mac date
/// picker. Days are in UT, as the page keeps them.
struct SetupDayPicker: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        DatePicker(model.label(name), selection: model.day(name), displayedComponents: .date)
            .labelsHidden()
            .datePickerStyle(FieldDatePickerStyle())
            .environment(\.timeZone, TimeZone(identifier: "UTC") ?? .current)
            .fixedSize()
            .disabled(!model.enabled(name))
            .accessibilityIdentifier("setup." + name)
    }
}

/// A slider for the page's track bar, over its range.
struct SetupSlider: View {
    @ObservedObject var model: SetupModel
    let name: String
    var width: CGFloat = 240

    var body: some View {
        let low = Double(model.minimum(name))
        let high = max(low + 1, Double(model.maximum(name)))
        Slider(value: model.position(name), in: low...high)
            .frame(width: width)
            .disabled(!model.enabled(name))
            .accessibilityIdentifier("setup." + name)
    }
}

/// A grid cell as a text field, handed to the page when editing ends.
struct SetupCellField: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let column: Int
    let row: Int

    var body: some View {
        let key = "\(grid):\(column):\(row)"
        TextField(
            "",
            text: Binding(
                get: { model.drafts[key] ?? model.cell(grid, column, row) },
                set: { model.drafts[key] = $0 }),
            onEditingChanged: { editing in
                if !editing { commit(key) }
            },
            onCommit: { commit(key) }
        )
        .textFieldStyle(RoundedBorderTextFieldStyle())
    }

    private func commit(_ key: String) {
        guard let value = model.drafts.removeValue(forKey: key) else { return }
        model.setCell(grid, column, row, value)
    }
}

/// A Setup window's SwiftUI content, put in the Lazarus window in place of
/// its page by cu_native_setup.pas.
@MainActor
@objc(CDCNativeSetup)
final class NativeSetup: NSObject {
    let model: SetupModel
    private let hosting: NSView
    private var monitor: Any?
    private var refresh: Timer?

    /// With refreshing, the view reads the page again twice a second while
    /// the window shows: the page writes its messages as it loads or
    /// downloads, during a button's action.
    private init(model: SetupModel, content: AnyView, refreshing: Bool = false) {
        self.model = model
        let controls = model.controls
        hosting = NSHostingView(rootView: content.onExitCommand { controls.closeWindow() })
        super.init()
        model.host = hosting
        // Lazarus sends keys to its focused control, and this window has
        // none, so Escape is caught here while the window is up.
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.closes(on: event) else { return event }
            return nil
        }
        if refreshing {
            // Default mode only: not while a menu or pop-up is open.
            let timer = Timer(
                timeInterval: 0.5, target: self, selector: #selector(tick), userInfo: nil,
                repeats: true)
            RunLoop.main.add(timer, forMode: .default)
            refresh = timer
        }
    }

    @objc private func tick() {
        guard hosting.window?.isVisible == true else { return }
        model.reload()
        fit()
    }

    /// Sizes the window to its content, which grows and shrinks as the page
    /// changes. Lazarus sizes the view the content sits in, so the form is
    /// resized, keeping the window's top-left corner where it was.
    private func fit() {
        let size = hosting.fittingSize
        let current = hosting.bounds.size
        guard abs(size.height - current.height) > 1 || abs(size.width - current.width) > 1
        else { return }
        model.controls.fit(width: Double(size.width), height: Double(size.height))
        // Lazarus's view does not resize its subviews, so the layout follows
        // it here rather than staying centred at its old size.
        if let superview = hosting.superview { hosting.frame = superview.bounds }
    }

    /// Closes the window for Escape while it is the key or modal window,
    /// ending any typing first so the field keeps what was typed.
    private func closes(on event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard event.keyCode == 53, modifiers.subtracting([.function, .numericPad]).isEmpty,
            let window = hosting.window, window.isVisible,
            event.window === window || NSApp.modalWindow === window
        else { return false }
        window.makeFirstResponder(nil)
        model.controls.closeWindow()
        return true
    }

    /// Stops watching keys and refreshing; called as the window goes away.
    @objc func detach() {
        if let monitor = monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        refresh?.invalidate()
        refresh = nil
    }

    /// The window laid out as Layout, or nil for a layout Celeste lacks.
    @objc(hostLayout:controls:)
    static func host(layout: String, controls: SetupControls) -> NativeSetup? {
        let model = SetupModel(controls: controls)
        switch layout {
        case "datetime":
            return NativeSetup(model: model, content: AnyView(DateTimeSetup(model: model)))
        case "observatory":
            return NativeSetup(model: model, content: AnyView(ObservatorySetup(model: model)))
        case "chart":
            return NativeSetup(model: model, content: AnyView(ChartFeaturesSetup(model: model)))
        case "catalog":
            return NativeSetup(model: model, content: AnyView(CatalogSetup(model: model)))
        case "display":
            return NativeSetup(model: model, content: AnyView(DisplaySetup(model: model)))
        case "solsys":
            return NativeSetup(
                model: model, content: AnyView(SolarSystemSetup(model: model)), refreshing: true)
        case "pictures":
            return NativeSetup(
                model: model, content: AnyView(PicturesSetup(model: model)), refreshing: true)
        case "update":
            return NativeSetup(model: model, content: AnyView(UpdateSetup(model: model)))
        case "telescope":
            return NativeSetup(model: model, content: AnyView(TelescopeSetup(model: model)))
        case "tcpserver":
            // Read twice a second as programs connect and disconnect.
            return NativeSetup(
                model: model, content: AnyView(ServerSetup(model: model)), refreshing: true)
        case "planetinfo":
            // Read twice a second as time plays and the view changes.
            return NativeSetup(
                model: model, content: AnyView(PlanetInfoSidebar(model: model)),
                refreshing: true)
        case "updcatalog":
            // Read twice a second as downloads progress and catalogs change.
            return NativeSetup(
                model: model, content: AnyView(ManageCatalogs(model: model)), refreshing: true)
        case "clock":
            // Read twice a second as the clock ticks.
            return NativeSetup(
                model: model, content: AnyView(ClockFace(model: model)), refreshing: true)
        case "updateprogress":
            // Read twice a second as the download goes.
            return NativeSetup(
                model: model, content: AnyView(UpdateProgress(model: model)), refreshing: true)
        case "telescopeconnection":
            // Read twice a second for the mount's position, lights and messages.
            return NativeSetup(
                model: model, content: AnyView(TelescopeConnectionSetup(model: model)),
                refreshing: true)
        default:
            return nil
        }
    }

    @objc var view: NSView { hosting }
    @objc var fittingSize: NSSize { hosting.fittingSize }
    /// Reads the page again as the window shows, its pictures too.
    @objc func reload() {
        model.forgetPictures()
        model.reload()
    }
}
