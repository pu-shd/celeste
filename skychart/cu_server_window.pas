// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_server_window;

{ View > TCP/IP Server on macOS. Other programs control Celeste through its
  TCP/IP server (Settings > Network); this window says whether the server
  is listening, and on which port, and lists the programs connected, each
  of which can be disconnected. Elsewhere the shared Info window keeps
  showing it, as "Server information".

  The window is a form of its own, rather than a page of the Info window,
  so that the Info window's other pages keep their Lazarus layout. Its
  controls stay hidden and hold the state; the SwiftUI layout 'tcpserver'
  reads them twice a second while the window shows. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Grids;

resourcestring
  rsTCPIPServerTitle = 'TCP/IP Server';
  rsServerListening = 'Listening on port %s';
  rsServerOtherPort = 'Listening on port %s, as port %s was not available';
  rsServerStopped = 'Not running. The server starts the next time Celeste opens.';
  rsServerNote = 'Other programs, such as observatory and imaging software, ' +
    'control Celeste through this server. It is turned on, and its port chosen, ' +
    'in Settings > Network.';
  rsServerNoClients = 'No programs are connected.';
  rsServerAddress = 'Program address';
  rsServerChart = 'Chart';
  rsServerSince = 'Connected since';
  rsServerDisconnect = 'Disconnect';

type
  TServerClient = record
    Slot: Integer;      // the server's connection slot, from 1
    Address: string;    // address and port of the connected program
    Chart: string;      // the chart its commands act on
    Since: TDateTime;
  end;

  TServerState = record
    Running: Boolean;
    Port: string;           // where it listens, once it does
    ConfiguredPort: string; // the port set in Settings
    Clients: array of TServerClient;
  end;

  TServerStateFunc = function: TServerState of object;
  TServerSlotProc = procedure(Slot: Integer) of object;

  TServerWindow = class(TForm)
  private
    FState: TServerStateFunc;
    FDisconnect: TServerSlotProc;
    FTimer: TTimer;
    procedure Tick(Sender: TObject);
    procedure ClientsUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure HelpClick(Sender: TObject);
    procedure WindowShow(Sender: TObject);
    procedure WindowClose(Sender: TObject; var CloseAction: TCloseAction);
  public
    Holder: TPanel;
    Status, Note, Empty: TLabel;
    Running: TCheckBox;
    Clients: TStringGrid;
    HelpButton: TButton;
    constructor Create(AOwner: TComponent; State: TServerStateFunc;
      Disconnect: TServerSlotProc); reintroduce;
    destructor Destroy; override;
    { Reads the server's state into the controls. }
    procedure Reload;
  end;

{ The status line: where the server listens, or that it is not running. }
function ServerStatus(const State: TServerState): string;

{ Fills Grid with a title row, then one row per client: slot, address,
  chart and the time it connected. }
procedure FillClients(Grid: TStringGrid; const State: TServerState);

{ Whether View > TCP/IP Server is offered: only with the server turned on
  in Settings > Network. Turned on there, it starts the next time Celeste
  opens, which the window says until then. }
function ServerMenuAvailable(ServerTurnedOn: Boolean): Boolean;

{ Shows the window, made the first time. }
procedure ShowServerWindow(Owner: TComponent; State: TServerStateFunc;
  Disconnect: TServerSlotProc);

implementation

{$ifdef LCLCocoa}
uses
  cu_native_setup, u_help, u_translation;
{$else}
uses
  u_help, u_translation;
{$endif}

var
  ServerWindow: TServerWindow = nil;

function ServerStatus(const State: TServerState): string;
begin
  if not State.Running or (State.Port = '') then
    Result := rsServerStopped
  else if (State.ConfiguredPort <> '') and (State.Port <> State.ConfiguredPort) then
    Result := Format(rsServerOtherPort, [State.Port, State.ConfiguredPort])
  else
    Result := Format(rsServerListening, [State.Port]);
end;

function ServerMenuAvailable(ServerTurnedOn: Boolean): Boolean;
begin
  Result := ServerTurnedOn;
end;

procedure FillClients(Grid: TStringGrid; const State: TServerState);
var
  i: Integer;
begin
  Grid.ColCount := 4;
  Grid.FixedCols := 0;
  Grid.RowCount := Length(State.Clients) + 1;
  Grid.FixedRows := 1;
  Grid.Cells[0, 0] := '';
  Grid.Cells[1, 0] := rsServerAddress;
  Grid.Cells[2, 0] := rsServerChart;
  Grid.Cells[3, 0] := rsServerSince;
  for i := 0 to High(State.Clients) do
    with State.Clients[i] do
    begin
      Grid.Cells[0, i + 1] := IntToStr(Slot);
      Grid.Cells[1, i + 1] := Address;
      Grid.Cells[2, i + 1] := Chart;
      Grid.Cells[3, i + 1] := DateTimeToStr(Since);
    end;
end;

constructor TServerWindow.Create(AOwner: TComponent; State: TServerStateFunc;
  Disconnect: TServerSlotProc);

  function AddLabel(const Name, Text: string): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Name := Name;
    Result.Caption := Text;
    Result.Parent := Holder;
  end;

begin
  inherited CreateNew(AOwner);
  FState := State;
  FDisconnect := Disconnect;
  Name := 'f_tcpserver';
  Caption := rsTCPIPServerTitle;
  Position := poMainFormCenter;
  Holder := TPanel.Create(Self);
  Holder.Name := 'Holder';
  Holder.Caption := '';
  Holder.Align := alClient;
  Holder.Parent := Self;
  Status := AddLabel('Status', '');
  Note := AddLabel('Note', rsServerNote);
  Empty := AddLabel('Empty', rsServerNoClients);
  AddLabel('Disconnect', rsServerDisconnect);
  Running := TCheckBox.Create(Self);
  Running.Name := 'Running';
  Running.Parent := Holder;
  Clients := TStringGrid.Create(Self);
  Clients.Name := 'Clients';
  Clients.Parent := Holder;
  Clients.OnMouseUp := @ClientsUp;
  HelpButton := TButton.Create(Self);
  HelpButton.Name := 'HelpButton';
  HelpButton.Caption := rsHelp;
  HelpButton.Parent := Holder;
  HelpButton.OnClick := @HelpClick;
  SetHelp(Self, hlpSrvInfo);
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 1000;
  FTimer.OnTimer := @Tick;
  OnShow := @WindowShow;
  OnClose := @WindowClose;
  Reload;
  {$ifdef LCLCocoa}
  ShowNativeSetup(Self, Holder, 'tcpserver', rsTCPIPServerTitle, Self);
  {$endif}
end;

destructor TServerWindow.Destroy;
begin
  if ServerWindow = Self then
    ServerWindow := nil;
  inherited Destroy;
end;

procedure TServerWindow.Reload;
var
  State: TServerState;
begin
  State := Default(TServerState);
  if Assigned(FState) then
    State := FState();
  Running.Checked := State.Running and (State.Port <> '');
  Status.Caption := ServerStatus(State);
  FillClients(Clients, State);
end;

procedure TServerWindow.Tick(Sender: TObject);
begin
  Reload;
end;

// Disconnect, from the layout, presses the client's row.
procedure TServerWindow.ClientsUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Col, Row: Integer;
begin
  Clients.MouseToCell(X, Y, Col, Row);
  if (Row >= Clients.FixedRows) and (Row < Clients.RowCount) and Assigned(FDisconnect) then
  begin
    FDisconnect(StrToIntDef(Clients.Cells[0, Row], 0));
    Reload;
  end;
end;

procedure TServerWindow.HelpClick(Sender: TObject);
begin
  ShowHelp;
end;

procedure TServerWindow.WindowShow(Sender: TObject);
begin
  Reload;
  FTimer.Enabled := True;
end;

procedure TServerWindow.WindowClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  FTimer.Enabled := False;
  CloseAction := caHide;
end;

procedure ShowServerWindow(Owner: TComponent; State: TServerStateFunc;
  Disconnect: TServerSlotProc);
begin
  if ServerWindow = nil then
    ServerWindow := TServerWindow.Create(Owner, State, Disconnect);
  ServerWindow.Show;
  ServerWindow.BringToFront;
end;

end.
