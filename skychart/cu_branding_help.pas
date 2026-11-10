// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_branding_help;
{$mode objfpc}{$H+}
interface
uses Classes, HelpIntfs, LazHelpIntf, LazHelpHTML_fix;
type
  TProductHelpDatabase = class(THTMLHelpDatabase)
    function ShowURL(const URL, Title: String; var ErrMsg: String): TShowHelpResult; override;
  end;
procedure UseProductHelpDatabase(var Database: THTMLHelpDatabase);
implementation
uses cu_branding;
function TProductHelpDatabase.ShowURL(const URL, Title: String;
  var ErrMsg: String): TShowHelpResult;
begin
  if GetEffectiveBaseURL = ProductHelpURL then
    Result := inherited ShowURL(ProductHelpURL, Title, ErrMsg)
  else
    Result := inherited ShowURL(URL, Title, ErrMsg);
end;
procedure UseProductHelpDatabase(var Database: THTMLHelpDatabase);
var
  Replacement: TProductHelpDatabase;
  ComponentName, DatabaseID: String;
  Registered: Boolean;
begin
  if Database is TProductHelpDatabase then Exit;
  ComponentName := Database.Name;
  DatabaseID := Database.ID;
  Registered := Database.AutoRegister;
  Replacement := TProductHelpDatabase.Create(Database.Owner);
  Replacement.OnFindViewer := Database.OnFindViewer;
  Database.Free;
  Database := Replacement;
  Database.Name := ComponentName;
  Database.ID := DatabaseID;
  Database.AutoRegister := Registered;
end;
end.
