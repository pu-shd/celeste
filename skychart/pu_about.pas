{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
unit pu_about;

{$MODE Delphi}{$H+}

{
Copyright (C) 2002 Patrick Chevalley

http://www.ap-i.net
pch@ap-i.net

This program is free software; you can redistribute it and/or
modify it under the terms of the GNU General Public License
as published by the Free Software Foundation; either version 2
of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
}
interface

uses
  Forms, Controls, StdCtrls, Classes;

type
  Tf_about = class(TForm)
    TitleLabel: TLabel;
    VersionLabel: TLabel;
    AttributionLabel: TLabel;
    CreditsMemo: TMemo;
    LicenseButton: TButton;
    ScriptCredit: TLabel;
    ScriptWebsite: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure LicenseClick(Sender: TObject);
    procedure ScriptCreditClick(Sender: TObject);
  public
    procedure SetLang;
  end;

var
  f_about: Tf_about;

implementation

uses
  cu_optionalstars_ui, cu_branding, u_help, u_translation, u_constant, u_util, UScaleDPI;

{$R *.lfm}

const
  PascalScriptCreditLine = 'made using RemObjects Pascal Script';
  PascalScriptWebsite = 'https://www.remobjects.com/ps.aspx';

procedure Tf_about.ScriptCreditClick(Sender: TObject);
begin
  ExecuteFile(PascalScriptWebsite);
end;

procedure Tf_about.LicenseClick(Sender: TObject);
begin
  ExecuteFile(ProductLicenseURL);
end;

procedure Tf_about.SetLang;
begin
  Caption := rsAbout + ' ' + ProductName;
  TitleLabel.Caption := ProductName;
  VersionLabel.Caption := rsVersion + blank + ProductBuildLabel(RevisionStr);
  AttributionLabel.Caption := AboutAttribution;
  LicenseButton.Caption := rsLicenseAgree + Ellipsis;
  ScriptCredit.Caption := PascalScriptCreditLine;
  ScriptWebsite.Caption := PascalScriptWebsite;
  CreditsMemo.Text := AboutCopyright + crlf + crlf +
    UpstreamProjectName + ' — ' + rsAuthors + crlf + cdcauthors + crlf + crlf +
    rsTranslator + crlf + rsCDCTranslator + crlf + crlf + AboutDisclaimer;
  AppendOptionalHipCredit(CreditsMemo, PrivateCatalogDir);
end;

procedure Tf_about.FormCreate(Sender: TObject);
begin
  ScaleDPI(Self);
  SetHelp(Self, hlpIndex);
  SetLang;
end;

procedure Tf_about.FormShow(Sender: TObject);
begin
  SetLang;
end;

end.
