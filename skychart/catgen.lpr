{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
program catgen;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  cu_branding, Interfaces, // this includes the LCL widgetset
  Forms, printer4lazarus, pu_catgen, catoedits, radec, recordsort, cdccatalog
  { you can add units after this };

{$R *.res}

begin
  RequireDerivedFormResource:=True;
  Application.Scaled:=True;
  Application.Initialize;
  {$IFDEF DARWIN}
  // Restore the approved application bundle icon after Lazarus loads MAINICON.
  Application.Icon.Clear;
  {$ENDIF}
  Application.Title := CatGenName;
  Application.CreateForm(Tf_catgen, f_catgen);

  // process parameters here so this is not done when running from CdC
  if ParamCount()>0 then begin
    if Application.HasOption('p', 'project') then begin
       f_catgen.autoproject:=Application.GetOptionValue('p', 'project');
       f_catgen.autorun:=true;
    end;
    if Application.HasOption('i', 'input') then begin
       f_catgen.autoinput:=Application.GetOptionValue('i', 'input');
       f_catgen.autorun:=true;
    end;
    if (ParamCount()>0) and (not f_catgen.autorun) then begin
       f_catgen.autoproject:=ParamStr(1);
    end;
  end;

  Application.Run;
end.

