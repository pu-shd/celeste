// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ChartTabsTest;

{ Charts use macOS window tabs (cu_chart_tabs, ChartTabs.swift):
  - two Lazarus forms adopted as chart windows share one system tab group;
  - the tab bar's + button (newWindowForTab:) asks Celeste for a new chart,
    but only from a chart window;
  - selecting a chart window shows its tab;
  - the hidden main window takes a tab's whole frame, so the saved window
    size does not shrink by the tab bar's height at every launch;
  - a chart window leaves its tab group before Lazarus frees it, because
    freeing a tabbed form resizes its scroll view after its scroll bars
    are gone (an access violation when Celeste quit after closing a chart);
  - without the Swift object every call does nothing. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Forms, SysUtils, CocoaAll, cu_chart_tabs;

type
  TRequests = class
    Count: Integer;
    procedure NewTab;
  end;

var
  Checks: Integer = 0;
  Requests: TRequests;
  First, Second, Third, Other: TForm;

procedure TRequests.NewTab;
begin
  Inc(Count);
end;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

function MakeForm(const Title: string): TForm;
begin
  Result := TForm.CreateNew(nil);
  Result.Caption := Title;
  Result.SetBounds(100, 100, 480, 320);
  Result.Show;
  Application.ProcessMessages;
end;

procedure Settle;
var
  i: Integer;
begin
  for i := 1 to 20 do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
end;

function SameFrame(A, B: NSWindow): Boolean;
begin
  Result := (A.frame.origin.x = B.frame.origin.x) and (A.frame.origin.y = B.frame.origin.y) and
    (A.frame.size.width = B.frame.size.width) and (A.frame.size.height = B.frame.size.height);
end;

function SelectedWindow(Window: NSWindow): NSObject;
var
  Group: NSObject;
begin
  Result := nil;
  Group := NSObject(Window.performSelector(objcselector('tabGroup')));
  if Group <> nil then
    Result := NSObject(Group.performSelector(objcselector('selectedWindow')));
end;

begin
  Application.Initialize;
  Requests := TRequests.Create;
  SetChartTabRequest(@Requests.NewTab);
  First := MakeForm('Chart_1');
  Second := MakeForm('Chart_2');
  Other := MakeForm('Settings');
  Check(FormWindow(First) <> nil, 'a shown form has a window');
  if not ChartTabsAvailable then
  begin
    AdoptChartWindow(First, nil);
    AdoptChartWindow(Second, First);
    SelectChartWindow(First);
    Check(ChartTabCount(First) = 1, 'without Swift a chart window stays alone');
    Check(Requests.Count = 0, 'without Swift nothing asks for a tab');
    WriteLn('PASS: without the Swift object chart windows stay untabbed');
    Halt(0);
  end;

  AdoptChartWindow(First, nil);
  AdoptChartWindow(Second, First);
  Settle;
  Check(ChartTabCount(First) = 2, 'the first chart window has two tabs');
  Check(ChartTabCount(Second) = 2, 'the second chart window is in the same group');
  Check(ChartTabCount(Other) = 1, 'another window is not a chart tab');
  Check(NSString(FormWindow(First).performSelector(objcselector('tabbingIdentifier'))).isEqualToString(
    NSSTR('io.github.pu-shd.celeste.chart')), 'chart windows share the chart identifier');

  Check(FormWindow(Second).respondsToSelector(objcselector('newWindowForTab:')),
    'chart windows answer the + button');
  FormWindow(Second).performSelector_withObject(objcselector('newWindowForTab:'), nil);
  Check(Requests.Count = 1, 'the + button asks for one new chart');
  FormWindow(Other).performSelector_withObject(objcselector('newWindowForTab:'), nil);
  Check(Requests.Count = 1, 'a window that is not a chart tab asks for nothing');

  SelectChartWindow(First);
  Settle;
  Check(SelectedWindow(FormWindow(First)) = FormWindow(First), 'selecting the first chart shows its tab');
  SelectChartWindow(Second);
  Settle;
  Check(SelectedWindow(FormWindow(First)) = FormWindow(Second), 'selecting the second chart shows its tab');

  // LCL bounds exclude the tab bar, so copying them would lose its height.
  MatchWindowFrame(Other, Second);
  Settle;
  Check(SameFrame(FormWindow(Other), FormWindow(Second)), 'a matched window takes the tab''s whole frame');
  Check(Other.Height >= Second.Height, 'the untabbed window keeps the tab bar''s height as content');

  Third := MakeForm('Chart_3');
  AdoptChartWindow(Third, First);
  Settle;
  Check(ChartTabCount(First) = 3, 'a third chart window joins the group');
  Check(NSArray(FormWindow(First).performSelector(objcselector('tabbedWindows'))).lastObject =
    FormWindow(Third), 'a new chart window is the last tab');
  if GetEnvironmentVariable('CHART_TABS_FREE_TABBED') = '' then
  begin
    DetachChartWindow(Third);
    Settle;
    Check(ChartTabCount(First) = 2, 'a detached chart window leaves the group');
    Check(not FormWindow(Third).isVisible, 'a detached chart window is hidden');
  end;
  Third.Release;
  Settle;
  Check(ChartTabCount(First) = 2, 'freeing a chart window leaves the other tabs');

  Second.Close;
  Settle;
  Check(ChartTabCount(First) = 1, 'closing a chart window removes its tab');

  WriteLn('PASS: ', Checks, ' chart tab checks');
end.
