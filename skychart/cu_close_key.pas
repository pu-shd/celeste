// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_close_key;

{ Close Chart answers Command-W on macOS. The main menu takes the key from
  whichever window is in front, so with Settings or another window in front
  the key closed the current chart instead. CloseFrontWindowInstead lets
  Close Chart act only when a chart window is in front; otherwise it closes
  the front window, as Command-W does in other Mac apps, or does nothing if
  that window has no close button. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses Forms{$ifdef LCLCocoa}, CocoaAll{$endif};

type
  TCloseTarget = (ctChart, ctWindow, ctNone);
  TIsChartForm = function(Form: TCustomForm): Boolean of object;

{ What Command-W closes, from the front window: the chart when there is no
  front window or it holds a chart, else the front window if it can close. }
function CloseTarget(HasFrontWindow, FrontIsChart, FrontClosable: Boolean): TCloseTarget;

{$ifdef LCLCocoa}
{ The form whose window is Window, or nil for a window Lazarus does not own,
  such as Settings. }
function FormOfWindow(Window: NSWindow): TCustomForm;

{ Closes Window instead of the chart when it is not a chart window. Returns
  True when Close Chart must not close the chart. }
function CloseWindowInstead(Window: NSWindow; IsChartForm: TIsChartForm): Boolean;

{ CloseWindowInstead for the key window. }
function CloseFrontWindowInstead(IsChartForm: TIsChartForm): Boolean;
{$endif}

implementation

{$ifdef LCLCocoa}
uses cu_chart_tabs;
{$endif}

function CloseTarget(HasFrontWindow, FrontIsChart, FrontClosable: Boolean): TCloseTarget;
begin
  if (not HasFrontWindow) or FrontIsChart then
    Result := ctChart
  else if FrontClosable then
    Result := ctWindow
  else
    Result := ctNone;
end;

{$ifdef LCLCocoa}
function FormOfWindow(Window: NSWindow): TCustomForm;
var
  i: Integer;
begin
  Result := nil;
  if Window = nil then Exit;
  for i := 0 to Screen.CustomFormCount - 1 do
    if FormWindow(Screen.CustomForms[i]) = Window then
      Exit(Screen.CustomForms[i]);
end;

function CloseWindowInstead(Window: NSWindow; IsChartForm: TIsChartForm): Boolean;
var
  Form: TCustomForm;
  IsChart: Boolean;
begin
  Form := FormOfWindow(Window);
  IsChart := (Form <> nil) and Assigned(IsChartForm) and IsChartForm(Form);
  case CloseTarget(Window <> nil, IsChart,
    (Window <> nil) and (Window.styleMask and NSClosableWindowMask <> 0)) of
    ctChart: Result := False;
    ctWindow:
      begin
        Window.performClose(nil);
        Result := True;
      end;
    else
      Result := True;
  end;
end;

function CloseFrontWindowInstead(IsChartForm: TIsChartForm): Boolean;
begin
  Result := CloseWindowInstead(NSApp.keyWindow, IsChartForm);
end;
{$endif}

end.
