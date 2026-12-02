// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_branding;

{$mode objfpc}{$H+}

interface

const
  ProductName = 'Celeste';
  ProductSlug = 'celeste';
  ProductVersion = '1.0.0-rc.12';
  ProductShortVersion = '1.0.0';
  ProductBundleVersion = '1.0.0fc12';
  ProductUpstreamVersion = '4.3-5065';
  VarObsName = ProductName + ' VarObs';
  CatGenName = ProductName + ' CatGen';
  MainBundleName = ProductName + '.app';
  VarObsBundleName = VarObsName + '.app';
  CatGenBundleName = CatGenName + '.app';
  MainExecutable = ProductSlug;
  VarObsExecutable = ProductSlug + '-varobs';
  CatGenExecutable = ProductSlug + '-catgen';
  ProductBundleID = 'io.github.pu-shd.celeste';
  VarObsBundleID = 'io.github.pu-shd.celeste.varobs';
  CatGenBundleID = 'io.github.pu-shd.celeste.catgen';
  ProductHomeURL = 'https://github.com/pu-shd/celeste';
  ProductSupportURL = 'https://github.com/pu-shd/celeste/issues';
  ProductHelpURL = 'https://github.com/pu-shd/celeste#readme';
  ProductReleasesURL = 'https://github.com/pu-shd/celeste/releases';
  ProductLicenseURL = ProductHomeURL + '/blob/main/LICENSES/GPL-3.0-or-later.txt';
  UpstreamProjectName = 'SkyChart / Cartes du Ciel';
  ProductDataDirectoryName = ProductName;
  PreviousProductName = 'NavCeleste';
  LegacyProductName = 'SkyChart';
  LegacyDataDirectoryName = 'skychart';
  AboutContributors = ProductName + ' contributors';
  AboutCopyright = 'Copyright (C) 2026 ' + AboutContributors;
  AboutAttribution = 'Based on SkyChart / Cartes du Ciel, copyright Patrick Chevalley and contributors.';
  AboutDisclaimer = 'An independent modified version; not endorsed by the upstream authors.';
  ProductSampDescription = ProductName + ' planetarium; ' + AboutAttribution;

function FindCelesteBundleContents(const ExecutablePath: String): String;
function ProductBuildLabel(const Revision: String): String;
function ProductReleaseNotesURL: String;
function ProductUserAgent(const Version: String): String;
function ProductText(const Value: String): String;

implementation

uses SysUtils;

function FindCelesteBundleContents(const ExecutablePath: String): String;
var
  Directory, Parent, Resources: String;
begin
  Result := '';
  Directory := ExtractFileDir(ExpandFileName(ExecutablePath));
  Parent := ExtractFileDir(Directory);
  while Parent <> Directory do
  begin
    if (ExtractFileName(Directory) = 'Contents') and
       (CompareText(ExtractFileExt(Parent), '.app') = 0) then
    begin
      Resources := IncludeTrailingPathDelimiter(Directory) + 'Resources/data/constellation';
      if DirectoryExists(Resources) then
        Exit(Directory);
    end;
    Directory := Parent;
    Parent := ExtractFileDir(Directory);
  end;
end;

function ProductBuildLabel(const Revision: String): String;
begin
  Result := ProductVersion + ' ' + Revision + ' (SkyChart ' + ProductUpstreamVersion + ')';
end;

function ProductReleaseNotesURL: String;
begin
  Result := ProductReleasesURL + '/tag/v' + ProductVersion;
end;

function ProductUserAgent(const Version: String): String;
begin
  Result := ProductName + '/' + Version;
end;

function ProductText(const Value: String): String;
begin
  // Applied only to product-facing translations, never to authors or notices.
  Result := StringReplace(Value, '@PRODUCT_NAME@', ProductName, [rfReplaceAll]);
  Result := StringReplace(Result, PreviousProductName, ProductName, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'Cartes du Ciel', ProductName, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'Sky Charts', ProductName, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'SkyChart', ProductName, [rfReplaceAll, rfIgnoreCase]);
end;

end.
