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
{
 About form for Windows VCL application
}

interface

uses
  cu_optionalstars_ui, cu_branding, u_help, u_translation, u_constant, u_util, UScaleDPI,
  LCLIntf, Classes, Graphics, Forms, Controls, StdCtrls,
  sysutils, ExtCtrls, LResources, Buttons, LazHelpHTML_fix, ComCtrls;

type

  { Tf_about }

  Tf_about = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Image2: TImage;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Memo1: TMemo;
    Memo2: TMemo;
    PageControl1: TPageControl;
    Page1: TTabSheet;
    Page2: TTabSheet;
    Page3: TTabSheet;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel0: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    procedure Button2Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Panell1Click(Sender: TObject);
  private
    FScriptCredit, FScriptWebsite: TLabel;
    procedure CreateScriptCredit;
    procedure ScriptCreditClick(Sender: TObject);
  public
    { Public declarations }
    procedure SetLang;
    property ScriptCredit: TLabel read FScriptCredit;
    property ScriptWebsite: TLabel read FScriptWebsite;
  end;

var
  f_about: Tf_about;

implementation

{$R *.lfm}

// Modified 2026-11-08: retain the required Pascal Script visible credit.
const
  PascalScriptCreditLine = 'made using RemObjects Pascal Script';
  PascalScriptWebsite = 'https://www.remobjects.com/ps.aspx';

procedure Tf_about.CreateScriptCredit;
begin
  if FScriptCredit <> nil then Exit;
  FScriptCredit := TLabel.Create(Self);
  FScriptCredit.Name := 'PascalScriptCredit';
  FScriptCredit.Parent := Page1;
  FScriptCredit.Left := 20;
  FScriptCredit.Top := 198;
  FScriptCredit.Caption := PascalScriptCreditLine;
  FScriptWebsite := TLabel.Create(Self);
  FScriptWebsite.Name := 'PascalScriptWebsite';
  FScriptWebsite.Parent := Page1;
  FScriptWebsite.Left := 20;
  FScriptWebsite.Top := 216;
  FScriptWebsite.Caption := PascalScriptWebsite;
  FScriptWebsite.Cursor := crHandPoint;
  FScriptWebsite.Font.Color := clBlue;
  FScriptWebsite.Font.Style := [fsUnderline];
  FScriptWebsite.OnClick := ScriptCreditClick;
end;

procedure Tf_about.ScriptCreditClick(Sender: TObject);
begin
  ExecuteFile(PascalScriptWebsite);
end;

procedure Tf_about.SetLang;
begin
  Caption := rsAbout + ' ' + ProductName;
  Label6.Caption := ProductName;
  Label5.AutoSize := False;
  Label5.WordWrap := True;
  Label5.Width := Page1.ClientWidth - Label5.Left - 10;
  Label5.Height := Label2.Top - Label5.Top - 1;
  Label5.Font.Size := 8;
  Label5.Caption := AboutAttribution;
  Label7.Caption := rsThisProgramI;
  Button1.Caption := rsClose;
  Label8.Caption := AboutCopyright;
  Label3.Caption := rsPleaseReport;
  page1.Caption := rsAbout;
  page2.Caption := rsAuthors;
  page3.Caption := rsLicenseAgree;
  memo1.Text := AboutContributors + crlf + AboutDisclaimer + crlf + crlf +
    rsProgrammer + crlf + cdcauthors + crlf + crlf + rsTranslator + crlf +
    rsCDCTranslator + crlf + crlf;
  AppendOptionalHipCredit(Memo1, PrivateCatalogDir);
  SetHelp(self, hlpIndex);
end;

procedure Tf_about.FormCreate(Sender: TObject);
begin
  OnShow := FormShow;
  CreateScriptCredit;
  ScaleDPI(Self);
  SetLang;
  panel1.Caption := ProductHomeURL;
  button2.Caption := ProductSupportURL;
  label2.Caption := rsVersion + blank + ProductBuildLabel(RevisionStr) + blank + compile_time;
  label4.Caption := rsCompiledWith + blank + compile_version;
end;

procedure Tf_about.FormShow(Sender: TObject);
begin
  SetLang;
end;

procedure Tf_about.Button2Click(Sender: TObject);
begin
  ExecuteFile(ProductSupportURL);
end;

procedure Tf_about.Panell1Click(Sender: TObject);
begin
  ExecuteFile(ProductHomeURL);
end;

end.
 
