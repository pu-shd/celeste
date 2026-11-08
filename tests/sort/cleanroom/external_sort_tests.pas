// SPDX-FileCopyrightText: 2026 catoastro contributors
{ SPDX-License-Identifier: GPL-3.0-or-later }
program external_sort_tests;
{$mode objfpc}{$H+}{$B-}
uses Classes, SysUtils, cdcRecordSort, cdcRecordCompare;

const RecordBytes = 14; RecordCount = 80001; ChunkRecords = 262144 div RecordBytes;
type TBytes = array of Byte;
var
  Checks: Integer = 0;
  Root, Source, Destination, Candidate: String;
  Identity: TGUID;
  Original, Expected: TBytes;
  Sorter: TFixRecSort;
  FailMerge, Raised: Boolean;
  I, Key, Dest: Integer;
  Payload: LongWord;
  Magnitude: SmallInt;

procedure Check(OK: Boolean; const Name: String);
begin
  if not OK then raise Exception.Create('FAIL ' + Name);
  Inc(Checks);
  WriteLn('PASS ', Name);
end;

function CollisionProneName(const Dir, Prefix: String): String;
begin
  Result := IncludeTrailingPathDelimiter(Dir) + 'collision-prone.tmp';
  if FileExists(Result) then
    Result := IncludeTrailingPathDelimiter(Dir) + 'collision-prone-next.tmp';
end;

function CompareRecords(A, B: Pointer): Integer;
var LeftID, RightID: LongWord;
begin
  Move(A^, LeftID, SizeOf(LeftID));
  Move(B^, RightID, SizeOf(RightID));
  { Chunk sorts only compare payloads from their own original chunk. }
  if FailMerge and (LeftID div ChunkRecords <> RightID div ChunkRecords) then
    raise Exception.Create('Intentional external merge failure');
  Result := CompSmallAt(A, B, 12);
end;

procedure WriteBytes(const Name: String; const Data: TBytes);
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(Name, fmCreate);
  try Stream.WriteBuffer(Data[0], Length(Data)); finally Stream.Free; end;
end;

function SameBytes(const Name: String; const ExpectedBytes: TBytes): Boolean;
var Stream: TFileStream; Actual: TBytes; N: SizeInt;
begin
  Result := False;
  Stream := TFileStream.Create(Name, fmOpenRead);
  try
    if Stream.Size <> Length(ExpectedBytes) then Exit;
    SetLength(Actual, Length(ExpectedBytes));
    Stream.ReadBuffer(Actual[0], Length(Actual));
    for N := 0 to High(Actual) do
      if Actual[N] <> ExpectedBytes[N] then Exit;
    Result := True;
  finally Stream.Free; end;
end;

function NoScratch: Boolean;
var Search: TSearchRec;
begin
  Result := True;
  if FindFirst(Root + DirectorySeparator + '*', faAnyFile, Search) = 0 then
  try
    repeat
      if (Search.Name <> '.') and (Search.Name <> '..') and
        (Search.Name <> 'input') and (Search.Name <> 'output') then Result := False;
    until FindNext(Search) <> 0;
  finally FindClose(Search); end;
end;

begin
  Root := '';
  Sorter := nil;
  try
    try
      if ParamCount <> 1 then raise Exception.Create('Expected existing scratch parent');
      if CreateGUID(Identity) <> 0 then raise Exception.Create('Cannot generate test identity');
      Candidate := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1))) +
        'cdc-external-test-' + GUIDToString(Identity);
      if not CreateDir(Candidate) then raise Exception.Create('Cannot reserve test directory');
      Root := Candidate;
      Source := Root + DirectorySeparator + 'input';
      Destination := Root + DirectorySeparator + 'output';
      SetLength(Original, RecordCount * RecordBytes);
      SetLength(Expected, Length(Original));
      for I := 0 to RecordCount - 1 do
      begin
        Payload := I;
        Magnitude := (I mod 3) - 1;
        Move(Payload, Original[I * RecordBytes], SizeOf(Payload));
        Move(Magnitude, Original[I * RecordBytes + 12], SizeOf(Magnitude));
      end;
      Dest := 0;
      for Key := -1 to 1 do
        for I := 0 to RecordCount - 1 do
          if (I mod 3) - 1 = Key then
          begin
            Move(Original[I * RecordBytes], Expected[Dest], RecordBytes);
            Inc(Dest, RecordBytes);
          end;
      WriteBytes(Source, Original);
      WriteBytes(Destination, Original);
      OnGetTempFile := @CollisionProneName;
      Candidate := GetTempFileName(Root, 'test-');
      Check((Candidate = GetTempFileName(Root, 'test-')) and not FileExists(Candidate),
        'collision-prone callback repeats an unreserved name');
      Sorter := TFixRecSort.Create(RecordBytes);
      Sorter.Stable := True;
      Sorter.Start(Source, Destination, @CompareRecords);
      Check(SameBytes(Destination, Expected), 'full stable bytes across five chunks and three merge passes');
      Check(SameBytes(Source, Original), 'input preserved after external sort');
      Check(NoScratch, 'scratch removed after external sort');
      Sorter.Start(Source, Destination, @CompareRecords);
      Check(SameBytes(Destination, Expected) and NoScratch, 'repeat external sort overwrites output and cleans scratch');
      FailMerge := True;
      Raised := False;
      try Sorter.Start(Source, Destination, @CompareRecords);
      except on E: Exception do
        if E.Message = 'Intentional external merge failure' then Raised := True else raise;
      end;
      Check(Raised, 'comparison failure occurs during external merge');
      Check(SameBytes(Source, Original), 'input preserved after merge failure');
      Check(NoScratch, 'both scratch files and directory removed after merge failure');
      Check(SameBytes(Destination, Expected), 'merge failure leaves previous output intact');
      Check(Checks = 9, 'exact nonempty external-sort check count');
      WriteLn('PASS external sort suite: ', Checks, ' checks');
    finally
      OnGetTempFile := nil;
      Sorter.Free;
      if Root <> '' then
      begin
        if FileExists(Source) then
          if not DeleteFile(Source) then raise Exception.Create('Cannot remove test input');
        if FileExists(Destination) then
          if not DeleteFile(Destination) then raise Exception.Create('Cannot remove test output');
        if not RemoveDir(Root) then raise Exception.Create('Cannot remove test directory');
      end;
    end;
  except on E: Exception do
    begin WriteLn(StdErr, 'FAIL ', E.Message); Halt(1); end;
  end;
end.
