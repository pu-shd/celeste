// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program BundleIconRestoration;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
uses Interfaces, Forms, Graphics, SysUtils, CocoaAll;
{$R ../../skychart/cdc.res}
var
  Checks: Integer = 0;
  DefaultData: NSData;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
  WriteLn('PASS: ', Description);
end;
begin
  try
    Application.Initialize;
    Require(not Application.Icon.Empty, 'Lazarus loaded the embedded MAINICON');
    Application.Icon.Clear;
    DefaultData := NSApplication.sharedApplication.applicationIconImage.TIFFRepresentation;
    if DefaultData = nil then raise Exception.Create('missing native default bundle icon');
    DefaultData.retain;
    Application.Icon.LoadFromResourceName(HInstance, 'MAINICON');
    Require(not NSApplication.sharedApplication.applicationIconImage.TIFFRepresentation.isEqualToData(DefaultData),
      'embedded MAINICON overrides the native default');
    if ParamStr(1) <> '--without-restore' then Application.Icon.Clear;
    Require(Application.Icon.Empty, 'embedded icon was cleared');
    Require(NSApplication.sharedApplication.applicationIconImage.TIFFRepresentation.isEqualToData(DefaultData),
      'Cocoa restored its default bundle icon without changing pixels');
    DefaultData.release;
    if Checks <> 4 then raise Exception.Create('incomplete Cocoa icon restoration checks');
    WriteLn('PASS: 4 Cocoa bundle icon restoration checks');
  except
    on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end;
  end;
end.
