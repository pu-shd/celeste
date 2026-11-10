// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program FreeStarFallback;
{$mode objfpc}{$H+}
uses Classes, SysUtils, gcatunit, cu_freestars;
var Primary, PrivatePrimary: String; Source, Target: TFileStream;
    Disk: TFileHeader; Header: TCatHeader; Info: TCatHdrInfo;
    Version, Checks: Integer; Found, Filter: Boolean; Row: GCatRec;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
begin
  try
    Require(ParamCount = 2, 'Expected bundled Gaia primary and owned private scratch');
    Primary := ExcludeTrailingPathDelimiter(ParamStr(1));
    PrivatePrimary := ParamStr(2);
    Require(CreateDir(PrivatePrimary), 'Owned private-primary fixture created');
    Source := TFileStream.Create(Primary + '/star.hdr', fmOpenRead);
    try Source.ReadBuffer(Disk, SizeOf(Disk)); finally Source.Free; end;
    FillChar(Disk.LongName, SizeOf(Disk.LongName), 0);
    Disk.LongName := 'Owned private-primary fixture';
    Target := TFileStream.Create(IncludeTrailingPathDelimiter(PrivatePrimary) + 'star.hdr', fmCreate);
    try Target.WriteBuffer(Disk, SizeOf(Disk)); finally Target.Free; end;
    SetFreeStarFallbackPath(Primary);
    FindFreeDefaultStar(PrivatePrimary, 'HR15', Row, Found);
    Require(Found and (Row.options.Epoch = 2000) and
      (StringReplace(Trim(Row.star.id),' ','',[rfReplaceAll]) = 'HR15'), 'Private primary resolves HR through the selected free supplement');
    GetGCatInfo(Header, Info, Version, Filter, Found);
    Require(Found and (Trim(Header.LongName) = 'Owned private-primary fixture'), 'Original private primary header restored after fallback');
    FindFreeDefaultStar(PrivatePrimary, 'HR99999', Row, Found);
    Require(not Found, 'Invalid HR cannot pass through fallback');
    GetGCatInfo(Header, Info, Version, Filter, Found);
    Require(Found and (Trim(Header.LongName) = 'Owned private-primary fixture'), 'Header preserved after failed lookup');
    SetFreeStarFallbackPath('');
    FindFreeDefaultStar(PrivatePrimary, 'HR15', Row, Found);
    Require(not Found, 'No implicit alternate path without configured fallback');
    WriteLn('PASS: private-primary free HR fallback checks=', Checks);
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
