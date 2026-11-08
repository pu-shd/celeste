// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program vo_samp_vectors;

{$mode objfpc}{$H+}

uses cthreads, Interfaces, Forms, Classes, SysUtils, Math, fpjson,
  jsonparser, cu_vodata, cu_sampclient, cu_sampserver;

type
  TLocalTable = class(TVO_TableData)
    procedure ReadFixture;
  end;

  TObserver = class
    Columns, Rows, Events: TJSONArray;
    procedure OnColumns(Sender: TObject);
    procedure OnRow(Sender: TObject);
    procedure OnCoordinate(RA, Dec: Double);
    procedure OnImage(Name, ImageID, URL: string);
    procedure OnTable(Name, TableID, URL: string);
    procedure OnHighlight(TableID, URL, Row: string);
    procedure OnSelection(TableID, URL: string; RowList: TStringList);
  end;

var Checks: Integer = 0;

procedure Require(Condition: Boolean; const Name: string);
begin
  if not Condition then begin WriteLn(StdErr, 'FAILED: VO/SAMP ', Name); Halt(1); end;
  Inc(Checks);
end;

procedure TLocalTable.ReadFixture;
begin
  LoadData;
end;

procedure TObserver.OnColumns(Sender: TObject);
var Index: Integer;
begin
  Require(TLocalTable(Sender).Cols = Length(TLocalTable(Sender).Columns), 'column count agrees with values');
  for Index := 0 to Length(TLocalTable(Sender).Columns) - 1 do
    Columns.Add(TLocalTable(Sender).Columns[Index]);
end;

procedure TObserver.OnRow(Sender: TObject);
var Values: TJSONArray; Index: Integer;
begin
  Values := TJSONArray.Create;
  for Index := 0 to Length(TLocalTable(Sender).DataRow) - 1 do
    Values.Add(TLocalTable(Sender).DataRow[Index]);
  Rows.Add(Values);
end;

procedure TObserver.OnCoordinate(RA, Dec: Double);
begin
  Events.Add(TJSONObject.Create(['kind', 'coord', 'ra', RA, 'dec', Dec]));
end;

procedure TObserver.OnImage(Name, ImageID, URL: string);
begin
  Events.Add(TJSONObject.Create(['kind', 'image', 'name', Name, 'id', ImageID, 'url', URL]));
end;

procedure TObserver.OnTable(Name, TableID, URL: string);
begin
  Events.Add(TJSONObject.Create(['kind', 'table', 'name', Name, 'id', TableID, 'url', URL]));
end;

procedure TObserver.OnHighlight(TableID, URL, Row: string);
begin
  Events.Add(TJSONObject.Create(['kind', 'highlight', 'id', TableID, 'url', URL, 'row', Row]));
end;

procedure TObserver.OnSelection(TableID, URL: string; RowList: TStringList);
var Values: TJSONArray; Index: Integer;
begin
  Values := TJSONArray.Create;
  for Index := 0 to RowList.Count - 1 do Values.Add(RowList[Index]);
  Events.Add(TJSONObject.Create(['kind', 'select', 'id', TableID, 'url', URL, 'rows', Values]));
end;

procedure EqualStrings(Observed, Expected: TJSONData; const Name: string);
var Index: Integer;
begin
  Require(Observed.Count = Expected.Count, Name + ' count');
  for Index := 0 to Expected.Count - 1 do
    Require(Observed.Items[Index].AsString = Expected.Items[Index].AsString,
      Name + ' item ' + IntToStr(Index) + ': observed=' + Observed.Items[Index].AsJSON +
      ' expected=' + Expected.Items[Index].AsJSON);
end;

var
  Input, Output: TStringList;
  Expected, CaseData, Event: TJSONData;
  Data, TableResult: TJSONObject;
  Tables: TJSONArray;
  Observer: TObserver;
  Table: TLocalTable;
  Client: TSampClient;
  Form: TForm;
  Root, Report, FixtureName: string;
  CaseIndex, RowIndex, EventIndex: Integer;
  Deadline: QWord;
const
  Names: array[0..4] of string = ('coord', 'image', 'table', 'highlight', 'select');
begin
  if ParamCount <> 2 then begin
    WriteLn(StdErr, 'FAILED: VO/SAMP fixture directory and output required'); Halt(2);
  end;
  Root := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  Report := ExpandFileName(ParamStr(2));
  Application.Initialize;
  Input := TStringList.Create;
  Output := TStringList.Create;
  Data := TJSONObject.Create;
  Tables := TJSONArray.Create;
  Observer := TObserver.Create;
  Observer.Events := TJSONArray.Create;
  Expected := nil;
  Form := TForm.CreateNew(nil);
  try
    Input.LoadFromFile(Root + 'expected-votable.json');
    Expected := GetJSON(Input.Text);
    Require(Expected.Count = 2, 'both recorded service fixtures present');
    for CaseIndex := 0 to Expected.Count - 1 do begin
      CaseData := Expected.Items[CaseIndex];
      FixtureName := CaseData.FindPath('file').AsString;
      Require((Pos('/', FixtureName) = 0) and (Pos('..', FixtureName) = 0), 'fixture path stays local');
      Require(CaseData.FindPath('columns').Count > 0, 'nonempty field expectations');
      Require(CaseData.FindPath('rows').Count > 0, 'nonempty row expectations');
      Observer.Columns := TJSONArray.Create;
      Observer.Rows := TJSONArray.Create;
      Table := TLocalTable.Create(nil);
      try
        Table.CachePath := Root + 'fixtures';
        Table.Datafile := FixtureName;
        Table.onColsDef := @Observer.OnColumns;
        Table.onDataRow := @Observer.OnRow;
        Table.ReadFixture;
        EqualStrings(Observer.Columns, CaseData.FindPath('columns'), FixtureName + ' columns');
        Require(Observer.Rows.Count = CaseData.FindPath('rows').Count, FixtureName + ' row count');
        for RowIndex := 0 to Observer.Rows.Count - 1 do
          EqualStrings(Observer.Rows.Items[RowIndex], CaseData.FindPath('rows').Items[RowIndex],
            FixtureName + ' row ' + IntToStr(RowIndex));
        TableResult := TJSONObject.Create;
        TableResult.Add('file', FixtureName);
        TableResult.Add('columns', Observer.Columns);
        TableResult.Add('rows', Observer.Rows);
        Tables.Add(TableResult);
        WriteLn('OK: actual VO reader ', FixtureName, ' columns=', Observer.Columns.Count,
          ' rows=', Observer.Rows.Count);
      finally
        Table.Free;
      end;
    end;
    Form.Show;
    Application.ProcessMessages;
    Client := TSampClient.Create;
    Require(CurrentStubDaemon <> nil, 'test notification transport installed');
    Require(CurrentStubDaemon.ListenPort = 0, 'transport has no listening socket');
    try
      Client.oncoordpointAtsky := @Observer.OnCoordinate;
      Client.onImageLoadFits := @Observer.OnImage;
      Client.onTableLoadVotable := @Observer.OnTable;
      Client.onTableHighlightRow := @Observer.OnHighlight;
      Client.onTableSelectRowlist := @Observer.OnSelection;
      for EventIndex := 0 to High(Names) do begin
        Input.LoadFromFile(Root + 'fixtures/samp-' + Names[EventIndex] + '.xml');
        Require(CurrentStubDaemon.Deliver(Input.Text), 'recorded notification accepted');
        Deadline := GetTickCount64 + 5000;
        while (Observer.Events.Count <= EventIndex) and (GetTickCount64 < Deadline) do begin
          Application.ProcessMessages;
          Sleep(20);
        end;
        Require(Observer.Events.Count = EventIndex + 1, 'real SAMP client callback delivered');
        Event := Observer.Events.Items[EventIndex];
        Require(Event.FindPath('kind').AsString = Names[EventIndex], 'callback kind');
      end;
      Event := Observer.Events.Items[0];
      Require(SameValue(Event.FindPath('ra').AsFloat, 12.5, 1E-12), 'coordinate RA');
      Require(SameValue(Event.FindPath('dec').AsFloat, -3.25, 1E-12), 'coordinate declination');
      Event := Observer.Events.Items[1];
      Require(Event.FindPath('name').AsString = 'Image & test', 'image entity decoding');
      Require(Event.FindPath('id').AsString = 'fixture-image', 'image identifier');
      Require(Event.FindPath('url').AsString = 'https://example.invalid/image.fits', 'image URL');
      Event := Observer.Events.Items[2];
      Require(Event.FindPath('name').AsString = 'Gaia & test', 'table entity decoding');
      Require(Event.FindPath('id').AsString = 'fixture-table', 'table identifier');
      Require(Event.FindPath('url').AsString = 'https://example.invalid/table.xml?a=1&b=2', 'table URL');
      Require(Observer.Events.Items[3].FindPath('row').AsString = '3', 'highlight row');
      Event := Observer.Events.Items[4];
      Require(Event.FindPath('rows').Count = 3, 'row selection count');
      Require(Event.FindPath('rows').Items[0].AsString = '0', 'row selection first');
      Require(Event.FindPath('rows').Items[1].AsString = '2', 'row selection second');
      Require(Event.FindPath('rows').Items[2].AsString = '7', 'row selection third');
      Client.StopHTTPServer;
      Require(CurrentStubDaemon.Stopped, 'test transport stopped');
    finally
      Client.Free;
      CurrentStubDaemon.Free;
    end;
    Data.Add('result', 'pass');
    Data.Add('checks', Checks);
    Data.Add('tables', Tables);
    Data.Add('samp_events', Observer.Events);
    Output.Text := Data.FormatJSON;
    Output.SaveToFile(Report);
    Output.LoadFromFile(Report);
    Expected.Free;
    Expected := GetJSON(Output.Text);
    if (Expected.FindPath('result').AsString <> 'pass') or
      (Expected.FindPath('checks').AsInteger <> Checks) or (Checks = 0) then
      raise Exception.Create('FAILED: VO/SAMP report did not round trip');
    WriteLn('CATOASTRO_VO_SAMP_TEST result=pass checks=', Checks,
      ' service_fixtures=', Tables.Count, ' samp_events=', Observer.Events.Count);
  finally
    Form.Free;
    Expected.Free;
    Data.Free;
    Observer.Free;
    Input.Free;
    Output.Free;
  end;
end.
