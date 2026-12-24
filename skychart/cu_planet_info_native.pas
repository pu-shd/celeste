// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_planet_info_native;

{ View > Solar System Information on macOS: the picture stays Celeste's own
  drawing, and a SwiftUI sidebar (macos/PlanetInfoSidebar.swift) replaces the
  icon bar, the drawn time bar and the radio groups beside the picture.

  The window keeps doing the work. The sidebar sets the window's own controls
  by name (the Look at and From groups, the check boxes) and presses hidden
  buttons made here, which run the window's actions and time-bar buttons.
  Hidden check boxes mirror what the sidebar shows but cannot read from a
  control: which time-bar buttons are lit, and which groups the view offers.
  The upstream controls stay, hidden, so Linux keeps the window as it is. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, ExtCtrls, ActnList, pu_planetinfo;

const
  { The views, in the order of the window's icon bar and View_ numbers. }
  PlanetInfoViewCount = 13;
  { Time-bar buttons the sidebar shows, as NAV_ numbers: reset, step back,
    step forward, play backward, play, slower, faster. }
  PlanetInfoNavCount = 7;

type
  TPlanetInfoNative = class(TComponent)
  private
    FForm: Tf_planetinfo;
    FHolder: TPanel;
    FView: TComboBox;
    FSidebar: TPanel;
    FTimer: TTimer;
    FSyncing: Boolean;
    function MakeCheck(const CheckName: string): TCheckBox;
    procedure ViewChange(Sender: TObject);
    procedure NavClick(Sender: TObject);
    procedure Tick(Sender: TObject);
  public
    constructor Attach(Form: Tf_planetinfo);
    { The view's action, as the icon bar's button for View runs it. }
    function ViewAction(Index: Integer): TAction;
    { Copies the window's state into the hidden controls the sidebar reads. }
    procedure Sync;
    property View: TComboBox read FView;
    property Sidebar: TPanel read FSidebar;
  end;

{ Lays Form out with the sidebar when the Swift object is linked; returns
  nil, leaving the window as it is, without it. }
function ShowPlanetInfoNative(Form: Tf_planetinfo): TPlanetInfoNative;

implementation

{$ifdef LCLCocoa}
uses cu_native_setup;
{$endif}

const
  NavNames: array[0..PlanetInfoNavCount - 1] of string =
    ('NavReset', 'NavBack', 'NavForward', 'NavPlayBack', 'NavPlay', 'NavSlower', 'NavFaster');

constructor TPlanetInfoNative.Attach(Form: Tf_planetinfo);
var
  i: Integer;
  Button: TButton;
begin
  inherited Create(Form);
  FForm := Form;
  // The hidden controls are the form's, so the sidebar finds them by name
  // beside the window's own.
  FHolder := TPanel.Create(Form);
  FHolder.Name := 'NativeHolder';
  FHolder.Caption := '';
  FHolder.Visible := False;
  FHolder.Parent := Form;
  FView := TComboBox.Create(Form);
  FView.Name := 'NativeView';
  FView.Style := csDropDownList;
  FView.Parent := FHolder;
  for i := 0 to PlanetInfoViewCount - 1 do
    FView.Items.Add(ViewAction(i).Hint);
  FView.OnChange := @ViewChange;
  for i := 0 to PlanetInfoNavCount - 1 do
  begin
    Button := TButton.Create(Form);
    Button.Name := NavNames[i];
    Button.Caption := '';
    Button.Tag := i;
    Button.OnClick := @NavClick;
    Button.Parent := FHolder;
    MakeCheck(NavNames[i] + 'Lit');
  end;
  MakeCheck('NavSyncLit');
  MakeCheck('LookAtShown');
  MakeCheck('FromShown');
  MakeCheck('FovShown');
  MakeCheck('LabelsShown');
  MakeCheck('DistanceShown');
  MakeCheck('RectangularShown');
  MakeCheck('StartShown');
  FSidebar := TPanel.Create(Form);
  FSidebar.Name := 'NativeSidebar';
  FSidebar.Caption := '';
  FSidebar.BevelOuter := bvNone;
  FSidebar.Align := alRight;
  FSidebar.Parent := Form.Panel1;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 200;
  FTimer.OnTimer := @Tick;
  Sync;
end;

function TPlanetInfoNative.MakeCheck(const CheckName: string): TCheckBox;
begin
  Result := TCheckBox.Create(FForm);
  Result.Name := CheckName;
  Result.Caption := '';
  Result.Parent := FHolder;
end;

function TPlanetInfoNative.ViewAction(Index: Integer): TAction;
begin
  case Index of
    0: Result := FForm.acPlanetsVisibility;
    1: Result := FForm.acSun;
    2: Result := FForm.acMercury;
    3: Result := FForm.acVenus;
    4: Result := FForm.acEarth;
    5: Result := FForm.acMars;
    6: Result := FForm.acJupiter;
    7: Result := FForm.acSaturn;
    8: Result := FForm.acUranus;
    9: Result := FForm.acNeptune;
    10: Result := FForm.acPluto;
    11: Result := FForm.acSim1;
  else
    Result := FForm.acSim2;
  end;
end;

procedure TPlanetInfoNative.ViewChange(Sender: TObject);
begin
  if FSyncing or (FView.ItemIndex < 0) then
    Exit;
  ViewAction(FView.ItemIndex).Execute;
  Sync;
end;

procedure TPlanetInfoNative.NavClick(Sender: TObject);
begin
  FForm.NavButton(TComponent(Sender).Tag);
  Sync;
end;

procedure TPlanetInfoNative.Sync;

  procedure Mirror(const CheckName: string; Value: Boolean);
  var
    Box: TCheckBox;
  begin
    Box := FForm.FindComponent(CheckName) as TCheckBox;
    if (Box <> nil) and (Box.Checked <> Value) then
      Box.Checked := Value;
  end;

var
  i: Integer;
begin
  FSyncing := True;
  try
    // View_FreePlanet has no icon, so the list shows no choice for it.
    if FForm.View_Index >= PlanetInfoViewCount then
      FView.ItemIndex := -1
    else if FView.ItemIndex <> FForm.View_Index then
      FView.ItemIndex := FForm.View_Index;
    for i := 0 to PlanetInfoNavCount - 1 do
      Mirror(NavNames[i] + 'Lit', FForm.NavLit(i));
    // The bar's last button lights while the view follows the chart.
    Mirror('NavSyncLit', FForm.ChartSync);
    // The groups are hidden with the window's side panel, so their own
    // Visible says whether the view offers them.
    Mirror('LookAtShown', FForm.PanelrgTarget.Visible);
    Mirror('FromShown', FForm.PanelrgOrigin.Visible);
    Mirror('FovShown', FForm.txtFOV.Visible);
    Mirror('LabelsShown', FForm.cbLabels.Visible);
    Mirror('DistanceShown', FForm.cbDistance.Visible);
    Mirror('RectangularShown', FForm.PanelrgTarget.Visible);
    Mirror('StartShown', FForm.CheckBox1.Visible);
  finally
    FSyncing := False;
  end;
end;

procedure TPlanetInfoNative.Tick(Sender: TObject);
begin
  if FForm.Visible then
    Sync;
end;

function ShowPlanetInfoNative(Form: Tf_planetinfo): TPlanetInfoNative;
{$ifdef LCLCocoa}
var
  Setup: TNativeSetup;
{$endif}
begin
  Result := nil;
  {$ifdef LCLCocoa}
  if not NativeSetupLinked then
    Exit;
  Result := TPlanetInfoNative.Attach(Form);
  Setup := ShowNativePanel(Form, Result.Sidebar, 'planetinfo');
  if Setup = nil then
  begin
    Result.Sidebar.Visible := False;
    Exit(nil);
  end;
  // The sidebar replaces the icon bar, the time bar above the picture and
  // the side panel. The icon bar follows the Icons box, so it is cleared.
  Form.cbIcons.Checked := False;
  Form.tbPlanets.Visible := False;
  Form.PanelTop.Visible := False;
  Form.PanelLeft.Visible := False;
  {$endif}
end;

end.
