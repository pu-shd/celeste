// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ServerWindowChecks;

{ View > TCP/IP Server on macOS (cu_server_window.pas). The item was View >
  Server information, which opened the shared Info window, titled "Info",
  with a Close button and a list of numbered slots that did not say what
  server it meant. These checks guard that:
  - the item is offered only with the server turned on in Settings;
  - the window is titled for the server, says where it listens, that it
    listens elsewhere when its port was taken, or that it starts the next
    time Celeste opens, and has no Close button;
  - it lists only the programs connected, with their address, chart and
    time, and Disconnect, as the layout presses a client's row, closes that
    client's connection by its slot. }

{$mode objfpc}{$H+}

uses
  Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, Grids, cu_native_setup,
  cu_server_window;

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
  TFakeServer = class
    Running: Boolean;
    Port: string;
    Killed: string;
    Count: Integer;
    function State: TServerState;
    procedure Kill(Slot: Integer);
  end;

function TFakeServer.State: TServerState;
var
  i: Integer;
begin
  Result := Default(TServerState);
  Result.Running := Running;
  Result.Port := Port;
  Result.ConfiguredPort := '3292';
  SetLength(Result.Clients, Count);
  for i := 0 to Count - 1 do
  begin
    Result.Clients[i].Slot := 3 + i * 4;
    Result.Clients[i].Address := Format('127.0.0.1:5000%d', [i]);
    Result.Clients[i].Chart := 'Chart_1';
    Result.Clients[i].Since := EncodeDate(2026, 12, 23);
  end;
end;

procedure TFakeServer.Kill(Slot: Integer);
begin
  Killed := Killed + IntToStr(Slot) + ' ';
  Dec(Count);
end;

function HasCloseButton(Form: TComponent): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to Form.ComponentCount - 1 do
    if (Form.Components[i] is TButton) and
      SameText(TButton(Form.Components[i]).Caption, 'Close') then
      Result := True;
end;

var
  Server: TFakeServer;
  State: TServerState;
  Grid: TStringGrid;
  Window: TServerWindow;
  Bridge: TSetupControls;
begin
  Application.Initialize;
  Check(not ServerMenuAvailable(False), 'with the server off in Settings, the item is unavailable');
  Check(ServerMenuAvailable(True), 'with the server on in Settings, the item is offered');

  State := Default(TServerState);
  State.ConfiguredPort := '3292';
  Check(ServerStatus(State) = rsServerStopped, 'a server not running starts at the next launch');
  State.Running := True;
  Check(ServerStatus(State) = rsServerStopped, 'a server not yet listening is not shown as listening');
  State.Port := '3292';
  Check(ServerStatus(State) = 'Listening on port 3292', 'a listening server names its port');
  State.Port := '3293';
  Check(ServerStatus(State) = 'Listening on port 3293, as port 3292 was not available',
    'a server on another port says the set one was taken');

  Grid := TStringGrid.Create(nil);
  try
    FillClients(Grid, State);
    Check((Grid.RowCount = 1) and (Grid.Cells[1, 0] = rsServerAddress),
      'with nobody connected, the list has its titles only');
    SetLength(State.Clients, 1);
    State.Clients[0].Slot := 7;
    State.Clients[0].Address := '10.0.0.2:4000';
    State.Clients[0].Chart := 'Chart_2';
    State.Clients[0].Since := EncodeDate(2026, 12, 23);
    FillClients(Grid, State);
    Check((Grid.RowCount = 2) and (Grid.Cells[0, 1] = '7') and
      (Grid.Cells[1, 1] = '10.0.0.2:4000') and (Grid.Cells[2, 1] = 'Chart_2') and
      (Grid.Cells[3, 1] <> ''), 'a connected program shows its slot, address, chart and time');
  finally
    Grid.Free;
  end;

  Server := TFakeServer.Create;
  Server.Running := True;
  Server.Port := '3292';
  Server.Count := 2;
  Window := TServerWindow.Create(nil, @Server.State, @Server.Kill);
  Bridge := TSetupControls.Create(Window);
  try
    Check(Window.Caption = rsTCPIPServerTitle, 'the window is titled TCP/IP Server');
    Check(not HasCloseButton(Window), 'the window has no Close button');
    Check(Bridge.Text('Status') = 'Listening on port 3292', 'the layout reads the status');
    Check(Bridge.Checked('Running'), 'the layout reads that the server runs');
    Check(Bridge.RowCount('Clients') = 3, 'the layout reads a row per connected program');
    Check(Bridge.Cell('Clients', 1, 2) = '127.0.0.1:50001', 'the layout reads a program''s address');
    Check(Bridge.Text('Disconnect') = rsServerDisconnect, 'the layout reads Disconnect''s caption');
    Check(Bridge.Text('HelpButton') <> '', 'the window offers help');
    Bridge.PressCell('Clients', 0, 2);
    Check(Server.Killed = '7 ', 'Disconnect closes that program''s connection by its slot');
    Check(Bridge.RowCount('Clients') = 2, 'the list is read again after a disconnect');
    Bridge.PressCell('Clients', 0, 0);
    Check(Server.Killed = '7 ', 'pressing the title row disconnects nobody');
    Server.Running := False;
    Server.Port := '';
    Server.Count := 0;
    Window.Reload;
    Check((Bridge.Text('Status') = rsServerStopped) and not Bridge.Checked('Running') and
      (Bridge.RowCount('Clients') = 1), 'a stopped server shows no programs');
  finally
    Bridge.Free;
    Application.ProcessMessages;
    Window.Free;
    Server.Free;
  end;
  WriteLn('PASS: ', Checks, ' server window checks');
end.
