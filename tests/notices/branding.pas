// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program AboutBranding;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, pu_about, pu_splash, cu_branding;
var Checks: Integer = 0;
procedure Require(Value: Boolean; const Description: String);
begin
  Inc(Checks);
  if not Value then raise Exception.Create(Description);
  WriteLn('PASS: ', Description);
end;
begin
  try
    Application.Initialize;
    Application.CreateForm(Tf_about, f_about);
    f_about.Show;
    Application.ProcessMessages;
    Require(f_about.Label6.Caption = ProductName, 'canonical About title');
    Require(f_about.Label6.IsVisible, 'product title visible');
    Require(f_about.Label5.Caption = AboutAttribution, 'upstream attribution retained');
    Require(f_about.Label5.IsVisible, 'upstream attribution visible');
    Require(f_about.Label5.Top + f_about.Label5.Height < f_about.Label2.Top,
      'attribution stays above version');
    Require(f_about.Label8.Caption = AboutCopyright, 'fork contributors credited');
    Require(Pos(AboutContributors, f_about.Memo1.Text) > 0, 'contributors on Authors tab');
    Require(Pos(AboutDisclaimer, f_about.Memo1.Text) > 0, 'independence statement');
    Require(Pos('Patrick Chevalley', f_about.Memo1.Text) > 0, 'original author retained');
    Require(f_about.Button2.Caption = ProductSupportURL, 'fork support URL');
    Require(f_about.ScriptCredit.Caption = 'made using RemObjects Pascal Script',
      'required script credit unchanged');
    Require(f_about.ScriptCredit.IsVisible, 'required script credit visible');
    f_about.SetLang;
    Require(f_about.Label6.Caption = ProductName, 'branding survives language refresh');
    // Cocoa queues memo/scroller sizing after SetLang; controls must remain alive.
    Application.ProcessMessages;
    f_about.Free;
    Application.ProcessMessages;
    Application.CreateForm(Tf_splash, f_splash);
    f_splash.Timer1.Enabled := False;
    Require(f_splash.Label1.Caption = ProductName, 'canonical splash title');
    Require(Pos(AboutAttribution, f_splash.Label4.Caption) > 0, 'splash upstream attribution');
    Application.ProcessMessages;
    f_splash.Free;
    Application.ProcessMessages;
    WriteLn('PASS: ', Checks, ' actual About branding checks');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
