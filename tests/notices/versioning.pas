// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program ProductVersioning;
{$mode objfpc}{$H+}
uses SysUtils, cu_branding;
var Checks: Integer = 0;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
begin
  try
    Require(ProductVersion = '1.0.0-rc.10', 'Product prerelease version');
    Require(ProductShortVersion = '1.0.0', 'Three-component display version');
    Require(ProductBundleVersion = '1.0.0fc10', 'Apple final-candidate build version');
    Require(ProductUpstreamVersion = '4.3-5065', 'Separate upstream source version');
    Require(ProductBuildLabel('g0123456789ab') = ProductVersion +
      ' g0123456789ab (SkyChart ' + ProductUpstreamVersion + ')', 'Build label preserves provenance');
    Require(ProductUserAgent(ProductVersion) = ProductName + '/' + ProductVersion,
      'Canonical product network version');
    Require(Checks = 6, 'All version vectors executed');
    WriteLn('PASS: 6 product version vectors');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
