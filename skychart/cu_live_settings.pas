// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_live_settings;

{ On macOS a settings window has no OK, Apply or Cancel buttons: each change
  takes effect as it is made, and the close button or Escape closes the
  window. (Command-W cannot: while a Lazarus window is modal the main menu,
  which owns that shortcut, ignores it.) The Setup windows already keep each change in their
  own copy of the settings and copy it to the chart through Apply, which
  does the same work as OK. TLiveSettings hides the button bar and presses
  Apply for the user.

  It finds changes by comparing what the window's controls show: text,
  check marks, selections, slider positions, grid cells and color swatches.
  A change is applied once the controls have stayed the same for one poll,
  so typing a number applies it when the typing pauses, not at each key.
  Closing the window applies a change that was not applied yet. A window
  whose Apply also does something that must happen once, such as
  Observatory saving the site to the favorites, passes that as Done: it
  runs at close when anything changed, and Apply runs while editing. Labels are
  left out: they also show hover readouts and help text, which are not
  settings. }

{$mode objfpc}{$H+}

interface

uses Classes, Controls, Forms, ExtCtrls, StdCtrls, LCLType;

const
  LiveSettingsInterval = 400;

{ A text that changes when a setting shown by Control or its children
  changes. }
function ControlState(Control: TControl): string;

type
  TLiveSettings = class(TComponent)
  private
    FForm: TCustomForm;
    FButtonBar: TControl;
    FApply, FDone: TNotifyEvent;
    FTimer: TTimer;
    FShown, FApplied, FLast: string;
    FApplyCount, FDoneCount: Integer;
    FOldShow: TNotifyEvent;
    FOldClose: TCloseEvent;
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure Tick(Sender: TObject);
    procedure KeyDownBefore(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DoApply;
  public
    { Hides ButtonBar, whose buttons are the window's OK, Apply, Cancel and
      Help, and calls Apply for each change. Done, when given, replaces the
      last Apply at close. The object belongs to Form and is freed with it. }
    constructor Attach(Form: TCustomForm; ButtonBar: TControl; Apply: TNotifyEvent;
      Done: TNotifyEvent = nil);
    destructor Destroy; override;
    { Takes the shown settings as already applied. Showing the form does it. }
    procedure Reset;
    { One poll: applies a change once the controls have stopped changing. }
    procedure Poll;
    { At close: Done when anything changed since the form was shown, else
      Apply for a change that was not applied yet. Closing the form does it. }
    procedure Flush;
    property ApplyCount: Integer read FApplyCount;
    property DoneCount: Integer read FDoneCount;
    property Timer: TTimer read FTimer;
  end;

{ True when Key and Shift close a settings window: Escape. }
function IsCloseKey(Key: Word; Shift: TShiftState): Boolean;

implementation

uses SysUtils, Graphics, Grids, CheckLst, ComCtrls;

function FontState(Font: TFont): string;
begin
  Result := Font.Name + '/' + IntToStr(Font.Size) + '/' +
    IntToStr(Integer(Font.Style)) + '/' + IntToStr(Font.Color);
end;

function OwnState(Control: TControl): string;
var
  Index, Col, Row: Integer;
  Grid: TCustomStringGrid;
begin
  Result := '';
  if Control is TCustomEdit then
    Result := TCustomEdit(Control).Text + #1 + FontState(TCustomEdit(Control).Font)
  else if Control is TCustomCheckBox then
    Result := IntToStr(Ord(TCustomCheckBox(Control).State))
  else if Control is TCustomComboBox then
    Result := IntToStr(TCustomComboBox(Control).ItemIndex) + #1 + TCustomComboBox(Control).Text
  else if Control is TCustomRadioGroup then
    Result := IntToStr(TCustomRadioGroup(Control).ItemIndex)
  else if Control is TCustomCheckGroup then
  begin
    for Index := 0 to TCustomCheckGroup(Control).Items.Count - 1 do
      Result := Result + IntToStr(Ord(TCustomCheckGroup(Control).Checked[Index]));
  end
  else if Control is TCustomCheckListBox then
  begin
    for Index := 0 to TCustomCheckListBox(Control).Count - 1 do
      Result := Result + IntToStr(Ord(TCustomCheckListBox(Control).State[Index]));
    Result := Result + #1 + IntToStr(TCustomCheckListBox(Control).ItemIndex);
  end
  else if Control is TCustomListBox then
    // Its items too: Solar System's ephemeris order is a list the page's
    // buttons add to, delete from and reorder.
    Result := IntToStr(TCustomListBox(Control).ItemIndex) + #1 +
      TCustomListBox(Control).Items.Text
  else if Control is TCustomTrackBar then
    Result := IntToStr(TCustomTrackBar(Control).Position)
  else if Control is TCustomScrollBar then
    Result := IntToStr(TCustomScrollBar(Control).Position)
  else if Control is TCustomListView then
  begin
    for Index := 0 to TCustomListView(Control).Items.Count - 1 do
      Result := Result + IntToStr(Ord(TCustomListView(Control).Items[Index].Checked)) +
        TCustomListView(Control).Items[Index].Caption + #1;
  end
  else if Control is TCustomStringGrid then
  begin
    Grid := TCustomStringGrid(Control);
    for Row := 0 to Grid.RowCount - 1 do
      for Col := 0 to Grid.ColCount - 1 do
        Result := Result + Grid.Cells[Col, Row] + #1;
  end
  else if Control is TShape then
    Result := IntToStr(TShape(Control).Brush.Color) + '/' + IntToStr(TShape(Control).Pen.Color)
  else if Control is TCustomPanel then
    Result := IntToStr(Control.Color);
end;

function ControlState(Control: TControl): string;
var
  Index: Integer;
  Parts: TStringList;
begin
  Parts := TStringList.Create;
  try
    Parts.Add(Control.Name + '=' + OwnState(Control));
    if Control is TWinControl then
      for Index := 0 to TWinControl(Control).ControlCount - 1 do
        Parts.Add(ControlState(TWinControl(Control).Controls[Index]));
    Result := Parts.Text;
  finally
    Parts.Free;
  end;
end;

function IsCloseKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := (Key = VK_ESCAPE) and (Shift = []);
end;

constructor TLiveSettings.Attach(Form: TCustomForm; ButtonBar: TControl; Apply: TNotifyEvent;
  Done: TNotifyEvent);
var
  Index: Integer;
begin
  inherited Create(Form);
  FForm := Form;
  FApply := Apply;
  FDone := Done;
  if ButtonBar is TWinControl then
    for Index := 0 to TWinControl(ButtonBar).ControlCount - 1 do
      if TWinControl(ButtonBar).Controls[Index] is TCustomButton then
        with TCustomButton(TWinControl(ButtonBar).Controls[Index]) do
        begin
          // Return and Escape must not press a hidden OK or Cancel.
          Default := False;
          Cancel := False;
        end;
  FButtonBar := ButtonBar;
  ButtonBar.Visible := False;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := LiveSettingsInterval;
  FTimer.OnTimer := @Tick;
  FOldShow := TForm(Form).OnShow;
  FOldClose := TForm(Form).OnClose;
  TForm(Form).OnShow := @FormShow;
  TForm(Form).OnClose := @FormClose;
  Application.AddOnKeyDownBeforeHandler(@KeyDownBefore);
end;

destructor TLiveSettings.Destroy;
begin
  Application.RemoveOnKeyDownBeforeHandler(@KeyDownBefore);
  inherited Destroy;
end;

procedure TLiveSettings.Reset;
begin
  FShown := ControlState(FForm);
  FApplied := FShown;
  FLast := FShown;
end;

procedure TLiveSettings.DoApply;
begin
  Inc(FApplyCount);
  if Assigned(FApply) then
    FApply(FForm);
end;

procedure TLiveSettings.Poll;
var
  State: string;
begin
  if not FForm.Visible then
    Exit;
  State := ControlState(FForm);
  if (State <> FApplied) and (State = FLast) then
  begin
    FApplied := State;
    DoApply;
  end;
  FLast := State;
end;

procedure TLiveSettings.Flush;
var
  State: string;
begin
  State := ControlState(FForm);
  if Assigned(FDone) then
  begin
    if State <> FShown then
    begin
      Inc(FDoneCount);
      FDone(FForm);
    end;
  end
  else if State <> FApplied then
    DoApply;
  FShown := State;
  FApplied := State;
  FLast := State;
end;

procedure TLiveSettings.FormShow(Sender: TObject);
begin
  if Assigned(FOldShow) then
    FOldShow(Sender);
  // Code that borrows the window, such as Update > Comet on Solar System,
  // shows the bar again as it finishes; each showing hides it.
  FButtonBar.Visible := False;
  Reset;
  FTimer.Enabled := True;
end;

procedure TLiveSettings.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  FTimer.Enabled := False;
  Flush;
  if Assigned(FOldClose) then
    FOldClose(Sender, CloseAction);
end;

procedure TLiveSettings.Tick(Sender: TObject);
begin
  Poll;
end;

procedure TLiveSettings.KeyDownBefore(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if FForm.Visible and (Screen.ActiveCustomForm = FForm) and IsCloseKey(Key, Shift) then
  begin
    Key := 0;
    FForm.Close;
  end;
end;

end.
