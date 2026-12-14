// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program CloseKeyTest;

{ Command-W is Close Chart's shortcut on macOS, and the main menu takes it
  from whichever window is in front. With Settings in front the key closed
  the current chart. cu_close_key lets Close Chart act only when a chart
  window is in front:
  - a chart window in front, or no window in front: the chart closes;
  - Settings (a window Lazarus does not own) in front: Settings closes and
    the chart stays;
  - another Lazarus window in front: that window closes;
  - a window without a close button in front: nothing closes. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Forms, SysUtils, CocoaAll, cu_chart_tabs, cu_close_key;

type
  TCharts = class
    function IsChart(Form: TCustomForm): Boolean;
  end;

var
  Checks: Integer = 0;
  Charts: TCharts;
  Chart, Other: TForm;
  Settings, Fixed: NSWindow;

function TCharts.IsChart(Form: TCustomForm): Boolean;
begin
  Result := Form = Chart;
end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

function BareWindow(Mask: NSUInteger; const Title: string): NSWindow;
begin
  Result := NSWindow.alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeRect(100, 100, 300, 200), Mask, NSBackingStoreBuffered, False);
  Result.setReleasedWhenClosed(False);
  Result.setTitle(NSString.stringWithUTF8String(PChar(Title)));
  Result.orderFront(nil);
end;

procedure Settle;
var
  i: Integer;
begin
  for i := 1 to 5 do
  begin
    Application.ProcessMessages;
    Sleep(20);
  end;
end;

begin
  Check(CloseTarget(False, False, False) = ctChart, 'no front window closes the chart');
  Check(CloseTarget(True, True, True) = ctChart, 'a chart in front closes the chart');
  Check(CloseTarget(True, True, False) = ctChart, 'a chart in front closes the chart, close button or not');
  Check(CloseTarget(True, False, True) = ctWindow, 'another window in front closes that window');
  Check(CloseTarget(True, False, False) = ctNone, 'a window without a close button closes nothing');

  Application.Initialize;
  Charts := TCharts.Create;
  Chart := TForm.CreateNew(nil);
  Chart.Caption := 'Chart';
  Chart.SetBounds(50, 50, 400, 300);
  Chart.Show;
  Other := TForm.CreateNew(nil);
  Other.Caption := 'Other';
  Other.SetBounds(80, 80, 300, 200);
  Other.Show;
  Settings := BareWindow(NSTitledWindowMask or NSClosableWindowMask, 'Settings');
  Fixed := BareWindow(NSTitledWindowMask, 'Fixed');
  Settle;

  Check(FormOfWindow(FormWindow(Chart)) = Chart, 'the chart window maps to its form');
  Check(FormOfWindow(Settings) = nil, 'Settings has no Lazarus form');
  Check(FormOfWindow(nil) = nil, 'no window has no form');

  Check(not CloseWindowInstead(nil, @Charts.IsChart), 'no front window: Close Chart goes ahead');
  Check(not CloseWindowInstead(FormWindow(Chart), @Charts.IsChart),
    'chart in front: Close Chart goes ahead');
  Settle;
  Check(Chart.Visible, 'chart in front: the check itself closes nothing');

  Check(CloseWindowInstead(Settings, @Charts.IsChart), 'Settings in front: Close Chart stops');
  Settle;
  Check(not Settings.isVisible, 'Settings in front: Settings closes');
  Check(Chart.Visible, 'Settings in front: the chart stays');

  Check(CloseWindowInstead(FormWindow(Other), @Charts.IsChart),
    'another Lazarus window in front: Close Chart stops');
  Settle;
  Check(not Other.Visible, 'another Lazarus window in front: that window closes');
  Check(Chart.Visible, 'another Lazarus window in front: the chart stays');

  Check(CloseWindowInstead(Fixed, @Charts.IsChart), 'window without a close button: Close Chart stops');
  Settle;
  Check(Fixed.isVisible, 'window without a close button: it stays open');
  Check(Chart.Visible, 'window without a close button: the chart stays');

  // Last, as it closes the chart window.
  Check(CloseWindowInstead(FormWindow(Chart), nil),
    'without a chart test every window counts as not a chart');

  Fixed.close;
  Fixed.release;
  Settings.release;
  Other.Free;
  Chart.Free;
  Charts.Free;
  WriteLn('PASS: ', Checks, ' close key checks');
end.
