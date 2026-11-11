{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
program varobs;
{
Copyright (C) 2008 Patrick Chevalley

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

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  cu_branding in '../skychart/cu_branding.pas',
  Interfaces, // this includes the LCL widgetset
  Forms
  { you can add units after this },
  variables1, aavsochart, detail1, uniqueinstance_package,
  ObsUnit, SettingUnit, splashunit, Printer4Lazarus, CDCjdcalendar, u_param,
  downldialog, radec, u_util2, UScaleDPI;

{$R *.res}

begin
  Application.Initialize;
  {$IFDEF DARWIN}
  // Restore the approved application bundle icon after Lazarus loads MAINICON.
  Application.Icon.Clear;
  {$ENDIF}
  Application.Title := VarObsName;
  Application.CreateForm(TVarForm, VarForm);
  VarForm.Caption := VarObsName;
  pcobscaption := VarObsName;
  Application.CreateForm(Tsplash, splash);
  splash.SplashTimer:=true;
//  splash.Show;
  Application.CreateForm(Tchartform, chartform);
  Application.CreateForm(TDetailForm, DetailForm);
  Application.CreateForm(TObsForm, ObsForm);
  Application.CreateForm(TOptForm, OptForm);
  Application.Run;
end.

