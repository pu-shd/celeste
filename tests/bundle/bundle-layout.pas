// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program bundle_layout;
{$mode objfpc}{$H+}
uses SysUtils, cu_branding;

procedure Require(Condition: Boolean; const Detail: String);
begin
  if not Condition then
  begin
    WriteLn(StdErr, Detail);
    Halt(1);
  end;
end;

var
  Root, Contents, Helper: String;
begin
  Root := ExpandFileName(ParamStr(1));
  Contents := Root + '/Renamed Celeste.app/Contents';
  Helper := Contents + '/Helpers/Celeste VarObs.app/Contents/MacOS/celeste-varobs';
  Require(FindCelesteBundleContents(Root + '/legacy/Contents/MacOS/celeste') = '',
    'plain executables must keep the legacy path');
  Require(FindCelesteBundleContents(Contents + '/MacOS/celeste') = '',
    'legacy app bundles without embedded data keep the legacy path');
  Require(ForceDirectories(Contents + '/Resources/data/constellation'), 'create resources');
  Require(FindCelesteBundleContents(Contents + '/MacOS/celeste') = Contents,
    'the main executable finds resources in a relocated or renamed application');
  Require(FindCelesteBundleContents(Helper) = Contents,
    'a nested application finds the parent application resources');
  Require(ForceDirectories(Root + '/False/Contents/Resources/data/constellation'),
    'create non-bundle resources');
  Require(FindCelesteBundleContents(Root + '/False/Contents/MacOS/celeste') = '',
    'directories named Contents must belong to an application bundle');
  WriteLn('4 bundle layout checks passed');
end.
