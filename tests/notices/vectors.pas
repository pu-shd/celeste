// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program about_credit;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, pu_about;
var Checks: integer=0;
procedure Require(Condition: boolean; const Message: string);
begin
 Inc(Checks); if not Condition then raise Exception.Create(Message);
end;
begin
 try
  Application.Initialize;
  Application.CreateForm(Tf_about,f_about);
  f_about.Show; Application.ProcessMessages;
  Require(f_about.PageControl1.ActivePage=f_about.Page1,'About default tab');
  Require(f_about.ScriptCredit<>nil,'credit created');
  Require(f_about.ScriptWebsite<>nil,'website created');
  Require(f_about.ScriptCredit.Caption='made using RemObjects Pascal Script','credit text');
  Require(f_about.ScriptWebsite.Caption='https://www.remobjects.com/ps.aspx','source URL');
  Require(f_about.ScriptCredit.IsVisible,'credit visible');
  Require(f_about.ScriptWebsite.IsVisible,'URL visible');
  Require(Assigned(f_about.ScriptWebsite.OnClick),'website link bound; not clicked');
  Require(f_about.ScriptCredit.Top+f_about.ScriptCredit.Height<=f_about.Page1.ClientHeight,'credit fits');
  Require(f_about.ScriptWebsite.Top+f_about.ScriptWebsite.Height<=f_about.Page1.ClientHeight,'URL fits');
  Require(f_about.ScriptWebsite.Left+f_about.ScriptWebsite.Width<=f_about.Page1.ClientWidth,'URL width fits');
  f_about.SetLang;
  Require(f_about.ScriptCredit.Caption='made using RemObjects Pascal Script','credit survives language refresh');
  Require(f_about.ScriptCredit.IsVisible and f_about.ScriptWebsite.IsVisible,'credit stays visible');
  Application.ProcessMessages;
  f_about.Close; Application.ProcessMessages;
  f_about.Free; f_about:=nil; Application.ProcessMessages;
  WriteLn('CATOASTRO_ABOUT_CREDIT result=pass checks=',Checks,' failures=0');
 except on E:Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
