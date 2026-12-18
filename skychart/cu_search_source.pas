// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_search_source;

{ The macOS search panel's kinds, lists and search, taken from Celeste's own
  search window (pu_search), which stays hidden.

  The window keeps doing the work: its radio group names the kinds, its boxes
  hold the names, its comet and asteroid filters query the database, and its
  GetSearchText turns the choice into the object to find, looking it up online
  when asked. The panel's choice is put into those controls first. The chart
  search itself is OnFind, from the main window. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, ExtCtrls, Buttons, u_translation, pu_search,
  cu_search_panel;

type
  { Find the object f_search names; Info shows its details too. Returns why
    it was not found, or '' when it was. }
  TSearchFindEvent = function(Info: Boolean): string of object;

  TFormSearchSource = class(TSearchPanelSource)
  private
    FForm: Tf_search;
    FOnFind: TSearchFindEvent;
    function NameBox(Kind: Integer): TComboBox;
    function CatalogPanel(Kind: Integer): TPanel;
  public
    constructor Create(Form: Tf_search; OnFind: TSearchFindEvent);
    procedure GetKindTitles(List: TStrings); override;
    function KindOrder: TSearchKindOrder; override;
    function CurrentKind: Integer; override;
    function KindStyle(Kind: Integer): Integer; override;
    procedure GetCatalogs(Kind: Integer; List: TStrings); override;
    procedure GetNames(Kind: Integer; const Filter: string; List: TStrings); override;
    function KindFilter(Kind: Integer): string; override;
    procedure GetServers(List: TStrings); override;
    procedure GetSources(List: TStrings); override;
    function Server: Integer; override;
    function Source: Integer; override;
    function Find(Kind: Integer; const Text: string; Index, AServer, ASource: Integer;
      Info: Boolean): string; override;
  end;

const
  { The search window's kinds (its RadioGroup1 items). }
  skNebula = 0;
  skNebulaName = 1;
  skStar = 2;
  skStarName = 3;
  skVariable = 4;
  skDouble = 5;
  skComet = 6;
  skAsteroid = 7;
  skPlanet = 8;
  skConstellation = 9;
  skOnline = 10;
  skBody = 11;  // SPICE bodies, when the ephemeris library is there

implementation

constructor TFormSearchSource.Create(Form: Tf_search; OnFind: TSearchFindEvent);
begin
  inherited Create;
  FForm := Form;
  FOnFind := OnFind;
end;

function TFormSearchSource.NameBox(Kind: Integer): TComboBox;
begin
  case Kind of
    skNebulaName: Result := FForm.NebNameBox;
    skStarName: Result := FForm.StarNameBox;
    skComet: Result := FForm.CometList;
    skAsteroid: Result := FForm.AsteroidList;
    skPlanet: Result := FForm.PlanetBox;
    skConstellation: Result := FForm.ConstBox;
    skBody: Result := FForm.SPKbox;
  else
    Result := nil;
  end;
end;

function TFormSearchSource.CatalogPanel(Kind: Integer): TPanel;
begin
  case Kind of
    skNebula: Result := FForm.NebPanel;
    skStar: Result := FForm.StarPanel;
    skVariable: Result := FForm.VarPanel;
    skDouble: Result := FForm.DblPanel;
  else
    Result := nil;
  end;
end;

procedure TFormSearchSource.GetKindTitles(List: TStrings);
begin
  List.Assign(FForm.RadioGroup1.Items);
end;

function TFormSearchSource.KindOrder: TSearchKindOrder;
const
  Order: array[0..14] of Integer = (skNebula, skNebulaName, SearchKindSeparator, skStar,
    skStarName, skVariable, skDouble, SearchKindSeparator, skPlanet, skComet, skAsteroid,
    skBody, SearchKindSeparator, skConstellation, SearchKindSeparator);
var
  I: Integer;
begin
  Result := nil;
  for I := Low(Order) to High(Order) do
    // The SPICE bodies are a kind only with the ephemeris library.
    if Order[I] < FForm.RadioGroup1.Items.Count then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Order[I];
    end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := skOnline;
end;

function TFormSearchSource.CurrentKind: Integer;
begin
  Result := FForm.RadioGroup1.ItemIndex;
  if Result < 0 then
    Result := skNebula;
end;

function TFormSearchSource.KindStyle(Kind: Integer): Integer;
begin
  case Kind of
    skComet, skAsteroid: Result := ssFilteredList;
    skOnline: Result := ssOnline;
  else
    if NameBox(Kind) <> nil then
      Result := ssList
    else
      Result := ssCatalog;
  end;
end;

procedure TFormSearchSource.GetCatalogs(Kind: Integer; List: TStrings);
var
  Panel: TPanel;
  Buttons: TList;
  I, J: Integer;
begin
  List.Clear;
  Panel := CatalogPanel(Kind);
  if Panel = nil then
    Exit;
  // The window's catalog buttons, left to right.
  Buttons := TList.Create;
  try
    for I := 0 to Panel.ControlCount - 1 do
      if Panel.Controls[I] is TSpeedButton then
      begin
        J := 0;
        while (J < Buttons.Count) and (TControl(Buttons[J]).Left <= Panel.Controls[I].Left) do
          Inc(J);
        Buttons.Insert(J, Panel.Controls[I]);
      end;
    for I := 0 to Buttons.Count - 1 do
      List.Add(Trim(TSpeedButton(Buttons[I]).Caption));
  finally
    Buttons.Free;
  end;
end;

procedure TFormSearchSource.GetNames(Kind: Integer; const Filter: string; List: TStrings);
begin
  List.Clear;
  case Kind of
    skComet:
    begin
      FForm.CometFilter.Text := Filter;
      FForm.btnCometFilterClick(nil);
    end;
    skAsteroid:
    begin
      FForm.AsteroidFilter.Text := Filter;
      FForm.btnAstFilterClick(nil);
    end;
  end;
  if NameBox(Kind) <> nil then
    List.Assign(NameBox(Kind).Items);
end;

function TFormSearchSource.KindFilter(Kind: Integer): string;
begin
  case Kind of
    skComet: Result := FForm.CometFilter.Text;
    skAsteroid: Result := FForm.AsteroidFilter.Text;
  else
    Result := '';
  end;
end;

procedure TFormSearchSource.GetServers(List: TStrings);
begin
  List.Assign(FForm.ServerList.Items);
end;

procedure TFormSearchSource.GetSources(List: TStrings);
begin
  List.Assign(FForm.RadioGroup2.Items);
end;

function TFormSearchSource.Server: Integer;
begin
  Result := FForm.ServerList.ItemIndex;
end;

function TFormSearchSource.Source: Integer;
begin
  Result := FForm.RadioGroup2.ItemIndex;
end;

function TFormSearchSource.Find(Kind: Integer; const Text: string;
  Index, AServer, ASource: Integer; Info: Boolean): string;
var
  Box: TComboBox;
begin
  if (Kind < 0) or (Kind >= FForm.RadioGroup1.Items.Count) then
    Exit(rsPleaseEnterA);
  FForm.RadioGroup1.ItemIndex := Kind;
  case KindStyle(Kind) of
    ssCatalog:
      FForm.Id.Text := Text;
    ssList, ssFilteredList:
    begin
      Box := NameBox(Kind);
      if (Index < 0) or (Index >= Box.Items.Count) then
        Exit(rsPleaseEnterA);
      Box.ItemIndex := Index;
      Box.Text := Box.Items[Index];
    end;
    ssOnline:
    begin
      if Trim(Text) = '' then
        Exit(rsPleaseEnterA);
      FForm.OnlineEdit.Text := Text;
      if (AServer >= 0) and (AServer < FForm.ServerList.Items.Count) then
      begin
        FForm.ServerList.ItemIndex := AServer;
        FForm.ServerListChange(nil);
      end;
      if (ASource >= 0) and (ASource < FForm.RadioGroup2.Items.Count) then
      begin
        FForm.RadioGroup2.ItemIndex := ASource;
        FForm.RadioGroup2Click(nil);
      end;
      FForm.StatusLabel.Caption := '';
    end;
  end;
  // As the window's Find button does.
  FForm.GetSearchText;
  if Trim(FForm.Num) = '' then
    Exit(rsPleaseEnterA);
  if Trim(FForm.Num) = 'Not found' then
  begin
    Result := Trim(FForm.StatusLabel.Caption);
    if Result = '' then
      Result := Format(rsNotFound, [Text]);
    Exit;
  end;
  if Assigned(FOnFind) then
    Result := FOnFind(Info)
  else
    Result := '';
end;

end.
