// SPDX-FileCopyrightText: 2026 catoastro contributors
{ SPDX-License-Identifier: GPL-3.0-or-later }
program sort_driver;
{$mode objfpc}{$H+}
uses SysUtils, cdcRecordSort, cdcRecordCompare;

function Magnitude(A, B: Pointer): Integer;
begin
  Result := CompSmallAt(A, B, 12);
end;

function IndexKey(A, B: Pointer): Integer;
begin
  Result := CompareTextFrom(A, B, 7, 4);
end;

function FailComparison(A, B: Pointer): Integer;
begin
  Result := 0;
  raise Exception.Create('Intentional callback failure');
end;

function CollisionProneName(const Dir, Prefix: String): String;
begin
  { Model an unused-name API: repeated calls before creation return one path. }
  Result := IncludeTrailingPathDelimiter(Dir) + 'collision-prone.tmp';
  if FileExists(Result) then
    Result := IncludeTrailingPathDelimiter(Dir) + 'collision-prone-next.tmp';
end;

var
  Sorter: TFixRecSort;
  Callback: TmSorCompare;
  Width: Integer;
begin
  try
    if ParamCount <> 4 then
      raise Exception.Create('Expected: magnitude|index|raise RECORD_BYTES INPUT OUTPUT');
    Width := StrToInt(ParamStr(2));
    if ParamStr(1) = 'collision' then
    begin
      OnGetTempFile := @CollisionProneName;
      Callback := @Magnitude;
    end
    else if ParamStr(1) = 'magnitude' then
      Callback := @Magnitude
    else if ParamStr(1) = 'index' then
      Callback := @IndexKey
    else if ParamStr(1) = 'raise' then
      Callback := @FailComparison
    else
      raise Exception.Create('Unknown comparison');
    Sorter := TFixRecSort.Create(Width);
    try
      Sorter.Stable := True;
      Sorter.Start(ParamStr(3), ParamStr(4), Callback);
    finally
      Sorter.Free;
      OnGetTempFile := nil;
    end;
    WriteLn('PASS sort completed');
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'FAIL ', E.Message);
      Halt(1);
    end;
  end;
end.
