// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program swift_settings_fallback;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, CocoaAll, cu_sparkle_updates;

var
  Windows: NSArray;
  Window: NSWindow;
  Index: NSUInteger;
  Found: Boolean;

begin
  Application.Initialize;
  if NSClassFromString(NSStr('CDCSettingsWindow')) <> nil then
    Halt(1);
  ShowSparkleSettings;
  Windows := NSApp.windows;
  Index := 0;
  Found := False;
  while (Index < Windows.count) and not Found do
  begin
    Window := NSWindow(Windows.objectAtIndex(Index));
    Found := Window.isVisible and Window.title.isEqualToString(NSStr('Settings'));
    Inc(Index);
  end;
  if not Found then
    Halt(2);
  WriteLn('PASS: native Settings remains available without linking Swift');
end.
