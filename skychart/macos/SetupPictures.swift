// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Pictures on macOS: the Lazarus page fu_config_pictures laid out
/// as a Mac settings window. Its four tabs stay tabs, bound to the page's
/// tab control, which turns to Background itself from the archive tab.
/// The page draws its preview of the background picture a moment after a
/// slider moves, so the window reads the page again while it is open.
struct PicturesSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView(selection: model.choice("PageControl1")) {
            ObjectsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
                .tag(0)
            BackgroundPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page2")) }
                .tag(1)
            OnlineDSSPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page3")) }
                .tag(2)
            ArchivePage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page4")) }
                .tag(3)
        }
        .padding(16)
        .frame(width: 720, height: 600)
    }
}

/// A group's title, above its rows.
private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .fixedSize()
    }
}

/// Pictures of catalogued objects, drawn in place of their symbols.
private struct ObjectsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: model.label("Label50"))
            SetupForm {
                SetupRow(model.label("Label264")) {
                    SetupPathField(model: model, name: "imgpath", folders: true, width: 320)
                }
                SetupRow("") { SetupToggle(model: model, name: "ShowImagesBox") }
                SetupRow("") {
                    SetupButton(model: model, name: "ScanImages")
                    Text(model.label("nimages")).foregroundColor(.secondary)
                }
                SetupDivider()
                SetupRow(model.label("Label266")) { SetupSlider(model: model, name: "ImgLumBar") }
                SetupRow(model.label("Label268")) {
                    SetupSlider(model: model, name: "ImgContrastBar")
                }
                SetupRow("") { SetupButton(model: model, name: "ResetLum") }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(model.label("Label3"))
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }
}

/// One FITS picture shown behind the chart, with a preview the page draws.
private struct BackgroundPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: model.label("Label270"))
            Text(model.label("Label5")).foregroundColor(.secondary)
            SetupForm {
                SetupRow(model.label("Label271")) {
                    SetupPathField(model: model, name: "backimg", folders: false, width: 320)
                }
                SetupRow("") {
                    SetupToggle(model: model, name: "ShowBackImg")
                    SetupButton(model: model, name: "Header1")
                }
                SetupDivider()
                SetupRow(model.label("Label1")) { SetupSlider(model: model, name: "ImgLumBar2") }
                SetupRow(model.label("Label2")) {
                    SetupSlider(model: model, name: "ImgContrastBar2")
                }
                SetupRow(model.label("Label4")) { SetupSlider(model: model, name: "ImgTrBar2") }
                SetupRow(model.label("Label9")) {
                    SetupPopup(model: model, name: "ImgITT2", maxWidth: 160)
                    SetupButton(model: model, name: "Button5")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(model.label("backimginfo"))
                .font(.callout)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Preview(image: model.livePicture("Image1"))
        }
    }
}

/// The page's preview: black where there is no picture, as on the page.
private struct Preview: View {
    let image: NSImage?

    var body: some View {
        ZStack {
            Color.black
            if let image = image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .accessibilityIdentifier("setup.Image1")
    }
}

/// Where Celeste downloads DSS pictures, and whether it keeps them.
private struct OnlineDSSPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: model.label("GroupBox1"))
            SetupPopup(model: model, name: "OnlineDSSList", maxWidth: 460)
            Divider()
            SectionTitle(text: model.label("GroupBox2"))
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                SetupToggle(model: model, name: "ArchiveBox")
                SetupPathField(model: model, name: "ArchiveDirectory1", folders: true, width: 300)
            }
            SetupToggle(model: model, name: "ConfirmArchive")
            Spacer()
        }
    }
}

/// Folders of pictures to show on the chart: on or off, the folder, and
/// how many pictures the last scan found.
private struct ArchivePage: View {
    @ObservedObject var model: SetupModel
    private let grid = "StringGrid1"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(text: model.label("Label7"))
                Spacer()
                SetupButton(model: model, name: "ScanArchive")
            }
            HStack(spacing: 10) {
                Text("").frame(width: 24)
                Text(model.cell(grid, 1, 0)).frame(maxWidth: .infinity, alignment: .leading)
                Text("").frame(width: 80)
                Text(model.cell(grid, 3, 0)).frame(width: 60, alignment: .trailing)
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, 18)
            List {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 10) {
                        SetupNSButton(
                            title: "", identifier: "setup.\(grid).\(row)", checkbox: true,
                            isOn: model.cell(grid, 0, row) == "1", enabled: true
                        ) { _ in model.pressCell(grid, 0, row) }
                        .frame(width: 24)
                        SetupCellField(model: model, grid: grid, column: 1, row: row)
                            .frame(maxWidth: .infinity)
                        Button("Choose…") { choose(row) }
                            .frame(width: 80)
                        Text(model.cell(grid, 3, row))
                            .foregroundColor(.secondary)
                            .frame(width: 60, alignment: .trailing)
                    }
                }
            }
            .frame(height: 250)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(model.label("Label8") + ":").fixedSize()
                SetupPopup(model: model, name: "MaxImg", maxWidth: 80)
            }
            SetupToggle(model: model, name: "ShowImageList")
            SetupToggle(model: model, name: "ShowImageLabel")
            SetupButton(model: model, name: "Button1")
            Spacer()
        }
    }

    private var rows: [Int] {
        let count = model.rows(grid)
        return count > 1 ? Array(1..<count) : []
    }

    /// Picks a folder for a row and turns the row on, as the page's folder
    /// button does; the page turns on only a folder that exists.
    private func choose(_ row: Int) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        let current = model.cell(grid, 1, row)
        if !current.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: current, isDirectory: true)
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.setCell(grid, 1, row, url.path)
        if model.cell(grid, 0, row) != "1" {
            model.pressCell(grid, 0, row)
        }
    }
}
