// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program swift_toolbar;

{ Checks cu_swift_toolbar with and without the Swift object linked in. Without it,
  Celeste must keep its Pascal toolbar controls. With it, each SwiftUI control must
  stay attached to its host panel across reparenting, and user edits must reach the
  Pascal events. Only Return searches: moving the toolbar to another chart tab ends
  editing in the search box, and that once searched again in the new chart. }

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

function FindTextField(View: NSView): NSTextField;
var
  I: Integer;
begin
  Result := nil;
  if View = nil then
    Exit;
  if View.isKindOfClass(NSTextField) and NSTextField(View).isEditable then
    Exit(NSTextField(View));
  for I := 0 to View.subviews.count - 1 do
  begin
    Result := FindTextField(NSView(View.subviews.objectAtIndex(I)));
    if Result <> nil then
      Exit;
  end;
end;

procedure Settle;
var
  I: Integer;
begin
  for I := 1 to 20 do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
end;

function Attached(Host: TSwiftHostPanel): Boolean;
begin
  Result := (Host.Content <> nil) and (Host.Content.superview <> nil);
end;

var
  Form, OtherForm: TForm;
  Field: NSTextField;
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

      // Typing in the search box, then switching chart tabs, moves the box to the
      // other tab's window. That ends editing without Return and must not search.
      Form.SetBounds(100, 100, 600, 200);
      Form.Show;
      Swift.SearchHost.Parent := Form;
      Swift.SearchHost.HandleNeeded;
      Settle;
      Field := FindTextField(Swift.SearchHost.Content);
      if Field = nil then
        Fail(13, 'the search box has an editable text field');
      Field.window.makeFirstResponder(Field);
      // Typed text, so the SwiftUI binding sees it.
      Field.currentEditor.selectAll(nil);
      NSTextView(Field.currentEditor).insertText(NSStr('Jupiter'));
      Settle;
      Recorder.Searches.Clear;
      OtherForm := TForm.CreateNew(Form);
      OtherForm.SetBounds(140, 140, 600, 200);
      OtherForm.Show;
      Swift.SearchHost.Parent := OtherForm;
      Swift.SearchHost.HandleNeeded;
      Settle;
      Field.window.makeFirstResponder(nil);
      Settle;
      if Recorder.Searches.Count <> 0 then
        Fail(14, 'leaving the search box without Return searched: ' +
          Recorder.Searches.CommaText);

      // Return still searches. The event goes through the application's queue,
      // as a key press does, so the search box sees it as the current event.
      NSApp.activateIgnoringOtherApps(True);
      OtherForm.BringToFront;
      Settle;
      Field.window.makeKeyAndOrderFront(nil);
      Field.window.makeFirstResponder(Field);
      // Typed text, so the SwiftUI binding sees it.
      Field.currentEditor.selectAll(nil);
      NSTextView(Field.currentEditor).insertText(NSStr('Saturn'));
      Settle;
      NSApp.postEvent_atStart(NSEvent.keyEventWithType_location_modifierFlags_timestamp_windowNumber_context_characters_charactersIgnoringModifiers_isARepeat_keyCode(
        NSKeyDown, NSMakePoint(0, 0), 0, 0, Field.window.windowNumber, nil,
        NSStr(#13), NSStr(#13), False, 36), False);
      Settle;
      if Recorder.Searches.CommaText <> 'Saturn' then
        Fail(15, 'Return in the search box searches: ' + Recorder.Searches.CommaText);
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
