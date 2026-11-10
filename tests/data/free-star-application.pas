// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program FreeStarApplication;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, Math, FileUtil, u_constant,
     cu_catalog, cu_freestars, cu_starconfig, gcatunit;
var Catalog: Tcatalog; Lines, Fields: TStringList;
    Root, Primary, Custom, Filename: String;
    Count, Endpoints, Mixed, Total, BrightIndex: Integer;
    First, Second: GCatRec; OK: Boolean;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
end;
procedure CheckConnections(const Name: String);
var Line: String; I: Integer;
begin
  Filename := IncludeTrailingPathDelimiter(Root) + 'data/constellation/' + Name;
  Catalog.LoadConstL(Filename);
  Lines.LoadFromFile(Filename);
  Count := 0;
  for I := 0 to Lines.Count - 1 do begin
    Line := Trim(Lines[I]);
    if (Line = '') or (Line[1] = ';') then Continue;
    Fields.DelimitedText := Line;
    Require(Fields.Count = 3, 'Connection fields');
    FindFreeDefaultStar(Primary, 'HR' + Fields[1], First, OK);
    Require(OK, 'First endpoint resolves');
    FindFreeDefaultStar(Primary, 'HR' + Fields[2], Second, OK);
    Require(OK, 'Second endpoint resolves');
    Require(Count < Catalog.cfgshr.ConstLNum, 'Loaded connection exists');
    with Catalog.cfgshr.ConstL[Count] do begin
      Require((epoch1 = First.options.Epoch) and (epoch2 = Second.options.Epoch), 'Actual loader retains separate source epochs');
      Require((Abs(ra1 - DegToRad(First.ra)) < 1e-12) and
        (Abs(de1 - DegToRad(First.dec)) < 1e-12) and
        (Abs(ra2 - DegToRad(Second.ra)) < 1e-12) and
        (Abs(de2 - DegToRad(Second.dec)) < 1e-12), 'Actual loader retains exact decoded endpoint positions');
      if epoch1 <> epoch2 then Inc(Mixed);
      Require(((epoch1 = 2000) or (epoch1 = 2016)) and ((epoch2 = 2000) or (epoch2 = 2016)), 'Only the two recorded free epochs');
    end;
    Inc(Count); Inc(Endpoints, 2);
  end;
  Require((Count > 0) and (Count = Catalog.cfgshr.ConstLNum), 'Every retained connection loaded');
  Inc(Total, Count);
end;
begin
  try
    Require(ParamCount = 2, 'Expected installed data root and owned scratch directory');
    Application.Initialize;
    Root := ParamStr(1);
    Primary := IncludeTrailingPathDelimiter(Root) + 'cat/' + FreeDefaultStarDirectory;
    Catalog := Tcatalog.Create(nil);
    Lines := TStringList.Create;
    Fields := TStringList.Create;
    try
      Fields.Delimiter := ' '; Fields.StrictDelimiter := False;
      ConfigureFreeStarCatalog(Catalog.cfgcat, Root);
      Require(Catalog.cfgcat.StarCatPath[DefStar - BaseStar] = Primary, 'Fresh profile uses Gaia');
      Require((Catalog.cfgcat.GCatNum = 1) and Catalog.cfgcat.GCatLst[0].Actif, 'Bright supplement active exactly once');
      BrightIndex := 0;
      Catalog.cfgcat.GCatLst[BrightIndex].Actif := False;
      ConfigureFreeStarCatalog(Catalog.cfgcat, Root);
      Require((Catalog.cfgcat.GCatNum = 1) and not Catalog.cfgcat.GCatLst[BrightIndex].Actif, 'Explicit supplement disable persists');
      Catalog.cfgcat.StarCatPath[DefStar - BaseStar] := IncludeTrailingPathDelimiter(ParamStr(2)) + 'missing-old-xhip';
      ConfigureFreeStarCatalog(Catalog.cfgcat, Root);
      Require(Catalog.cfgcat.StarCatPath[DefStar - BaseStar] = Primary, 'Missing legacy default falls back');
      Custom := IncludeTrailingPathDelimiter(ParamStr(2)) + 'custom-primary';
      Require(CreateDir(Custom), 'Owned custom-catalog fixture created');
      Require(CopyFile(IncludeTrailingPathDelimiter(Primary) + 'star.hdr', IncludeTrailingPathDelimiter(Custom) + 'star.hdr'), 'Own generated header copied');
      Catalog.cfgcat.StarCatPath[DefStar - BaseStar] := Custom;
      ConfigureFreeStarCatalog(Catalog.cfgcat, Root);
      Require(Catalog.cfgcat.StarCatPath[DefStar - BaseStar] = Custom, 'Existing custom primary preserved');
      Catalog.cfgcat.StarCatPath[DefStar - BaseStar] := Primary;
      ConfigureFreeStarCatalog(Catalog.cfgcat, Root);
      Total := 0; Endpoints := 0; Mixed := 0;
      CheckConnections('IAU_ConstL.cln');
      CheckConnections('DefaultConstL.cln');
      Require((Total = 1395) and (Endpoints = 2790) and (Mixed = 232), 'All recorded segments and mixed-epoch connections checked');
      Catalog.FindDefaultStars('HR15', First.ra, First.dec, OK);
      Require(OK and Catalog.FindRecOK, 'Actual named-HR application lookup resolves');
      WriteLn('PASS: 4 free-star configuration vectors');
      WriteLn('PASS: 2 complete retained constellation loaders; segments=', Total, ' endpoints=', Endpoints, ' mixed=', Mixed);
      WriteLn('PASS: actual named-HR application lookup');
    finally Fields.Free; Lines.Free; Catalog.Free; end;
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
