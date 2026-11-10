// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_branding;

{$mode objfpc}{$H+}

interface

const
  ProductName = 'NavCeleste';
  ProductSlug = 'navceleste';
  ProductVersion = '1.0.0-rc.5';
  ProductShortVersion = '1.0.0';
  ProductBundleVersion = '1.0.0fc5';
  ProductUpstreamVersion = '4.3-5056';
  VarObsName = ProductName + ' VarObs';
  CatGenName = ProductName + ' CatGen';
  MainBundleName = ProductName + '.app';
  VarObsBundleName = VarObsName + '.app';
  CatGenBundleName = CatGenName + '.app';
  MainExecutable = ProductSlug;
  VarObsExecutable = ProductSlug + '-varobs';
  CatGenExecutable = ProductSlug + '-catgen';
  ProductBundleID = 'io.github.pu-shd.navceleste';
  VarObsBundleID = 'io.github.pu-shd.navceleste.varobs';
  CatGenBundleID = 'io.github.pu-shd.navceleste.catgen';
  ProductHomeURL = 'https://github.com/pu-shd/navceleste';
  ProductSupportURL = 'https://github.com/pu-shd/navceleste/issues';
  ProductHelpURL = 'https://github.com/pu-shd/navceleste#readme';
  ProductReleasesURL = 'https://github.com/pu-shd/navceleste/releases';
  ProductDataDirectoryName = ProductName;
  LegacyProductName = 'SkyChart';
  LegacyDataDirectoryName = 'skychart';
  AboutContributors = ProductName + ' contributors';
  AboutCopyright = 'Copyright (C) 2026 ' + AboutContributors;
  AboutAttribution = 'Based on SkyChart / Cartes du Ciel, copyright Patrick Chevalley and contributors.';
  AboutDisclaimer = 'An independent modified version; not endorsed by the upstream authors.';
  ProductSampDescription = ProductName + ' planetarium; ' + AboutAttribution;

function ProductBuildLabel(const Revision: String): String;
function ProductUserAgent(const Version: String): String;
function ProductText(const Value: String): String;

implementation

uses SysUtils;

function ProductBuildLabel(const Revision: String): String;
begin
  Result := ProductVersion + ' ' + Revision + ' (SkyChart ' + ProductUpstreamVersion + ')';
end;

function ProductUserAgent(const Version: String): String;
begin
  Result := ProductName + '/' + Version;
end;

function ProductText(const Value: String): String;
begin
  // Applied only to product-facing translations, never to authors or notices.
  Result := StringReplace(Value, '@PRODUCT_NAME@', ProductName, [rfReplaceAll]);
  Result := StringReplace(Result, 'Cartes du Ciel', ProductName, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'Sky Charts', ProductName, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'SkyChart', ProductName, [rfReplaceAll, rfIgnoreCase]);
end;

end.
