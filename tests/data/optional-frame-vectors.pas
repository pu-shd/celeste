// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program OptionalFrameVectors;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, fu_config_catalog,
     cu_catalog, cu_freestars, cu_starconfig, u_constant;
type TApply = class
  Frame: Tf_config_catalog;
  Calls: Integer;
  procedure Apply(Sender: TObject);
end;
var Frame: Tf_config_catalog; Host: TForm; Catalog: Tcatalog; Apply: TApply;
    Original, Selected: String; I, Checks: Integer;
procedure Require(Value: Boolean; const Description: String);
begin if not Value then raise Exception.Create(Description); Inc(Checks); end;
procedure TApply.Apply(Sender: TObject);
begin Inc(Calls); Frame.ActivateGCat; end;
begin
  try
    Require(ParamCount = 1,'Expected own generated free catalog data root');
    Application.Initialize; Host := TForm.CreateNew(nil); Catalog := Tcatalog.Create(nil); Apply := TApply.Create;
    try
      Frame := Tf_config_catalog.Create(Host); Frame.Parent := Host; Frame.catalog := Catalog;
      ConfigureFreeStarCatalog(Frame.ccat,ParamStr(1)); Original := Frame.ccat.StarCatPath[DefStar-BaseStar];
      Apply.Frame := Frame; Frame.onApplyConfig := @Apply.Apply; Frame.Init;
      Require(Frame.CatalogGridStar.Cells[4,1] = Original,'Actual settings grid initially uses free primary');
      Selected := '/owned/private selected catalog';
      Frame.ccat.StarCatPath[DefStar-BaseStar] := Selected;
      for I := 0 to Frame.ccat.GCatNum - 1 do begin Frame.ccat.GCatLst[I].Actif := False; Frame.ccat.GCatLst[I].Search := False; end;
      Require(Frame.CatalogGridStar.Cells[4,1] <> Selected,'Recorded stale grid reproduces overwrite trigger');
      Frame.OptionalCatalogInstalled(Frame);
      Require(Apply.Calls = 1,'Actual refresh callback applies once');
      Require(Frame.ccat.StarCatPath[DefStar-BaseStar] = Selected,'Apply preserves the new private primary');
      Require(Frame.CatalogGridStar.Cells[4,1] = Selected,'Actual grid displays selected primary');
      for I := 0 to Frame.ccat.GCatNum - 1 do
        if LowerCase(Frame.ccat.GCatLst[I].shortname) = 'brgt' then
          Require(not Frame.ccat.GCatLst[I].Actif and not Frame.ccat.GCatLst[I].Search,'Apply preserves supplement disabled');
      Frame.ActivateGCat;
      Require(Frame.ccat.StarCatPath[DefStar-BaseStar] = Selected,'Later OK/apply also preserves selection');
      WriteLn('PASS: optional actual catalog settings checks=',Checks);
    finally Apply.Free; Host.Free; Catalog.Free; end;
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
