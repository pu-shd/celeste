{ SPDX-License-Identifier: GPL-3.0-or-later }
{ SPDX-FileCopyrightText: 2026 catoastro contributors }
program gaia_density_vectors;
{$mode objfpc}{$H+}
uses SysUtils, Math, gcatunit;
var checks: longint = 0;
procedure Require(ok: boolean; const detail: string);
begin
  inc(checks);
  if not ok then begin writeln(StdErr, 'FAILED Gaia catalog: ', detail); halt(1); end;
end;
procedure CheckCatalog(const folder, name: string; expectedRecords, expectedLoops: longint);
var header: TCatHeader; info: TCatHdrInfo; version, records, loops: longint;
    filter, ok, opened: boolean; row: GCatrec; startRA, startDec: double;
begin
  SetGCatPath(folder, name);
  GetGCatInfo(header, info, version, filter, ok);
  Require(ok and (version = rtLin), name + ' recognized as line catalog');
  Require((header.reclen = 9) and (header.FileNum = 1), name + ' binary record layout');
  Require((header.Equinox = 2000) and (header.Epoch = 2000), name + ' coordinate epoch');
  OpenGCatWin(ok);
  Require(ok, name + ' opens');
  records := 0; loops := 0; opened := false; startRA := 0; startDec := 0;
  GetEmptyRec(row);
  repeat
    ok := true;
    ReadGCat(row, ok);
    if not ok then break;
    inc(records);
    Require(records <= expectedRecords, name + ' bounded record count');
    Require((not IsNan(row.ra)) and (row.ra >= 0) and (row.ra < 360), name + ' RA');
    Require((not IsNan(row.dec)) and (row.dec >= -90) and (row.dec <= 90), name + ' Dec');
    case row.outlines.lineoperation of
      0: begin
           Require(not opened, name + ' previous polygon closed');
           opened := true; startRA := row.ra; startDec := row.dec;
         end;
      1: begin
           Require(opened, name + ' polygon end has start');
           Require((abs(row.ra-startRA)<0.000001) and (abs(row.dec-startDec)<0.000001),
                   name + ' exact polygon closure');
           opened := false; inc(loops);
         end;
      2: Require(opened, name + ' vertex has start');
      else Require(false, name + ' invalid line operation');
    end;
  until false;
  CloseGCat;
  Require(not opened, name + ' final polygon closed');
  Require(records = expectedRecords, name + ' all generated records read');
  Require(loops = expectedLoops, name + ' all generated contours read');
  writeln('PASS Gaia ', name, ': records=', records, ' contours=', loops);
end;
begin
  Require(ParamCount = 3, 'expected catalog directory, record count and contour count');
  CheckCatalog(ParamStr(1), 'mwf', StrToInt(ParamStr(2)), StrToInt(ParamStr(3)));
  CheckCatalog(ParamStr(1), 'mwl', StrToInt(ParamStr(2)), StrToInt(ParamStr(3)));
  writeln('PASS Gaia density catalogs: 2 styles');
  writeln('Gaia density checks=', checks, ' failures=0');
end.
