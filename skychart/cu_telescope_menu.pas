// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_telescope_menu;

{ The Telescope menu on macOS offers only what the telescope can do now:
  - Sync and Track Telescope only while the chart's telescope is connected;
  - one Slew item, which is Abort Slew while a slew is under way, so a
    second slew cannot be started by mistake;
  - INDI Control Panel only while an INDI server can answer: on this Mac,
    while an indiserver process runs. The processes of another computer
    cannot be seen, so for a remote server it stays available.
  The main form gathers the state and shows it here, as the chart changes
  and as the menu opens. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, ActnList, Menus;

type
  TTelescopeMenuState = record
    Manual: Boolean;      // a manual mount, which has no driver
    Connected: Boolean;
    Slewing: Boolean;
    IndiServer: Boolean;  // an INDI server can answer
  end;

{ Whether a process named Name runs on this computer. }
function ProcessRunning(const Name: string): Boolean;
{ Whether Host names this computer. }
function IsLocalHost(const Host: string): Boolean;
{ Whether the INDI server at Host can answer, as far as can be told. }
function IndiServerAvailable(const Host: string): Boolean;

{ Shows State in the menu: Slew's item runs Abort while slewing, and the
  separate Abort item is hidden. }
procedure ShowTelescopeMenu(const State: TTelescopeMenuState;
  SlewItem, AbortItem: TMenuItem; Slew, Abort, Sync, Track, Panel: TAction);

implementation

{$ifdef darwin}
uses
  ctypes;

function proc_listallpids(Buffer: Pointer; BufferSize: cint): cint; cdecl;
  external 'c' name 'proc_listallpids';
function proc_name(Pid: cint; Buffer: Pointer; BufferSize: cuint32): cint; cdecl;
  external 'c' name 'proc_name';

function ProcessRunning(const Name: string): Boolean;
var
  Pids: array of cint;
  Count, i: cint;
  Buffer: array[0..255] of AnsiChar;
begin
  Result := False;
  if Name = '' then
    Exit;
  Count := proc_listallpids(nil, 0);
  if Count <= 0 then
    Exit;
  // Room for processes started since the count.
  SetLength(Pids, Count + 64);
  Count := proc_listallpids(@Pids[0], Length(Pids) * SizeOf(cint));
  for i := 0 to Count - 1 do
  begin
    FillChar(Buffer, SizeOf(Buffer), 0);
    if (proc_name(Pids[i], @Buffer[0], SizeOf(Buffer) - 1) > 0) and
      (StrPas(PAnsiChar(@Buffer[0])) = Name) then
      Exit(True);
  end;
end;
{$else}
function ProcessRunning(const Name: string): Boolean;
begin
  // Not looked for elsewhere: taken as running.
  Result := Name <> '';
end;
{$endif}

function IsLocalHost(const Host: string): Boolean;
var
  H: string;
begin
  H := LowerCase(Trim(Host));
  Result := (H = '') or (H = 'localhost') or (H = '127.0.0.1') or (H = '::1');
end;

function IndiServerAvailable(const Host: string): Boolean;
begin
  if IsLocalHost(Host) then
    Result := ProcessRunning('indiserver')
  else
    Result := True;
end;

procedure ShowTelescopeMenu(const State: TTelescopeMenuState;
  SlewItem, AbortItem: TMenuItem; Slew, Abort, Sync, Track, Panel: TAction);
var
  Wanted: TAction;
begin
  Sync.Enabled := State.Connected and not State.Manual;
  Track.Enabled := State.Connected;
  Panel.Enabled := State.IndiServer;
  if State.Connected and State.Slewing then
    Wanted := Abort
  else
    Wanted := Slew;
  if SlewItem.Action <> Wanted then
    SlewItem.Action := Wanted;
  // Linking an action shows the item; a manual mount has nothing to slew.
  SlewItem.Visible := not State.Manual;
  AbortItem.Visible := False;
end;

end.
