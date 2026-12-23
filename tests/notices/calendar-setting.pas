// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program CalendarSetting;

{ On macOS the calendar's graph height is set in Date, Time, & Calendar
  (cu_setup_calendar.pas), through a hidden field the SwiftUI layout reaches
  by name on the Date & Time page. These checks guard that:
  - the field and its captions are on the page, hidden, and found by name;
  - the field shows the page's settings, and showing them changes nothing;
  - a height set through the bridge, as the SwiftUI field sets it, on a page
    that is hidden and has never been drawn, goes into the page's settings;
  - a height out of range, or not a number, keeps the nearest end of the
    range, as Setup > Calendar's field does, and the field shows it;
  - live settings see the change, so the page applies it. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, Forms, Controls, ExtCtrls, SysUtils, u_constant,
  cu_setup_calendar, cu_native_setup, cu_live_settings;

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

var
  Form: TForm;
  Page: TPanel;
  Config: Tconf_skychart;
  Setting: TCalendarSetting;
  Bridge: TSetupControls;
  Before: string;
begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  Page := TPanel.Create(Form);
  Page.Name := 'Page';
  Page.Parent := Form;
  Page.Visible := False;
  Config := Tconf_skychart.Create;
  Config.CalGraphHeight := 150;
  Setting := TCalendarSetting.Attach(Page, Config);
  Bridge := TSetupControls.Create(Page, nil);
  try
    Check(Page.FindComponent('CalGraphHeight') = Setting.Height, 'the field is found by name');
    LoadCalendarSetting(Form);
    Check(Config.CalGraphHeight = 150, 'a page without the field is left alone');
    Check(not Setting.Height.Visible, 'the field is hidden');
    Check(Bridge.Text('CalendarTab') = 'Calendar', 'the tab is named');
    Check(Bridge.Text('CalendarGroup') = 'Calendar graph setting', 'the group is named');
    Check(Bridge.Text('CalendarHeightLabel') = 'Graph height', 'the field is labelled');
    Check(Bridge.Text('CalGraphHeight') = '150', 'the field shows the page''s height');

    Config.CalGraphHeight := 300;
    LoadCalendarSetting(Page);
    Check((Bridge.Text('CalGraphHeight') = '300') and (Config.CalGraphHeight = 300),
      'showing the page''s settings changes nothing');

    Before := ControlState(Page);
    Bridge.SetText('CalGraphHeight', '250');
    Check(Config.CalGraphHeight = 250, 'a height set through the bridge goes into the settings');
    Check(ControlState(Page) <> Before, 'live settings see the change');

    Bridge.SetText('CalGraphHeight', '900');
    Check((Config.CalGraphHeight = 500) and (Bridge.Text('CalGraphHeight') = '500'),
      'a height over the range keeps the top of it');
    Bridge.SetText('CalGraphHeight', '20');
    Check((Config.CalGraphHeight = 100) and (Bridge.Text('CalGraphHeight') = '100'),
      'a height under the range keeps the bottom of it');
    Bridge.SetText('CalGraphHeight', 'tall');
    Check((Config.CalGraphHeight = 100) and (Bridge.Text('CalGraphHeight') = '100'),
      'a height that is not a number keeps the bottom of the range');
  finally
    Bridge.Free;
    Form.Free;
    Config.Free;
  end;
  WriteLn('PASS: ', Checks, ' calendar setting checks');
end.
