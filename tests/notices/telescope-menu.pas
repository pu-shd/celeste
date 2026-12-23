// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program TelescopeMenu;

{ The Telescope menu on macOS offers only what the telescope can do now
  (cu_telescope_menu.pas). These checks guard that:
  - Sync and Track Telescope are unavailable until the telescope connects,
    and Sync stays unavailable for a manual mount;
  - Slew's item becomes Abort Slew, running the abort, only while a slew is
    under way, and goes back after; the separate Abort Slew item is hidden;
    a manual mount shows no Slew item, even though linking an action would
    show it;
  - INDI Control Panel follows whether an INDI server can answer;
  - a running process is found by name and a missing one is not, a local
    server is available only while indiserver runs, and a remote one, whose
    processes cannot be seen, stays available. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, SysUtils, Forms, ActnList, Menus, cu_telescope_menu;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

type
  TRuns = class
    Slews, Aborts: Integer;
    procedure DoSlew(Sender: TObject);
    procedure DoAbort(Sender: TObject);
  end;

procedure TRuns.DoSlew(Sender: TObject);
begin
  Inc(Slews);
end;

procedure TRuns.DoAbort(Sender: TObject);
begin
  Inc(Aborts);
end;

var
  Owner: TComponent;
  Actions: TActionList;
  Slew, Abort, Sync, Track, Panel: TAction;
  Menu: TMainMenu;
  Top, SlewItem, AbortItem: TMenuItem;
  Runs: TRuns;
  State: TTelescopeMenuState;

function NewAction(const Caption: string): TAction;
begin
  Result := TAction.Create(Owner);
  Result.Caption := Caption;
  Result.ActionList := Actions;
end;

function NewItem(Action: TAction): TMenuItem;
begin
  Result := TMenuItem.Create(Owner);
  Result.Action := Action;
  Top.Add(Result);
end;

begin
  Application.Initialize;
  Owner := TComponent.Create(nil);
  Runs := TRuns.Create;
  try
    Actions := TActionList.Create(Owner);
    Slew := NewAction('Slew');
    Slew.OnExecute := @Runs.DoSlew;
    Abort := NewAction('Abort Slew');
    Abort.OnExecute := @Runs.DoAbort;
    Sync := NewAction('Sync');
    Track := NewAction('Track Telescope');
    Panel := NewAction('INDI Control Panel');
    Menu := TMainMenu.Create(Owner);
    Top := TMenuItem.Create(Owner);
    Menu.Items.Add(Top);
    SlewItem := NewItem(Slew);
    AbortItem := NewItem(Abort);

    State := Default(TTelescopeMenuState);
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(not Sync.Enabled and not Track.Enabled, 'not connected, Sync and Track are unavailable');
    Check(not Panel.Enabled, 'with no INDI server, its control panel is unavailable');
    Check((SlewItem.Caption = 'Slew') and SlewItem.Visible and not AbortItem.Visible,
      'one Slew item shows, and Abort Slew is hidden');

    State.Connected := True;
    State.IndiServer := True;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(Sync.Enabled and Track.Enabled, 'connected, Sync and Track are available');
    Check(Panel.Enabled, 'with an INDI server, its control panel is available');
    SlewItem.Click;
    Check((Runs.Slews = 1) and (Runs.Aborts = 0), 'not slewing, the item slews');

    State.Slewing := True;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(SlewItem.Caption = 'Abort Slew', 'while slewing the item is Abort Slew');
    SlewItem.Click;
    Check((Runs.Slews = 1) and (Runs.Aborts = 1), 'while slewing the item aborts, not slews');
    Check(not AbortItem.Visible, 'the separate Abort Slew item stays hidden');

    State.Slewing := False;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(SlewItem.Caption = 'Slew', 'once the slew ends the item is Slew again');

    State.Slewing := True;
    State.Connected := False;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(SlewItem.Caption = 'Slew', 'a disconnected telescope is not slewing');

    State := Default(TTelescopeMenuState);
    State.Manual := True;
    State.Connected := True;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(not Sync.Enabled and Track.Enabled, 'a manual mount cannot sync, but can be tracked');
    Check(not SlewItem.Visible, 'a manual mount shows no Slew item');
    State.Slewing := True;
    ShowTelescopeMenu(State, SlewItem, AbortItem, Slew, Abort, Sync, Track, Panel);
    Check(not SlewItem.Visible, 'nor when its action changes');

    Check(ProcessRunning(ExtractFileName(ParamStr(0))), 'a running process is found by name');
    Check(not ProcessRunning('celeste-no-such-process'), 'a missing process is not found');
    Check(not ProcessRunning(''), 'no name finds no process');
    Check(IsLocalHost('localhost') and IsLocalHost(' 127.0.0.1 ') and IsLocalHost('') and
      not IsLocalHost('mount.local'), 'this computer is told from another');
    Check(IndiServerAvailable('mount.local'), 'a remote INDI server stays available');
    Check(IndiServerAvailable('localhost') = ProcessRunning('indiserver'),
      'a local INDI server is available only while indiserver runs');
  finally
    Runs.Free;
    Owner.Free;
  end;
  WriteLn('PASS: ', Checks, ' telescope menu checks');
end.
