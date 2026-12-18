// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Printing a chart with the macOS print panel. The panel's preview, printer,
// paper, orientation, copies and PDF menu are the system's; a Celeste section
// in the panel holds the chart's own options. The page view asks Celeste to
// draw the chart each time the panel needs the page, so the preview follows
// the paper, the orientation and the Celeste options.

import AppKit

/// Celeste draws the chart and hears when a print or Page Setup sheet ends.
@objc(CDCChartPrintSource)
public protocol ChartPrintSource: NSObjectProtocol {
    /// Draw the chart into the current graphics context, which is flipped and
    /// scaled so that one unit is one dot at `resolution` dots per inch. The
    /// area is the page's printable area, `width` by `height` dots; the margins
    /// (millimetres) and the header and footer go inside it.
    @objc(drawChartWidth:height:resolution:colorMode:header:footer:title:left:right:top:bottom:)
    func drawChart(
        width: Int, height: Int, resolution: Int, colorMode: Int, header: Bool, footer: Bool,
        title: String, left: Int, right: Int, top: Int, bottom: Int)

    /// The print sheet ended; `printed` is false when it was cancelled.
    @objc(printFinished:)
    func printFinished(_ printed: Bool)

    /// The Page Setup sheet ended; `accepted` is false when it was cancelled.
    @objc(pageSetupFinished:)
    func pageSetupFinished(_ accepted: Bool)
}

/// One chart's print job and its options. Celeste sets the options from its
/// settings before the sheet opens and reads them back when it ends.
@objc(CDCChartPrint)
public final class ChartPrint: NSObject {
    /// Dots per inch the chart is drawn at.
    @objc public static let resolution = 300

    /// Colors: 0 color, 1 black and white, 2 as on screen.
    @objc public dynamic var colorMode = 0
    @objc public dynamic var printsHeader = true
    @objc public dynamic var printsFooter = true
    /// The header text: the observatory, the chart center and the object found.
    @objc public dynamic var headerText = ""
    /// Margins inside the printable area, in millimetres.
    @objc public dynamic var leftMargin = 15
    @objc public dynamic var rightMargin = 15
    @objc public dynamic var topMargin = 10
    @objc public dynamic var bottomMargin = 5
    /// The page orientation, kept with Celeste's settings between launches.
    @objc public var landscape = false

    /// The job whose print sheet is shown, for tests.
    @objc public private(set) static weak var current: ChartPrint?
    /// The sheet being shown, for tests.
    @objc public private(set) var isRunning = false
    /// The Celeste section of the last print panel, for tests.
    @objc public private(set) var accessory: ChartPrintAccessory?
    /// How many times the page was drawn, for tests.
    @objc public private(set) var drawCount = 0

    private let source: ChartPrintSource
    private var operation: NSPrintOperation?

    private init(source: ChartPrintSource) {
        self.source = source
    }

    @objc public static func make(source: ChartPrintSource) -> ChartPrint {
        ChartPrint(source: source)
    }

    /// The app's print settings with the page laid out for a whole-page view:
    /// no AppKit margins (the view leaves the unprintable edge empty) and the
    /// orientation Celeste keeps.
    private func makePrintInfo() -> NSPrintInfo {
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        info.orientation = landscape ? .landscape : .portrait
        info.leftMargin = 0
        info.rightMargin = 0
        info.topMargin = 0
        info.bottomMargin = 0
        info.horizontalPagination = .clip
        info.verticalPagination = .clip
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        // A PDF saved from the panel is not where the next print goes.
        info.jobDisposition = .spool
        info.dictionary().removeObject(forKey: NSPrintInfo.AttributeKey.jobSavingURL)
        return info
    }

    private func makeOperation(info: NSPrintInfo, jobTitle: String) -> NSPrintOperation {
        let view = ChartPrintView(job: self, info: info)
        let operation = NSPrintOperation(view: view, printInfo: info)
        operation.jobTitle = jobTitle
        operation.canSpawnSeparateThread = false
        return operation
    }

    /// Show the print panel as a sheet on `window`, or as a modal panel
    /// without one. `printFinished:` follows either way.
    @objc(runIn:jobTitle:)
    public func run(in window: NSWindow?, jobTitle: String) {
        guard !isRunning else { return }
        let operation = makeOperation(info: makePrintInfo(), jobTitle: jobTitle)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        let panel = operation.printPanel
        panel.options = [.showsCopies, .showsPaperSize, .showsOrientation, .showsPreview]
        let accessory = ChartPrintAccessory(job: self)
        panel.addAccessoryController(accessory)
        self.accessory = accessory
        self.operation = operation
        isRunning = true
        sheetParent = window
        ChartPrint.current = self
        if let window = window {
            operation.runModal(
                for: window, delegate: self,
                didRun: #selector(printOperationDidRun(_:success:contextInfo:)), contextInfo: nil)
        } else {
            let printed = operation.run()
            finish(operation, printed: printed)
        }
    }

    @objc private func printOperationDidRun(
        _ operation: NSPrintOperation, success: Bool, contextInfo: UnsafeMutableRawPointer?
    ) {
        finish(operation, printed: success)
    }

    private func finish(_ operation: NSPrintOperation, printed: Bool) {
        if printed {
            // Keep the printer, paper and orientation for the next print.
            NSPrintInfo.shared = operation.printInfo
            landscape = operation.printInfo.orientation == .landscape
        }
        self.operation = nil
        sheetParent = nil
        if ChartPrint.current === self { ChartPrint.current = nil }
        isRunning = false
        source.printFinished(printed)
    }

    /// The window the print sheet is attached to, for tests.
    @objc public private(set) weak var sheetParent: NSWindow?

    /// Write the chart to a PDF file at `path` without a panel, for tests and
    /// for checking the page Celeste draws. True when the file was written.
    @objc(writePDFTo:jobTitle:)
    public func writePDF(to path: String, jobTitle: String) -> Bool {
        let info = makePrintInfo()
        info.jobDisposition = .save
        info.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = URL(fileURLWithPath: path)
        let operation = makeOperation(info: info, jobTitle: jobTitle)
        operation.showsPrintPanel = false
        operation.showsProgressPanel = false
        return operation.run() && FileManager.default.fileExists(atPath: path)
    }

    /// Show Page Setup as a sheet on `window` (or modal without one), then
    /// `pageSetupFinished:`. Its paper and orientation are the next print's.
    @objc(pageSetupIn:)
    public func pageSetup(in window: NSWindow?) {
        let info = makePrintInfo()
        let layout = NSPageLayout()
        if let window = window {
            layout.beginSheet(
                with: info, modalFor: window, delegate: self,
                didEnd: #selector(pageLayoutDidEnd(_:returnCode:contextInfo:)),
                contextInfo: Unmanaged.passRetained(info).toOpaque())
        } else {
            let accepted = layout.runModal(with: info) == NSApplication.ModalResponse.OK.rawValue
            finishPageSetup(info, accepted: accepted)
        }
    }

    @objc private func pageLayoutDidEnd(
        _ layout: NSPageLayout, returnCode: Int, contextInfo: UnsafeMutableRawPointer?
    ) {
        guard let contextInfo = contextInfo else { return }
        let info = Unmanaged<NSPrintInfo>.fromOpaque(contextInfo).takeRetainedValue()
        finishPageSetup(info, accepted: returnCode == NSApplication.ModalResponse.OK.rawValue)
    }

    private func finishPageSetup(_ info: NSPrintInfo, accepted: Bool) {
        if accepted {
            NSPrintInfo.shared = info
            landscape = info.orientation == .landscape
        }
        source.pageSetupFinished(accepted)
    }

    /// Draw the page's chart in `area` (flipped page coordinates, points).
    fileprivate func drawChart(in area: NSRect) {
        guard area.width > 1, area.height > 1, let context = NSGraphicsContext.current
        else { return }
        let resolution = ChartPrint.resolution
        let scale = 72 / CGFloat(resolution)
        context.saveGraphicsState()
        defer { context.restoreGraphicsState() }
        NSBezierPath(rect: area).addClip()
        let cg = context.cgContext
        cg.translateBy(x: area.minX, y: area.minY)
        cg.scaleBy(x: scale, y: scale)
        drawCount += 1
        source.drawChart(
            width: Int((area.width / scale).rounded(.down)),
            height: Int((area.height / scale).rounded(.down)), resolution: resolution,
            colorMode: colorMode, header: printsHeader, footer: printsFooter, title: headerText,
            left: leftMargin, right: rightMargin, top: topMargin, bottom: bottomMargin)
    }
}

/// One page as big as the paper. The chart goes in the paper's printable
/// area, so the preview shows the paper's unprintable edge as the printer will.
final class ChartPrintView: NSView {
    private unowned let job: ChartPrint
    private let info: NSPrintInfo

    init(job: ChartPrint, info: NSPrintInfo) {
        self.job = job
        self.info = info
        super.init(frame: NSRect(origin: .zero, size: info.paperSize))
    }

    required init?(coder: NSCoder) {
        nil
    }

    override var isFlipped: Bool { true }

    private var currentInfo: NSPrintInfo {
        NSPrintOperation.current?.printInfo ?? info
    }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        // The panel paginates again after a paper or orientation change.
        setFrameSize(currentInfo.paperSize)
        range.pointee = NSRange(location: 1, length: 1)
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect {
        bounds
    }

    override func draw(_ dirtyRect: NSRect) {
        let info = currentInfo
        let paper = info.paperSize
        var printable = info.imageablePageBounds
        if printable.isEmpty || printable.width > paper.width || printable.height > paper.height {
            printable = NSRect(origin: .zero, size: paper)
        }
        // imageablePageBounds has its origin at the bottom left of the paper.
        let area = NSRect(
            x: printable.minX, y: paper.height - printable.maxY,
            width: printable.width, height: printable.height)
        job.drawChart(in: area)
    }
}

/// The Celeste section of the print panel: colors, header, footer and margins.
/// A change redraws the preview.
@objc(CDCChartPrintAccessory)
public final class ChartPrintAccessory: NSViewController, NSPrintPanelAccessorizing {
    @objc public let job: ChartPrint

    @objc public let colorPopUp = NSPopUpButton(frame: .zero, pullsDown: false)
    @objc public let headerBox = NSButton(
        checkboxWithTitle: "Print header", target: nil, action: nil)
    @objc public let headerField = NSTextField(string: "")
    @objc public let footerBox = NSButton(
        checkboxWithTitle: "Print footer", target: nil, action: nil)
    @objc public private(set) var marginFields: [NSTextField] = []

    static let colorTitles = ["Color", "Black and white", "As on screen"]
    static let marginTitles = ["Top", "Bottom", "Left", "Right"]

    init(job: ChartPrint) {
        self.job = job
        super.init(nibName: nil, bundle: nil)
        title = "Celeste"
    }

    required init?(coder: NSCoder) {
        nil
    }

    private var margins: [Int] {
        get { [job.topMargin, job.bottomMargin, job.leftMargin, job.rightMargin] }
        set {
            job.topMargin = newValue[0]
            job.bottomMargin = newValue[1]
            job.leftMargin = newValue[2]
            job.rightMargin = newValue[3]
        }
    }

    override public func loadView() {
        colorPopUp.addItems(withTitles: ChartPrintAccessory.colorTitles)
        colorPopUp.selectItem(at: max(0, min(job.colorMode, 2)))
        colorPopUp.target = self
        colorPopUp.action = #selector(colorChanged(_:))
        colorPopUp.setAccessibilityIdentifier("print.colors")

        headerBox.state = job.printsHeader ? .on : .off
        headerBox.target = self
        headerBox.action = #selector(headerChanged(_:))
        headerBox.setAccessibilityIdentifier("print.header")
        headerField.stringValue = job.headerText
        headerField.placeholderString = "Header text"
        headerField.isEnabled = job.printsHeader
        headerField.target = self
        headerField.action = #selector(headerTextChanged(_:))
        headerField.setAccessibilityIdentifier("print.headerText")
        headerField.widthAnchor.constraint(equalToConstant: 300).isActive = true

        footerBox.state = job.printsFooter ? .on : .off
        footerBox.target = self
        footerBox.action = #selector(footerChanged(_:))
        footerBox.setAccessibilityIdentifier("print.footer")

        let formatter = NumberFormatter()
        formatter.allowsFloats = false
        formatter.minimum = 0
        formatter.maximum = 100
        let values = margins
        var marginRow: [NSView] = []
        for (index, name) in ChartPrintAccessory.marginTitles.enumerated() {
            let field = NSTextField(string: String(values[index]))
            field.formatter = formatter
            field.alignment = .right
            field.target = self
            field.action = #selector(marginChanged(_:))
            field.tag = index
            field.setAccessibilityIdentifier("print.margin.\(name.lowercased())")
            field.setAccessibilityLabel("\(name) margin")
            field.widthAnchor.constraint(equalToConstant: 44).isActive = true
            marginFields.append(field)
            marginRow.append(NSTextField(labelWithString: name))
            marginRow.append(field)
        }
        let marginStack = NSStackView(views: marginRow)
        marginStack.spacing = 6
        let marginNote = NSTextField(
            labelWithString: "In millimeters, inside the printable area.")
        marginNote.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        marginNote.textColor = .secondaryLabelColor

        let grid = NSGridView(views: [
            [NSTextField(labelWithString: "Colors:"), colorPopUp],
            [NSTextField(labelWithString: "Page:"), headerBox],
            [NSGridCell.emptyContentView, headerField],
            [NSGridCell.emptyContentView, footerBox],
            [NSTextField(labelWithString: "Margins:"), marginStack],
            [NSGridCell.emptyContentView, marginNote],
        ])
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline
        grid.rowSpacing = 8
        grid.columnSpacing = 8
        grid.translatesAutoresizingMaskIntoConstraints = false

        let container = NSView()
        container.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
            grid.trailingAnchor.constraint(
                lessThanOrEqualTo: container.trailingAnchor, constant: -20),
            grid.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            grid.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16),
        ])
        // The print panel lays the section out by its frame, not its constraints.
        container.layoutSubtreeIfNeeded()
        container.setFrameSize(container.fittingSize)
        preferredContentSize = container.fittingSize
        view = container
    }

    @objc private func colorChanged(_ sender: NSPopUpButton) {
        job.colorMode = max(0, sender.indexOfSelectedItem)
    }

    @objc private func headerChanged(_ sender: NSButton) {
        job.printsHeader = sender.state == .on
        headerField.isEnabled = job.printsHeader
    }

    @objc private func headerTextChanged(_ sender: NSTextField) {
        job.headerText = sender.stringValue
    }

    @objc private func footerChanged(_ sender: NSButton) {
        job.printsFooter = sender.state == .on
    }

    @objc private func marginChanged(_ sender: NSTextField) {
        var values = margins
        guard values.indices.contains(sender.tag) else { return }
        values[sender.tag] = max(0, min(sender.integerValue, 100))
        margins = values
        sender.integerValue = values[sender.tag]
    }

    /// Choose a color mode as the pop-up does, for tests.
    @objc public func selectColorMode(_ mode: Int) {
        colorPopUp.selectItem(at: mode)
        colorChanged(colorPopUp)
    }

    public func keyPathsForValuesAffectingPreview() -> Set<String> {
        [
            "job.colorMode", "job.printsHeader", "job.printsFooter", "job.headerText",
            "job.leftMargin", "job.rightMargin", "job.topMargin", "job.bottomMargin",
        ]
    }

    public func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
        let colors = ChartPrintAccessory.colorTitles[max(0, min(job.colorMode, 2))]
        let onOff = { (value: Bool) in value ? "On" : "Off" }
        let margins =
            "\(job.topMargin), \(job.bottomMargin), \(job.leftMargin), "
            + "\(job.rightMargin) mm (top, bottom, left, right)"
        return [
            [.itemName: "Colors", .itemDescription: colors],
            [.itemName: "Header", .itemDescription: onOff(job.printsHeader)],
            [.itemName: "Footer", .itemDescription: onOff(job.printsFooter)],
            [.itemName: "Margins", .itemDescription: margins],
        ]
    }
}
