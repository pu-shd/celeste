// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program BrandingOverlayVectors;
{$mode objfpc}{$H+}
uses SysUtils, Translations, cu_branding, cu_branding_translation;
resourcestring
  rsSkyCharts = 'Sky Charts';
  rsSkychartHome = 'Skychart homepage';
  rsOther = 'An unrelated translated message';
  rsAuthor = 'Patrick Chevalley and contributors';
var Checks: Integer = 0; Rejected: Boolean;
procedure Check(Value: Boolean; const Description: String);
begin
  Inc(Checks);
  if not Value then begin WriteLn('FAIL: ', Description); Halt(1); end;
  WriteLn('PASS: ', Description);
end;
begin
  TranslateUnitResourceStrings('brandingoverlayvectors', ParamStr(2));
  Check(rsOther = 'Un message traduit', 'baseline localized message loaded');
  ApplyProductTranslations('fr', ParamStr(1), 'brandingoverlayvectors');
  Check(rsSkyCharts = ProductName, 'localized product overlay');
  Check(rsSkychartHome = 'Page web de ' + ProductName, 'reviewed French homepage translation');
  Check(rsOther = 'Un message traduit', 'unrelated translation retained');
  Check(rsAuthor = 'Patrick Chevalley and contributors', 'author attribution retained');
  ApplyProductTranslations('ja', ParamStr(1), 'brandingoverlayvectors');
  Check(rsSkyCharts = ProductName, 'second language can be selected');
  Check(Pos('@PRODUCT_NAME@', rsSkychartHome) = 0, 'placeholder resolved');
  ApplyProductTranslations('fr', ParamStr(1), 'brandingoverlayvectors');
  ApplyProductTranslations('unknown', ParamStr(1), 'brandingoverlayvectors');
  Check(rsSkychartHome = ProductName + ' homepage', 'unknown language English fallback');
  Rejected := False;
  try ApplyProductTranslations('../outside', ParamStr(1), 'brandingoverlayvectors');
  except on E: Exception do Rejected := True; end;
  Check(Rejected, 'language traversal rejected');
  Rejected := False;
  try ApplyProductTranslations('en', ParamStr(1) + '/missing', 'brandingoverlayvectors');
  except on E: Exception do Rejected := True; end;
  Check(Rejected, 'missing required overlay rejected');
  WriteLn('PASS: ', Checks, ' translation overlay vectors');
end.
