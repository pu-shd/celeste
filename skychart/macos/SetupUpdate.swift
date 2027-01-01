// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Update on macOS: the Lazarus page fu_config_internet laid out as
/// a Mac settings window. Its four tabs stay tabs, bound to the page's tab
/// control, so Celeste can still open the window at a given tab.
struct UpdateSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView(selection: model.choice("PageControl1")) {
            ElementsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageElem")) }
                .tag(0)
            OnlinePicturesPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PagePict")) }
                .tag(1)
            SatellitesPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageArtSat")) }
                .tag(2)
            ProxyPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageProxy")) }
                .tag(3)
        }
        .padding(16)
        .frame(width: 720, height: 560)
    }
}

/// A group's title, above its rows. The page's titles end in a note in
/// parentheses, such as "(one URL by line)", shown on its own line.
private struct GroupTitle: View {
    let text: String

    var body: some View {
        let parts = text.trimmingCharacters(in: .whitespaces).split(
            separator: "(", maxSplits: 1)
        VStack(alignment: .leading, spacing: 2) {
            Text(parts.first.map { $0.trimmingCharacters(in: .whitespaces) } ?? "")
                .font(.headline)
                .fixedSize()
            if parts.count > 1 {
                Text("(" + parts[1])
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .fixedSize()
            }
        }
    }
}

/// A list of URLs, one by line, with the page's buttons that fill it in.
private struct URLList: View {
    @ObservedObject var model: SetupModel
    let title: String
    let list: String
    let presets: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupTitle(text: model.label(title))
            SetupTextArea(model: model, name: list)
            HStack(spacing: 8) {
                ForEach(presets, id: \.self) { name in
                    SetupButton(model: model, name: name)
                }
                Spacer()
            }
        }
    }
}

/// Where Celeste downloads comet and asteroid orbital elements.
struct ElementsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            URLList(
                model: model, title: "GroupBox3", list: "CometUrlList",
                presets: ["comdefault", "commpc", "comvanbuitenen"])
            URLList(
                model: model, title: "GroupBox4", list: "AsteroidUrlList",
                presets: ["astdefault", "astcdc", "astcdcneo", "mpcorb"])
        }
    }
}

/// Where Celeste downloads artificial satellite elements.
struct SatellitesPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            URLList(
                model: model, title: "GroupBox6", list: "TLEUrlList",
                presets: ["tlecelestrack", "tleinfo", "tlemanual"])
            Spacer()
        }
    }
}

/// The servers Celeste asks for DSS pictures: a name and a URL each.
struct OnlinePicturesPage: View {
    @ObservedObject var model: SetupModel
    private let grid = "DSSpictures"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                GroupTitle(text: model.label("GroupBox5"))
                Spacer()
                SetupButton(model: model, name: "DefaultDSS")
            }
            HStack(spacing: 10) {
                Text(model.cell(grid, 0, 0)).frame(width: 180, alignment: .leading)
                Text(model.cell(grid, 1, 0)).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, 18)
            List {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 10) {
                        SetupCellField(model: model, grid: grid, column: 0, row: row)
                            .frame(width: 180)
                        SetupCellField(model: model, grid: grid, column: 1, row: row)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var rows: [Int] {
        let count = model.rows(grid)
        return count > 1 ? Array(1..<count) : []
    }
}

/// The proxy Celeste connects through, the FTP password, and whether it
/// asks before connecting.
private struct ProxyPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProxyControls(model: model)
            Divider()
            SetupToggle(model: model, name: "CheckBox1")
            Spacer()
        }
    }
}

/// The proxy and the FTP password; Settings > Network shows them on macOS.
struct ProxyControls: View {
    @ObservedObject var model: SetupModel

    // Laid out as the other sections of Settings: a title, rows with their
    // label beside the control, and a note.
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: "Proxy")
                SetupToggle(model: model, name: "httpproxy")
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    SetupToggle(model: model, name: "SocksProxy")
                    if model.shown("SocksType") {
                        SetupPopup(model: model, name: "SocksType")
                    }
                }
                // The page shows the server's fields only with a proxy on.
                if model.shown("Panel2") {
                    SetupForm {
                        LabeledRow(model.label("Label2")) {
                            SetupField(
                                model: model, name: "proxyhost", width: 220, alignment: .leading)
                        }
                        LabeledRow(model.label("Label3")) {
                            SetupField(
                                model: model, name: "proxyport", width: 80, alignment: .leading)
                        }
                        LabeledRow(model.label("Label4")) {
                            SetupField(
                                model: model, name: "proxyuser", width: 180, alignment: .leading)
                        }
                        LabeledRow(model.label("Label5")) {
                            SetupSecureField(model: model, name: "proxypass", width: 180)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 20)
                }
                Note(text: "Downloads and online lookups go through the proxy.")
            }
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: "FTP")
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(model.label("Label1"))
                        .fixedSize()
                    SetupField(model: model, name: "anonpass", width: 180, alignment: .leading)
                    Spacer(minLength: 0)
                }
                SetupToggle(model: model, name: "ftppassive")
                Note(text: "The anonymous password is sent to FTP servers that ask for one.")
            }
        }
    }
}

/// A section's title, as the panes of Settings show it.
private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A note under a section, as the panes of Settings show it.
private struct Note: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A row of a form whose labels, as in Settings, end in no colon; the
/// controls line up with the rows above.
private struct LabeledRow<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .fixedSize()
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                content
            }
            .alignmentGuide(.setupColumn) { $0[.leading] }
        }
    }
}

/// A password field. The page keeps each key as it is typed, as its own
/// field does.
struct SetupSecureField: View {
    @ObservedObject var model: SetupModel
    let name: String
    var width: CGFloat = 200

    var body: some View {
        SecureField(
            model.label(name),
            text: Binding(
                get: { model.text(name) },
                set: { model.commit(name, $0) })
        )
        .labelsHidden()
        .frame(width: width)
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// A memo of lines, such as URLs, as a Mac text view. Each change goes to
/// the page as it is typed, which keeps it as it would on leaving its memo,
/// so closing the window keeps what was typed. Smart quotes, dashes and
/// links are off, so a URL stays as typed.
private struct SetupTextArea: NSViewRepresentable {
    @ObservedObject var model: SetupModel
    let name: String

    func makeCoordinator() -> Coordinator { Coordinator(model: model, name: name) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.borderType = .bezelBorder
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.identifier = NSUserInterfaceItemIdentifier("setup." + name)
        if let text = scroll.documentView as? NSTextView {
            text.isRichText = false
            text.allowsUndo = true
            text.font = .monospacedSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular)
            text.isAutomaticQuoteSubstitutionEnabled = false
            text.isAutomaticDashSubstitutionEnabled = false
            text.isAutomaticTextReplacementEnabled = false
            text.isAutomaticSpellingCorrectionEnabled = false
            text.isAutomaticLinkDetectionEnabled = false
            text.isContinuousSpellCheckingEnabled = false
            // URLs run long: scroll sideways rather than wrap.
            text.isHorizontallyResizable = true
            text.textContainer?.widthTracksTextView = false
            text.textContainer?.containerSize = NSSize(
                width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
            text.string = Coordinator.lines(model.text(name))
            text.delegate = context.coordinator
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let text = scroll.documentView as? NSTextView else { return }
        // A preset button fills the memo on the page; typing does not
        // change it from what the view shows.
        let page = Coordinator.lines(model.text(name))
        if Coordinator.lines(text.string) != page {
            text.string = page
        }
        text.isEditable = model.enabled(name)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        let model: SetupModel
        let name: String

        init(model: SetupModel, name: String) {
            self.model = model
            self.name = name
        }

        /// The memo's text without the line break it ends with.
        static func lines(_ text: String) -> String {
            var text = text.replacingOccurrences(of: "\r\n", with: "\n")
            while text.hasSuffix("\n") { text.removeLast() }
            return text
        }

        func textDidChange(_ notification: Notification) {
            guard let text = notification.object as? NSTextView else { return }
            model.controls.setText(text.string, of: name)
        }
    }
}
