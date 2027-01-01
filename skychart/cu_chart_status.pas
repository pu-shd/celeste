// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_chart_status;

{ The chart in front's details in a menu bar icon's panel on macOS
  (ChartStatus.swift). Upstream writes them as text in the menu bar when
  Show chart information is on; there they crowd the menus, so on macOS
  Settings > Appearance offers a menu bar icon instead, whose panel shows
  the same details one per line.

  Without the Swift object (native tools that reuse these units) the icon
  is never shown and updates do nothing. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils;

{ Shows or hides the menu bar icon. }
procedure SetChartStatusShown(Shown: Boolean);
{ Whether the menu bar icon shows. }
function ChartStatusShown: Boolean;
{ The chart's name and its details, one per line, for the panel. }
procedure UpdateChartStatus(const Title, Details: string);

implementation

{$ifdef LCLCocoa}
uses
  CocoaAll, cu_window_toolbar;

type
  TCelesteChartStatus = objcclass external name 'CDCChartStatus' (NSObject)
    class function shared: TCelesteChartStatus; message 'shared';
    function isShown: ObjCBOOL; message 'isShown';
    procedure setShown(Shown: ObjCBOOL); message 'setShown:';
    procedure updateTitle_details(Title, Details: NSString); message 'updateTitle:details:';
  end;
  TCelesteChartStatusClass = class of TCelesteChartStatus;

function Status: TCelesteChartStatus;
var
  StatusClass: TCelesteChartStatusClass;
begin
  Result := nil;
  StatusClass := TCelesteChartStatusClass(NSClassFromString(NativeStr('CDCChartStatus')));
  if StatusClass <> nil then
    Result := StatusClass.shared;
end;

procedure SetChartStatusShown(Shown: Boolean);
begin
  if Status <> nil then
    Status.setShown(Shown);
end;

function ChartStatusShown: Boolean;
begin
  Result := (Status <> nil) and Status.isShown;
end;

procedure UpdateChartStatus(const Title, Details: string);
begin
  if Status <> nil then
    Status.updateTitle_details(NativeStr(Title), NativeStr(Details));
end;

{$else}

procedure SetChartStatusShown(Shown: Boolean);
begin
end;

function ChartStatusShown: Boolean;
begin
  Result := False;
end;

procedure UpdateChartStatus(const Title, Details: string);
begin
end;

{$endif}

end.
