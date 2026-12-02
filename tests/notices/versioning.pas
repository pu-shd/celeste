// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program ProductVersioning;
{$mode objfpc}{$H+}
uses SysUtils, cu_branding, cu_update_artifact;
const
  Asset = 'celeste-1.0.0-rc.12-macos-arm64.dmg';
  Digest = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
var Checks: Integer = 0;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
begin
  try
    Require(ProductVersion = '1.0.0-rc.12', 'Product prerelease version');
    Require(ProductShortVersion = '1.0.0', 'Three-component display version');
    Require(ProductBundleVersion = '1.0.0fc12', 'Apple final-candidate build version');
    Require(ProductUpstreamVersion = '4.3-5065', 'Separate upstream source version');
    Require(ProductBuildLabel('g0123456789ab') = ProductVersion +
      ' g0123456789ab (SkyChart ' + ProductUpstreamVersion + ')', 'Build label preserves provenance');
    Require(ProductUserAgent(ProductVersion) = ProductName + '/' + ProductVersion,
      'Canonical product network version');
    Require(ProductReleaseNotesURL = ProductReleasesURL + '/tag/v' + ProductVersion,
      'Help points to the installed release');
    Require(UpdateArtifactPrefix(ProductVersion) + '.dmg' = Asset, 'canonical candidate asset');
    Require(UpdateArtifactPrefix('1.0.0') = 'celeste-1.0.0-macos-arm64', 'stable asset');
    Require(UpdateArtifactPrefix('1.0.0-rc.256') = '', 'invalid candidate number');
    Require(UpdateArtifactPrefix('1.0.0/other') = '', 'unexpected suffix');
    Require(UpdateArtifactPrefix('1.00.0') = '', 'invalid numeric padding');
    Require(UpdateArtifactPrefix('') = '', 'empty version');
    Require(ReadUpdateChecksum(UpperCase(Digest) + '  ' + Asset, Asset) = Digest,
      'select and normalize the disk image digest');
    Require(ReadUpdateChecksum(Digest + '  unrelated.dmg', Asset) = '', 'no matching checksum');
    Require(ReadUpdateChecksum('g' + Copy(Digest, 2, 63) + '  ' + Asset, Asset) = '',
      'malformed checksum');
    Require(ReadUpdateChecksum(Digest + '  ' + Asset + LineEnding + Digest + '  ' + Asset,
      Asset) = '', 'duplicate checksum');
    if Checks <> 17 then raise Exception.Create('Incomplete version and download vectors');
    WriteLn('PASS: ', Checks, ' product version and download vectors');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
