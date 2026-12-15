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

uses Classes, Types, Controls, Forms, Menus, CocoaAll;

type
  TChartTabsActionsProtocol = objcprotocol external name 'CDCChartTabsActions' (NSObjectProtocol)
    procedure newChartTab; message 'newChartTab';
  end;

  TChartTabRequest = procedure of object;

  { The answer to "save this chart before closing it?". }
  TChartSaveAnswer = (csaSave, csaDontSave, csaCancel);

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
{ Where Form's tab stands in its tab group, from 0 at the left. }
function ChartTabPosition(Form: TCustomForm): Integer;
{ Moves the shared toolbars (Chrome) into Host. Leaving is the chart of the
  window the toolbars leave and Arriving the chart in Host; either may be nil.
  The chart left behind keeps its size and Arriving fills what the toolbars
  leave free, so switching tabs neither resizes nor redraws a chart. }
procedure MoveChartChrome(const Chrome: array of TControl; Host: TWinControl;
  Leaving, Arriving: TControl);
{ Sends the keys typed in a chart window to OnKey first, as the main
  window's key preview did when charts shared it. }
procedure WireChartKeys(Form: TCustomForm; OnKey: TKeyEvent);
{ Whether text is being edited in Form's window, so keys belong to the text
  field and not to the chart. }
function ChartWindowEditingText(Form: TCustomForm): Boolean;
{ Makes Item's submenu the macOS Window menu, laid out as Safari's
  (ChartTabs.swift). Safe to call again. }
procedure InstallChartWindowMenu(Item: TMenuItem);
{ Window > Arrange Tabs By, for Form's tab group. }
procedure ArrangeChartTabsByName(Form: TCustomForm);
procedure ArrangeChartTabsByOpeningOrder(Form: TCustomForm);
{ Makes the proxy icon in Form's title bar stand for FileName, the chart's
  file, or shows none when FileName is '' or missing. Lazarus would show the
  app bundle there; this unit turns that off for every window. }
procedure SetChartWindowFile(Form: TCustomForm; const FileName: string);
{ The alert that asks whether to save the chart ChartName before it closes:
  Save (Return), Cancel (Escape) and Don't Save (Command-D), as in other Mac
  apps. }
function SaveChartAlert(const ChartName: string): NSAlert;
{ Shows SaveChartAlert and returns the answer. }
function AskToSaveChart(const ChartName: string): TChartSaveAnswer;

implementation

uses SysUtils, CocoaConfig, CocoaUtils;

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
  MenuClass: NSObject = nil;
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
    MenuClass := NSObject(NSClassFromString(NSSTR('CDCWindowMenu')));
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

function ChartTabPosition(Form: TCustomForm): Integer;
var
  Window: NSWindow;
  Tabbed: NSArray;
begin
  Result := 0;
  Window := FormWindow(Form);
  if (Tabs = nil) or (Window = nil) then
    Exit;
  Tabbed := NSArray(Window.performSelector(objcselector('tabbedWindows')));
  if (Tabbed <> nil) and (Tabbed.indexOfObject(Window) <> NSNotFound) then
    Result := Tabbed.indexOfObject(Window);
end;

procedure MoveChartChrome(const Chrome: array of TControl; Host: TWinControl;
  Leaving, Arriving: TControl);
var
  i: Integer;
  Kept: TRect;
begin
  // A chart that follows its window's layout grows when the toolbars leave
  // and shrinks when they come back; each resize redraws it.
  if Leaving <> nil then
  begin
    // Lazarus puts a control back at its base bounds when its alignment
    // ends; make the current bounds the base so the chart does not move.
    Kept := Leaving.BoundsRect;
    Leaving.UpdateBaseBounds(True, True, False);
    Leaving.Align := alNone;
    Leaving.BoundsRect := Kept;
  end;
  Host.DisableAlign;
  try
    for i := 0 to High(Chrome) do
      Chrome[i].Parent := Host;
    if Arriving <> nil then
      Arriving.Align := alClient;
  finally
    Host.EnableAlign;
  end;
end;

procedure WireChartKeys(Form: TCustomForm; OnKey: TKeyEvent);
begin
  Form.KeyPreview := True;
  Form.OnKeyDown := OnKey;
end;

function ChartWindowEditingText(Form: TCustomForm): Boolean;
var
  Window: NSWindow;
begin
  // Text fields edit through the window's field editor, an NSText.
  Window := FormWindow(Form);
  Result := (Window <> nil) and (Window.firstResponder <> nil) and
    Window.firstResponder.isKindOfClass(NSText);
end;

procedure InstallChartWindowMenu(Item: TMenuItem);
var
  Menu: NSMenu;
begin
  if (Tabs = nil) or (MenuClass = nil) or (Item = nil) or not Item.HandleAllocated then
    Exit;
  Menu := NSMenuItem(Item.Handle).submenu;
  if Menu <> nil then
    MenuClass.performSelector_withObject(objcselector('installInMenu:'), Menu);
end;

procedure ArrangeChartTabsByName(Form: TCustomForm);
begin
  if (Tabs <> nil) and (MenuClass <> nil) and (FormWindow(Form) <> nil) then
    MenuClass.performSelector_withObject(objcselector('arrangeTabsByNameOfWindow:'),
      FormWindow(Form));
end;

procedure ArrangeChartTabsByOpeningOrder(Form: TCustomForm);
begin
  if (Tabs <> nil) and (MenuClass <> nil) and (FormWindow(Form) <> nil) then
    MenuClass.performSelector_withObject(objcselector('arrangeTabsByOpeningOrderOfWindow:'),
      FormWindow(Form));
end;

procedure SetChartWindowFile(Form: TCustomForm; const FileName: string);
var
  Window: NSWindow;
  Url: NSURL;
begin
  Window := FormWindow(Form);
  if Window = nil then
    Exit;
  Url := nil;
  if (FileName <> '') and FileExists(FileName) then
    Url := NSURL.fileURLWithPath(NSStringUtf8(FileName));
  if Url = nil then
  begin
    if Window.representedURL <> nil then
      Window.setRepresentedURL(nil);
  end
  else if (Window.representedURL = nil) or not Url.isEqual(Window.representedURL) then
    Window.setRepresentedURL(Url);
end;

function SaveChartAlert(const ChartName: string): NSAlert;
var
  DontSave: NSButton;
begin
  Result := NSAlert.alloc.init.autorelease;
  Result.setAlertStyle(NSWarningAlertStyle);
  Result.setMessageText(NSStringUtf8('Do you want to save the chart "' + ChartName +
    '" before closing it?'));
  Result.setInformativeText(NSStringUtf8('If you don''t save it, the chart is lost.'));
  Result.addButtonWithTitle(NSStringUtf8('Save'));
  Result.addButtonWithTitle(NSStringUtf8('Cancel'));
  DontSave := Result.addButtonWithTitle(NSStringUtf8('Don''t Save'));
  DontSave.setKeyEquivalent(NSStringUtf8('d'));
  DontSave.setKeyEquivalentModifierMask(NSCommandKeyMask);
end;

function AskToSaveChart(const ChartName: string): TChartSaveAnswer;
begin
  case SaveChartAlert(ChartName).runModal of
    NSAlertFirstButtonReturn: Result := csaSave;
    NSAlertThirdButtonReturn: Result := csaDontSave;
  else
    Result := csaCancel;
  end;
end;

initialization
  // Lazarus makes the app bundle every window's proxy icon unless told the
  // app sets icons itself. Charts set their file (SetChartWindowFile).
  CocoaConfigGlobal.useIcon := True;
end.
