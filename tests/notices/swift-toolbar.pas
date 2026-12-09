// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program swift_toolbar;

{ Checks cu_swift_toolbar with and without the Swift object linked in. Without it,
  Celeste must keep its Pascal toolbar controls. With it, each SwiftUI control must
  stay attached to its host panel across reparenting, and user edits must reach the
  Pascal events. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, Classes, SysUtils, Controls, ExtCtrls, CocoaAll, cu_swift_toolbar;

type
  TRecorder = class
    Searches: TStringList;
    Steps, Units: string;
    constructor Create;
    destructor Destroy; override;
    procedure Search(const Text: string);
    procedure Step(Value: Integer);
    procedure UnitChanged(Value: Integer);
  end;

constructor TRecorder.Create;
begin
  Searches := TStringList.Create;
end;

destructor TRecorder.Destroy;
begin
  Searches.Free;
  inherited Destroy;
end;

procedure TRecorder.Search(const Text: string);
begin
  Searches.Add(Text);
end;

procedure TRecorder.Step(Value: Integer);
begin
  Steps := Steps + IntToStr(Value) + ';';
end;

procedure TRecorder.UnitChanged(Value: Integer);
begin
  Units := Units + IntToStr(Value) + ';';
end;

procedure Fail(Code: Integer; const Message: string);
begin
  WriteLn('FAILED: ', Message);
  Halt(Code);
end;

function Attached(Host: TSwiftHostPanel): Boolean;
begin
  Result := (Host.Content <> nil) and (Host.Content.superview <> nil);
end;

var
  Form: TForm;
  Hidden, Bar: TPanel;
  Swift: TSwiftToolbarControls;
  Recorder: TRecorder;
  Items: TStringList;
  Linked: Boolean;

begin
  Application.Initialize;
  Linked := NSClassFromString(NSStr('CDCToolbarModel')) <> nil;
  Form := TForm.CreateNew(nil);
  Recorder := TRecorder.Create;
  Items := TStringList.Create;
  try
    Hidden := TPanel.Create(Form);
    // A form control already has this name, as in Celeste.
    Hidden.Name := 'quicksearch';
    Hidden.Parent := Form;
    Bar := TPanel.Create(Form);
    Bar.Parent := Form;
    Form.HandleNeeded;

    Swift := CreateSwiftToolbarControls(Hidden, 'quicksearch', 'TimeValPanel', 'TimeU',
      'Search', 'Search help',
      'Time', 'Time units', 170, 84, 130, 30);
    if not Linked then
    begin
      if Swift <> nil then
        Fail(1, 'no SwiftUI controls without the Swift object');
      WriteLn('PASS: without the Swift object the Pascal toolbar controls stay');
      Exit;
    end;
    if Swift = nil then
      Fail(2, 'SwiftUI controls are created when Swift is linked in');
    try
      Swift.OnSearch := @Recorder.Search;
      Swift.OnTimeStep := @Recorder.Step;
      Swift.OnTimeUnit := @Recorder.UnitChanged;

      // The toolbar editor moves controls between containers; the view must follow.
      Swift.SearchHost.HandleNeeded;
      if not Attached(Swift.SearchHost) then
        Fail(3, 'search view attaches to its host');
      Swift.SearchHost.Parent := Bar;
      Swift.SearchHost.HandleNeeded;
      if not Attached(Swift.SearchHost) then
        Fail(4, 'search view stays attached after reparenting');
      Swift.TimeStepHost.Parent := Bar;
      Swift.TimeUnitHost.Parent := Bar;
      Swift.TimeStepHost.HandleNeeded;
      Swift.TimeUnitHost.HandleNeeded;
      if not Attached(Swift.TimeStepHost) or not Attached(Swift.TimeUnitHost) then
        Fail(5, 'time views attach to their hosts');

      // The toolbar editor finds controls by name and narrows the search box.
      if (Swift.SearchHost.Name <> 'quicksearch') or
        (Swift.TimeStepHost.Name <> 'TimeValPanel') or (Swift.TimeUnitHost.Name <> 'TimeU') then
        Fail(11, 'hosts take the names of the Pascal controls they replace');
      if (Swift.SearchHost.Caption <> '') or (Swift.TimeStepHost.Caption <> '') or
        (Swift.TimeUnitHost.Caption <> '') then
        Fail(12, 'hosts draw no caption behind the SwiftUI view');
      Swift.SearchHost.Width := 90;

      Swift.SetRowHeight(36);
      if (Swift.SearchHost.Height <> 36) or (Swift.TimeStepHost.Height <> 36) or
        (Swift.TimeUnitHost.Height <> 36) then
        Fail(6, 'hosts take the toolbar row height so controls centre in the row');
      if Swift.SearchHost.Width <> 170 then
        Fail(7, 'search host keeps its width');

      Swift.SubmitSearch('  M31 ');
      if Recorder.Searches.CommaText <> 'M31' then
        Fail(8, 'search reaches Pascal trimmed: ' + Recorder.Searches.CommaText);

      Swift.SetTimeStep(1);
      Swift.StepBy(-1);
      Swift.StepBy(1);
      if Recorder.Steps <> '-1;1;' then
        Fail(9, 'steps skip zero and reach Pascal: ' + Recorder.Steps);

      Items.CommaText := 'Hour,Minute,Second';
      Swift.SetTimeUnits(Items, 0);
      Swift.SelectUnit(2);
      Swift.SelectUnit(2);
      if Recorder.Units <> '2;' then
        Fail(10, 'unit change reaches Pascal once: ' + Recorder.Units);

      Swift.SetHistory(Items);
      Swift.EndStepEditing;
    finally
      Swift.Free;
    end;
    WriteLn('PASS: SwiftUI toolbar controls stay attached and reach Pascal');
  finally
    Items.Free;
    Recorder.Free;
    Form.Free;
  end;
end.
