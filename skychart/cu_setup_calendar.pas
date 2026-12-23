// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_setup_calendar;

{ On macOS, with the SwiftUI Setup windows, the calendar's one setting, the
  height of its graphs, is set in Date, Time, & Calendar rather than in a
  window of its own. The Date & Time page (fu_config_time) has no field for
  it, so this unit adds one, hidden, with its captions, for the SwiftUI
  layout to reach by name. The page's own chart settings hold the value, so
  applying the page applies it, and the page's live settings see the field
  change. Linux, and macOS without the Swift object, keep Setup > Calendar. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, cdcEdits, u_constant;

type
  TCalendarSetting = class(TComponent)
  private
    FConfig: Tconf_skychart;
    FHeight: TLongEdit;
    FLoading: Boolean;
    procedure HeightChange(Sender: TObject);
    function AddLabel(Page: TWinControl; const AName, ACaption: string): TLabel;
  public
    { Adds the hidden fields to Page, owned by it so they are found by
      name, for Config's graph height. Config must outlive Page. }
    constructor Attach(Page: TWinControl; Config: Tconf_skychart); reintroduce;
    { Shows Config's graph height; call once the page's settings are set. }
    procedure Load;
    property Height: TLongEdit read FHeight;
  end;

{ Shows the page's graph height, when the field was added to Page. }
procedure LoadCalendarSetting(Page: TWinControl);

implementation

uses
  u_translation;

constructor TCalendarSetting.Attach(Page: TWinControl; Config: Tconf_skychart);
begin
  inherited Create(Page);
  Name := 'CalendarSetting';
  FConfig := Config;
  AddLabel(Page, 'CalendarTab', rsCalendar);
  AddLabel(Page, 'CalendarGroup', rsCalendarGrap);
  AddLabel(Page, 'CalendarHeightLabel', rsGraphHeight);
  FHeight := TLongEdit.Create(Page);
  FHeight.Name := 'CalGraphHeight';
  FHeight.Visible := False;
  // The range Setup > Calendar allows.
  FHeight.MinValue := 100;
  FHeight.MaxValue := 500;
  FHeight.Parent := Page;
  FHeight.OnChange := @HeightChange;
  Load;
end;

function TCalendarSetting.AddLabel(Page: TWinControl; const AName, ACaption: string): TLabel;
begin
  Result := TLabel.Create(Page);
  Result.Name := AName;
  Result.Caption := ACaption;
  Result.Visible := False;
  Result.Parent := Page;
end;

procedure LoadCalendarSetting(Page: TWinControl);
var
  C: TComponent;
begin
  C := Page.FindComponent('CalendarSetting');
  if C is TCalendarSetting then
    TCalendarSetting(C).Load;
end;

procedure TCalendarSetting.Load;
begin
  FLoading := True;
  try
    FHeight.Value := FConfig.CalGraphHeight;
  finally
    FLoading := False;
  end;
end;

procedure TCalendarSetting.HeightChange(Sender: TObject);
begin
  if FLoading then
    Exit;
  // Out of range, or not a number, keeps the nearest end of the range, and
  // the field shows what was kept.
  FConfig.CalGraphHeight := FHeight.Value;
  if FHeight.Text <> IntToStr(FConfig.CalGraphHeight) then
    Load;
end;

end.
