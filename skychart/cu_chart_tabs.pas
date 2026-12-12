// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_chart_tabs;

{ macOS window tabs for charts. Each chart lives in its own window, and the
  windows share one system tab group (ChartTabs.swift), so charts get the
  native tab bar: a close button per tab, the + button, Show Tab Bar, Merge
  All Windows and dragging a tab out to its own window. Without the Swift
  object every call does nothing and ChartTabsAvailable is False. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses Classes, Forms, CocoaAll;

type
  TChartTabsActionsProtocol = objcprotocol external name 'CDCChartTabsActions' (NSObjectProtocol)
    procedure newChartTab; message 'newChartTab';
  end;

  TChartTabRequest = procedure of object;

function ChartTabsAvailable: Boolean;
{ The window of a shown form, or nil. }
function FormWindow(Form: TCustomForm): NSWindow;
{ Makes Form a chart tab; with Beside, Form joins Beside's tab group. }
procedure AdoptChartWindow(Form, Beside: TCustomForm);
procedure SelectChartWindow(Form: TCustomForm);
{ Takes Form's window out of the tab group and hides it. Call it before a
  chart window is freed: Lazarus resizes a tabbed window's scroll view while
  it destroys the form, after the form's scroll bars are gone. }
procedure DetachChartWindow(Form: TCustomForm);
function ChartTabCount(Form: TCustomForm): Integer;
{ Gives Target the outer frame of Source. LCL bounds measure the content,
  and a window's tab bar takes from its content, so copying LCL bounds
  between a tab and an untabbed window loses the tab bar's height. }
procedure MatchWindowFrame(Target, Source: TCustomForm);
{ Called for the tab bar's + button and Window > New Tab. }
procedure SetChartTabRequest(Request: TChartTabRequest);

implementation

type
  TChartTabActions = objcclass(NSObject, TChartTabsActionsProtocol)
    procedure newChartTab; message 'newChartTab';
  end;

var
  // Looked up at run time and called through performSelector: declaring the
  // Swift class as an external objcclass here makes FPC emit a duplicate
  // metaclass next to the Pascal objcclass below.
  TabsClass: NSObject = nil;
  TabsLookedUp: Boolean = False;
  Actions: TChartTabActions = nil;
  NewTabRequest: TChartTabRequest = nil;

procedure TChartTabActions.newChartTab;
begin
  if Assigned(NewTabRequest) then
    NewTabRequest();
end;

function Tabs: NSObject;
begin
  if not TabsLookedUp then
  begin
    TabsClass := NSObject(NSClassFromString(NSSTR('CDCChartTabs')));
    TabsLookedUp := True;
  end;
  Result := TabsClass;
end;

function ChartTabsAvailable: Boolean;
begin
  Result := Tabs <> nil;
end;

function FormWindow(Form: TCustomForm): NSWindow;
begin
  Result := nil;
  if (Form <> nil) and Form.HandleAllocated then
    Result := NSView(Form.Handle).window;
end;

procedure AdoptChartWindow(Form, Beside: TCustomForm);
var
  Window: NSWindow;
begin
  if Tabs = nil then
    Exit;
  Window := FormWindow(Form);
  if Window <> nil then
    Tabs.performSelector_withObject_withObject(objcselector('adoptWindow:beside:'), Window,
      FormWindow(Beside));
end;

procedure SelectChartWindow(Form: TCustomForm);
var
  Window: NSWindow;
begin
  Window := FormWindow(Form);
  if (Tabs <> nil) and (Window <> nil) then
    Tabs.performSelector_withObject(objcselector('selectWindow:'), Window);
end;

procedure DetachChartWindow(Form: TCustomForm);
var
  Window: NSWindow;
begin
  Window := FormWindow(Form);
  if (Tabs <> nil) and (Window <> nil) then
    Tabs.performSelector_withObject(objcselector('detachWindow:'), Window);
end;

function ChartTabCount(Form: TCustomForm): Integer;
var
  Window: NSWindow;
  Tabbed: NSArray;
begin
  Result := 1;
  Window := FormWindow(Form);
  if (Tabs = nil) or (Window = nil) then
    Exit;
  Tabbed := NSArray(Window.performSelector(objcselector('tabbedWindows')));
  if Tabbed <> nil then
    Result := Tabbed.count;
end;

procedure MatchWindowFrame(Target, Source: TCustomForm);
var
  TargetWindow, SourceWindow: NSWindow;
begin
  TargetWindow := FormWindow(Target);
  SourceWindow := FormWindow(Source);
  if (TargetWindow <> nil) and (SourceWindow <> nil) and (TargetWindow <> SourceWindow) then
    TargetWindow.setFrame_display(SourceWindow.frame, TargetWindow.isVisible);
end;

procedure SetChartTabRequest(Request: TChartTabRequest);
begin
  NewTabRequest := Request;
  if Tabs = nil then
    Exit;
  if Actions = nil then
    Actions := TChartTabActions.alloc.init;
  Tabs.performSelector_withObject(objcselector('setActions:'), Actions);
end;

end.
