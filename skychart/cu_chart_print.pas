// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_chart_print;

{ Printing a chart with the macOS print panel (ChartPrint.swift).

  File > Print opens the system print panel as a sheet on the chart window.
  The panel has the system's printer, paper, orientation, copies, preview and
  PDF menu, and a Celeste section for the chart's own options: colors, header,
  footer and margins. Each time the panel needs the page, the Swift page view
  asks Celeste to draw the chart on a canvas over the current graphics context,
  so the preview follows the paper, the orientation and the options.
  File > Page Setup shows the system Page Setup sheet.

  Without the Swift object (native tools that reuse these units) there is no
  printer here, and Celeste keeps its own Print window. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Graphics {$ifdef LCLCocoa}, CocoaAll{$endif};

type
  { The options of the Celeste section. ColorMode: 0 color, 1 black and white,
    2 as on screen. Margins in millimetres inside the printable area. }
  TChartPrintOptions = record
    ColorMode: Integer;
    Header, Footer: Boolean;
    HeaderText: string;
    LeftMargin, RightMargin, TopMargin, BottomMargin: Integer;
    Landscape: Boolean;
  end;

  { Draw the chart on Canvas, whose printable area is Width by Height dots at
    Resolution dots per inch, with its origin at the area's top left. }
  TChartPrintDrawEvent = procedure(Canvas: TCanvas; Width, Height, Resolution: Integer;
    const Options: TChartPrintOptions) of object;
  { A print or Page Setup sheet ended; Done is false when it was cancelled. }
  TChartPrintDoneEvent = procedure(Done: Boolean; const Options: TChartPrintOptions) of object;

{$ifdef LCLCocoa}
type
  TChartPrinter = class
  private
    FJob: NSObject;
    FTarget: NSObject;
    FOnDraw: TChartPrintDrawEvent;
    FOnPrinted: TChartPrintDoneEvent;
    FOnPageSetup: TChartPrintDoneEvent;
    function GetOptions: TChartPrintOptions;
    procedure SetOptions(const Value: TChartPrintOptions);
    function GetRunning: Boolean;
  public
    destructor Destroy; override;
    { Show the print panel as a sheet on Window (modal without one). }
    procedure Print(Window: NSWindow; const JobTitle: string);
    { Show Page Setup as a sheet on Window (modal without one). }
    procedure PageSetup(Window: NSWindow);
    { Write the page to a PDF file without a panel. }
    function WritePDF(const Path, JobTitle: string): Boolean;
    property Options: TChartPrintOptions read GetOptions write SetOptions;
    property Running: Boolean read GetRunning;
    property OnDraw: TChartPrintDrawEvent read FOnDraw write FOnDraw;
    property OnPrinted: TChartPrintDoneEvent read FOnPrinted write FOnPrinted;
    property OnPageSetup: TChartPrintDoneEvent read FOnPageSetup write FOnPageSetup;
    { The CDCChartPrint, for tests. }
    property Job: NSObject read FJob;
  end;

{ The printer, or nil without the Swift object. }
function CreateChartPrinter: TChartPrinter;
{$endif}

implementation

{$ifdef LCLCocoa}
uses
  LCLType, CocoaGDIObjects, cu_window_toolbar;

type
  TCelesteChartPrintSource = objcprotocol external name 'CDCChartPrintSource'
    (NSObjectProtocol)
    procedure drawChartWidth_height_resolution_colorMode_header_footer_title_left_right_top_bottom(
      Width, Height, Resolution, ColorMode: NSInteger; Header, Footer: ObjCBOOL;
      Title: NSString; ALeft, ARight, ATop, ABottom: NSInteger);
      message 'drawChartWidth:height:resolution:colorMode:header:footer:title:left:right:top:bottom:';
    procedure printFinished(Printed: ObjCBOOL); message 'printFinished:';
    procedure pageSetupFinished(Accepted: ObjCBOOL); message 'pageSetupFinished:';
  end;

  TCelesteChartPrint = objcclass external name 'CDCChartPrint' (NSObject)
    class function makeWithSource(Source: TCelesteChartPrintSource): TCelesteChartPrint;
      message 'makeWithSource:';
    function colorMode: NSInteger; message 'colorMode';
    procedure setColorMode(AValue: NSInteger); message 'setColorMode:';
    function printsHeader: ObjCBOOL; message 'printsHeader';
    procedure setPrintsHeader(AValue: ObjCBOOL); message 'setPrintsHeader:';
    function printsFooter: ObjCBOOL; message 'printsFooter';
    procedure setPrintsFooter(AValue: ObjCBOOL); message 'setPrintsFooter:';
    function headerText: NSString; message 'headerText';
    procedure setHeaderText(AValue: NSString); message 'setHeaderText:';
    function leftMargin: NSInteger; message 'leftMargin';
    procedure setLeftMargin(AValue: NSInteger); message 'setLeftMargin:';
    function rightMargin: NSInteger; message 'rightMargin';
    procedure setRightMargin(AValue: NSInteger); message 'setRightMargin:';
    function topMargin: NSInteger; message 'topMargin';
    procedure setTopMargin(AValue: NSInteger); message 'setTopMargin:';
    function bottomMargin: NSInteger; message 'bottomMargin';
    procedure setBottomMargin(AValue: NSInteger); message 'setBottomMargin:';
    function landscape: ObjCBOOL; message 'landscape';
    procedure setLandscape(AValue: ObjCBOOL); message 'setLandscape:';
    function isRunning: ObjCBOOL; message 'isRunning';
    procedure runIn_jobTitle(Window: NSWindow; Title: NSString); message 'runIn:jobTitle:';
    function writePDFTo_jobTitle(Path, Title: NSString): ObjCBOOL; message 'writePDFTo:jobTitle:';
    procedure pageSetupIn(Window: NSWindow); message 'pageSetupIn:';
  end;
  TCelesteChartPrintClass = class of TCelesteChartPrint;

  TChartPrintTarget = objcclass(NSObject, TCelesteChartPrintSource)
  public
    Owner: TChartPrinter;
    procedure drawChartWidth_height_resolution_colorMode_header_footer_title_left_right_top_bottom(
      Width, Height, Resolution, ColorMode: NSInteger; Header, Footer: ObjCBOOL;
      Title: NSString; ALeft, ARight, ATop, ABottom: NSInteger);
    procedure printFinished(Printed: ObjCBOOL);
    procedure pageSetupFinished(Accepted: ObjCBOOL);
  end;

function UTF8Of(S: NSString): string;
begin
  if S = nil then
    Result := ''
  else
    Result := StrPas(S.UTF8String);
end;

procedure TChartPrintTarget.drawChartWidth_height_resolution_colorMode_header_footer_title_left_right_top_bottom(
  Width, Height, Resolution, ColorMode: NSInteger; Header, Footer: ObjCBOOL;
  Title: NSString; ALeft, ARight, ATop, ABottom: NSInteger);
var
  Options: TChartPrintOptions;
  Context: TCocoaContext;
  Canvas: TCanvas;
begin
  if (Owner = nil) or not Assigned(Owner.OnDraw) or (Width <= 0) or (Height <= 0) then
    Exit;
  Options := Owner.Options;
  Options.ColorMode := ColorMode;
  Options.Header := Header;
  Options.Footer := Footer;
  Options.HeaderText := UTF8Of(Title);
  Options.LeftMargin := ALeft;
  Options.RightMargin := ARight;
  Options.TopMargin := ATop;
  Options.BottomMargin := ABottom;
  // An exception must not unwind through the print panel's Objective-C frames.
  try
    Context := TCocoaContext.Create(NSGraphicsContext.currentContext);
    Canvas := TCanvas.Create;
    try
      Context.InitDraw(Width, Height);
      Canvas.Handle := HDC(Context);
      // Font sizes are in points at the page's resolution, as on a printer.
      Canvas.Font.PixelsPerInch := Resolution;
      Owner.OnDraw(Canvas, Width, Height, Resolution, Options);
    finally
      Canvas.Handle := 0;
      Canvas.Free;
      Context.Free;
    end;
  except
    on E: Exception do
      WriteLn(StdErr, 'Chart print: ', E.Message);
  end;
end;

procedure TChartPrintTarget.printFinished(Printed: ObjCBOOL);
begin
  if (Owner <> nil) and Assigned(Owner.OnPrinted) then
    Owner.OnPrinted(Printed, Owner.Options);
end;

procedure TChartPrintTarget.pageSetupFinished(Accepted: ObjCBOOL);
begin
  if (Owner <> nil) and Assigned(Owner.OnPageSetup) then
    Owner.OnPageSetup(Accepted, Owner.Options);
end;

function CreateChartPrinter: TChartPrinter;
var
  JobClass: TCelesteChartPrintClass;
  Target: TChartPrintTarget;
begin
  Result := nil;
  // Native tools reuse these units without linking the Swift object.
  JobClass := TCelesteChartPrintClass(NSClassFromString(NativeStr('CDCChartPrint')));
  if JobClass = nil then
    Exit;
  Result := TChartPrinter.Create;
  Target := TChartPrintTarget.alloc.init;
  Target.Owner := Result;
  Result.FTarget := Target;
  Result.FJob := JobClass.makeWithSource(TCelesteChartPrintSource(Target));
  Result.FJob.retain;
end;

destructor TChartPrinter.Destroy;
begin
  if FTarget <> nil then
  begin
    TChartPrintTarget(FTarget).Owner := nil;
    FTarget.release;
  end;
  if FJob <> nil then
    FJob.release;
  inherited Destroy;
end;

function TChartPrinter.GetOptions: TChartPrintOptions;
var
  PrintJob: TCelesteChartPrint;
begin
  PrintJob := TCelesteChartPrint(FJob);
  Result.ColorMode := PrintJob.colorMode;
  Result.Header := PrintJob.printsHeader;
  Result.Footer := PrintJob.printsFooter;
  Result.HeaderText := UTF8Of(PrintJob.headerText);
  Result.LeftMargin := PrintJob.leftMargin;
  Result.RightMargin := PrintJob.rightMargin;
  Result.TopMargin := PrintJob.topMargin;
  Result.BottomMargin := PrintJob.bottomMargin;
  Result.Landscape := PrintJob.landscape;
end;

procedure TChartPrinter.SetOptions(const Value: TChartPrintOptions);
var
  PrintJob: TCelesteChartPrint;
begin
  PrintJob := TCelesteChartPrint(FJob);
  if (Value.ColorMode >= 0) and (Value.ColorMode <= 2) then
    PrintJob.setColorMode(Value.ColorMode)
  else
    PrintJob.setColorMode(0);
  PrintJob.setPrintsHeader(Value.Header);
  PrintJob.setPrintsFooter(Value.Footer);
  PrintJob.setHeaderText(NativeStr(Value.HeaderText));
  PrintJob.setLeftMargin(Value.LeftMargin);
  PrintJob.setRightMargin(Value.RightMargin);
  PrintJob.setTopMargin(Value.TopMargin);
  PrintJob.setBottomMargin(Value.BottomMargin);
  PrintJob.setLandscape(Value.Landscape);
end;

function TChartPrinter.GetRunning: Boolean;
begin
  Result := TCelesteChartPrint(FJob).isRunning;
end;

procedure TChartPrinter.Print(Window: NSWindow; const JobTitle: string);
begin
  TCelesteChartPrint(FJob).runIn_jobTitle(Window, NativeStr(JobTitle));
end;

procedure TChartPrinter.PageSetup(Window: NSWindow);
begin
  TCelesteChartPrint(FJob).pageSetupIn(Window);
end;

function TChartPrinter.WritePDF(const Path, JobTitle: string): Boolean;
begin
  Result := TCelesteChartPrint(FJob).writePDFTo_jobTitle(NativeStr(Path), NativeStr(JobTitle));
end;
{$endif}

end.
