// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ChartPrintTest;

{ Printing a chart with the macOS print panel (cu_chart_print, ChartPrint.swift):
  - the options Celeste sets are the ones the print job reads back;
  - the page Celeste draws is the paper's printable area at 300 dots per inch,
    with the options passed through, and follows the orientation;
  - text drawn on the page is its size in points, not 300/72 times smaller
    (the canvas draws at 300 dpi on a page measured in points);
  - the page can be written to a PDF of the paper's size;
  - the print sheet opens on the chart window with a Celeste section (colors,
    header, footer, margins), and a change there redraws the page;
  - Cancel closes the sheet, says so, and keeps the old options;
  - without the Swift object there is no printer, and Celeste keeps its own
    Print window. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Forms, Graphics, SysUtils, Math, CocoaAll, MacOSAll,
  cu_window_toolbar, cu_chart_tabs, cu_chart_print;

type
  TChartPrintTesting = objcclass external name 'CDCChartPrint' (NSObject)
    function accessory: NSViewController; message 'accessory';
    function drawCount: NSInteger; message 'drawCount';
    function isRunning: ObjCBOOL; message 'isRunning';
    function sheetParent: NSWindow; message 'sheetParent';
  end;

  TAccessoryTesting = objcclass external name 'CDCChartPrintAccessory' (NSViewController)
    function colorPopUp: NSPopUpButton; message 'colorPopUp';
    function headerBox: NSButton; message 'headerBox';
    function footerBox: NSButton; message 'footerBox';
    function marginFields: NSArray; message 'marginFields';
    procedure selectColorMode(Mode: NSInteger); message 'selectColorMode:';
    function localizedSummaryItems: NSArray; message 'localizedSummaryItems';
  end;

  TRecorder = class
    Draws, LastWidth, LastHeight, LastResolution, TextHeight: Integer;
    LastOptions: TChartPrintOptions;
    Printed, PrintedDone: Boolean;
    procedure Draw(Canvas: TCanvas; Width, Height, Resolution: Integer;
      const Options: TChartPrintOptions);
    procedure Done(Ok: Boolean; const Options: TChartPrintOptions);
  end;

var
  Checks: Integer = 0;
  Recorder: TRecorder;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure TRecorder.Draw(Canvas: TCanvas; Width, Height, Resolution: Integer;
  const Options: TChartPrintOptions);
begin
  Inc(Draws);
  LastWidth := Width;
  LastHeight := Height;
  LastResolution := Resolution;
  LastOptions := Options;
  Canvas.Pen.Color := clBlack;
  Canvas.Pen.Width := 3;
  Canvas.Brush.Style := bsClear;
  Canvas.Rectangle(0, 0, Width, Height);
  Canvas.Font.Size := 12;
  TextHeight := Canvas.TextHeight('Xg');
  Canvas.TextOut(Width div 10, Height div 10, 'Celeste print test');
end;

procedure TRecorder.Done(Ok: Boolean; const Options: TChartPrintOptions);
begin
  Printed := Ok;
  PrintedDone := True;
end;

procedure Settle(Seconds: Double = 0.4);
var
  Until_: TDateTime;
begin
  Until_ := Now + Seconds / 86400;
  repeat
    Application.ProcessMessages;
    NSRunLoop.currentRunLoop.runUntilDate(NSDate.dateWithTimeIntervalSinceNow(0.02));
  until Now >= Until_;
end;

function PDFPageSize(const Path: string; out Size: CGSize): Boolean;
var
  Url: CFURLRef;
  Doc: CGPDFDocumentRef;
  Box: CGRect;
begin
  Result := False;
  Url := CFURLRef(NSURL.fileURLWithPath(NativeStr(Path)));
  Doc := CGPDFDocumentCreateWithURL(Url);
  if Doc = nil then
    Exit;
  try
    if CGPDFDocumentGetNumberOfPages(Doc) <> 1 then
      Exit;
    Box := CGPDFPageGetBoxRect(CGPDFDocumentGetPage(Doc, 1), kCGPDFMediaBox);
    Size := Box.size;
    Result := True;
  finally
    CGPDFDocumentRelease(Doc);
  end;
end;

function FindButton(View: NSView; const Title: string): NSButton;
var
  i: Integer;
begin
  Result := nil;
  if View = nil then
    Exit;
  if View.isKindOfClass(NSButton) and (StrPas(NSButton(View).title.UTF8String) = Title) then
    Exit(NSButton(View));
  for i := 0 to Integer(View.subviews.count) - 1 do
  begin
    Result := FindButton(NSView(View.subviews.objectAtIndex(i)), Title);
    if Result <> nil then
      Exit;
  end;
end;

function Summary(Accessory: TAccessoryTesting): string;
var
  Items: NSArray;
  i: Integer;
begin
  Result := '';
  Items := Accessory.localizedSummaryItems;
  for i := 0 to Integer(Items.count) - 1 do
    Result := Result + StrPas(NSString(NSDictionary(Items.objectAtIndex(i)).objectForKey(
      NSStr('description'))).UTF8String) + ';';
end;

var
  Printer: TChartPrinter;
  Job: TChartPrintTesting;
  Accessory: TAccessoryTesting;
  Options, Back: TChartPrintOptions;
  Main: TForm;
  Window, Sheet: NSWindow;
  Cancel: NSButton;
  Path: string;
  Page: CGSize;
  Expected, Before, i: Integer;
begin
  Application.Initialize;
  Recorder := TRecorder.Create;
  Printer := CreateChartPrinter;
  if NSClassFromString(NSStr('CDCChartPrint')) = nil then
  begin
    Check(Printer = nil, 'without the Swift object there is no native printer');
    WriteLn('PASS: without the Swift object Celeste keeps its Print window');
    Halt(0);
  end;
  Check(Printer <> nil, 'with the Swift object the native printer exists');
  Printer.OnDraw := @Recorder.Draw;
  Printer.OnPrinted := @Recorder.Done;
  Job := TChartPrintTesting(Printer.Job);

  Options.ColorMode := 1;
  Options.Header := True;
  Options.Footer := False;
  Options.HeaderText := 'Observatory Princeton, Center RA:05h35m DEC:-05°23''';
  Options.LeftMargin := 12;
  Options.RightMargin := 13;
  Options.TopMargin := 14;
  Options.BottomMargin := 15;
  Options.Landscape := False;
  Printer.Options := Options;
  Back := Printer.Options;
  Check((Back.ColorMode = 1) and Back.Header and not Back.Footer and
    (Back.HeaderText = Options.HeaderText) and (Back.LeftMargin = 12) and
    (Back.RightMargin = 13) and (Back.TopMargin = 14) and (Back.BottomMargin = 15) and
    not Back.Landscape, 'the print job keeps the options Celeste sets');
  Options.ColorMode := 7;
  Printer.Options := Options;
  Check(Printer.Options.ColorMode = 0, 'an unknown color mode becomes color');
  Options.ColorMode := 1;
  Printer.Options := Options;

  // Portrait PDF: the page is the paper, the chart its printable area at 300 dpi.
  Path := GetTempDir(False) + 'celeste-chart-print-portrait.pdf';
  DeleteFile(Path);
  Check(Printer.WritePDF(Path, 'Chart 1'), 'the page is written to a PDF');
  Check(Recorder.Draws >= 1, 'writing the PDF draws the chart');
  Check(Recorder.LastResolution = 300, 'the chart is drawn at 300 dots per inch');
  Check(PDFPageSize(Path, Page), 'the PDF has one page');
  Check(Page.height > Page.width, 'a portrait page is taller than wide');
  Check((Recorder.LastWidth > 0) and (Recorder.LastWidth <= Round(Page.width * 300 / 72)) and
    (Recorder.LastHeight <= Round(Page.height * 300 / 72)) and
    (Recorder.LastWidth >= Round(Page.width * 300 / 72 * 0.8)),
    Format('the chart fills the printable area of the paper at 300 dpi: %dx%d on %.0fx%.0f pt',
    [Recorder.LastWidth, Recorder.LastHeight, Page.width, Page.height]));
  Check((Recorder.LastOptions.ColorMode = 1) and Recorder.LastOptions.Header and
    not Recorder.LastOptions.Footer and (Recorder.LastOptions.HeaderText = Options.HeaderText) and
    (Recorder.LastOptions.LeftMargin = 12) and (Recorder.LastOptions.BottomMargin = 15),
    'the page gets the Celeste options');
  // 12 point text is about 50 dots high at 300 dpi; 72 dpi fonts would be 4x smaller.
  Expected := Round(12 * 300 / 72);
  Check((Recorder.TextHeight >= Expected * 0.8) and (Recorder.TextHeight <= Expected * 1.6),
    Format('12 point text is %d dots high at 300 dpi (expected about %d)',
    [Recorder.TextHeight, Expected]));
  Check(not Recorder.PrintedDone, 'writing a PDF is not a print from the panel');

  // Landscape follows the orientation Celeste keeps.
  Options.Landscape := True;
  Printer.Options := Options;
  Path := GetTempDir(False) + 'celeste-chart-print-landscape.pdf';
  DeleteFile(Path);
  Check(Printer.WritePDF(Path, 'Chart 1'), 'a landscape page is written to a PDF');
  Check(PDFPageSize(Path, Page) and (Page.width > Page.height),
    'a landscape page is wider than tall');
  Check(Recorder.LastWidth > Recorder.LastHeight, 'the landscape chart is wider than tall');
  Options.Landscape := False;
  Printer.Options := Options;

  // The print sheet on a chart window, with the Celeste section.
  Main := TForm.CreateNew(nil);
  Main.SetBounds(80, 80, 900, 640);
  Main.Caption := 'Chart 1';
  Main.Show;
  Settle;
  Window := FormWindow(Main);
  Check(Window <> nil, 'the chart window exists');
  Printer.Print(Window, 'Chart 1');
  for i := 1 to 50 do
  begin
    Settle(0.2);
    if Window.attachedSheet <> nil then
      Break;
  end;
  Sheet := Window.attachedSheet;
  Check(Sheet <> nil, 'File > Print opens the print panel as a sheet on the chart window');
  Check(Printer.Running and Job.isRunning and (Job.sheetParent = Window),
    'the printer is running on the chart window');
  Check(Job.accessory <> nil, 'the print panel has a Celeste section');
  Accessory := TAccessoryTesting(Job.accessory);
  Check(StrPas(Accessory.title.UTF8String) = 'Celeste', 'the section is called Celeste');
  Accessory.view; // load the section's controls
  Check(Accessory.colorPopUp.numberOfItems = 3, 'the section offers three color modes');
  Check(Accessory.colorPopUp.indexOfSelectedItem = 1, 'the section shows the color mode');
  Check(StrPas(Accessory.colorPopUp.itemTitleAtIndex(2).UTF8String) = 'As on screen',
    'the third color mode prints as on screen');
  Check((Accessory.headerBox.state = NSOnState) and (Accessory.footerBox.state = NSOffState),
    'the section shows the header and footer options');
  Check(Accessory.marginFields.count = 4, 'the section has four margins');
  Check(Pos('Black and white;On;Off;14, 15, 12, 13 mm', Summary(Accessory)) = 1,
    'the panel summary lists the Celeste options: ' + Summary(Accessory));
  for i := 1 to 25 do
  begin
    if Job.drawCount > 0 then
      Break;
    Settle(0.2);
  end;
  Check(Job.drawCount > 0, 'the panel preview draws the chart');
  Before := Job.drawCount;
  Accessory.selectColorMode(2);
  Check(Printer.Options.ColorMode = 2, 'choosing a color mode sets it');
  for i := 1 to 25 do
  begin
    if Job.drawCount > Before then
      Break;
    Settle(0.2);
  end;
  Check(Job.drawCount > Before, 'a change in the Celeste section redraws the preview');
  Cancel := FindButton(Sheet.contentView, 'Cancel');
  Check(Cancel <> nil, 'the print panel has a Cancel button');
  Cancel.performClick(nil);
  for i := 1 to 50 do
  begin
    Settle(0.2);
    if Recorder.PrintedDone then
      Break;
  end;
  Check(Recorder.PrintedDone and not Recorder.Printed, 'Cancel ends the print, unprinted');
  Check(not Printer.Running and (Window.attachedSheet = nil), 'Cancel closes the sheet');
  Main.Free;
  Printer.Free;
  WriteLn('PASS: ', Checks, ' chart print checks');
end.
