// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program BrandingVectors;
{$mode objfpc}{$H+}
uses SysUtils, cu_branding;
var Checks: Integer = 0;
procedure Check(Condition: Boolean; const MessageText: String);
begin
  Inc(Checks);
  if not Condition then begin WriteLn('FAIL: ', MessageText); Halt(1); end;
  WriteLn('PASS: ', MessageText);
end;
begin
  Check(MainBundleName = ProductName + '.app', 'main bundle name');
  Check(VarObsBundleName = VarObsName + '.app', 'varobs bundle name');
  Check(CatGenBundleName = CatGenName + '.app', 'catgen bundle name');
  Check(MainExecutable = ProductSlug, 'main executable');
  Check(VarObsExecutable <> MainExecutable, 'distinct varobs executable');
  Check(CatGenExecutable <> MainExecutable, 'distinct catgen executable');
  Check(CatGenExecutable <> VarObsExecutable, 'distinct companion executables');
  Check(ProductName = 'NavCeleste', 'canonical product name');
  Check(ProductBundleID <> VarObsBundleID, 'distinct main and varobs IDs');
  Check(ProductBundleID <> CatGenBundleID, 'distinct main and catgen IDs');
  Check(VarObsBundleID <> CatGenBundleID, 'distinct companion IDs');
  Check(ProductUserAgent('1.0-test') = ProductName + '/1.0-test', 'network identity');
  Check(ProductText('Skychart homepage') = ProductName + ' homepage', 'English overlay');
  Check(ProductText('Cartes du Ciel') = ProductName, 'French overlay');
  Check(ProductText('Sky Charts') = ProductName, 'spaced product overlay');
  Check(ProductText('Patrick Chevalley and contributors') =
    'Patrick Chevalley and contributors', 'upstream authors retained');
  Check(Pos('Patrick Chevalley', AboutAttribution) > 0, 'About attribution');
  Check(Pos('not endorsed', AboutDisclaimer) > 0, 'independence statement');
  Check(Pos('/issues', ProductSupportURL) > 0, 'source and support requests');
  Check(ProductDataDirectoryName = ProductName, 'private directory identity');
  WriteLn('PASS: ', Checks, ' branding vectors');
end.
