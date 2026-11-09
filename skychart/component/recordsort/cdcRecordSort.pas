// SPDX-FileCopyrightText: 2026 catoastro contributors
{ SPDX-License-Identifier: GPL-3.0-or-later }
unit cdcRecordSort;
{$mode objfpc}{$H+}{$B-}
interface

type
  TmSorCompare = function(Item1, Item2: Pointer): Integer;
  TFixRecSort = class
  private
    FRecLen: Integer;
    FStable: Boolean;
  public
    constructor Create(RecLen: Integer);
    procedure Start(InFile, OutFile: String; Compare: TmSorCompare);
    property Stable: Boolean read FStable write FStable;
  end;

implementation
uses Classes, SysUtils;

const ChunkBytes = 262144;
type TByteBuffer = array of Byte;

function ReserveScratchDirectory(const Parent: String): String;
var Identity: TGUID;
begin
  if CreateGUID(Identity) <> 0 then
    raise EOSError.Create('Cannot generate sort scratch identity');
  Result := IncludeTrailingPathDelimiter(Parent) + 'cdc-sort-' + GUIDToString(Identity);
  { Only successful creation establishes ownership. A collision fails closed. }
  if not CreateDir(Result) then
    raise EOSError.Create('Cannot reserve sort scratch directory');
end;

procedure RemoveScratch(const Directory, First, Second: String);
var Failed: Boolean;
begin
  Failed := False;
  { Attempt every removal even when an earlier one fails. Never remove an
    unreserved candidate: these paths belong to our created directory only. }
  if (First <> '') and FileExists(First) then
    if not DeleteFile(First) then Failed := True;
  if (Second <> '') and FileExists(Second) then
    if not DeleteFile(Second) then Failed := True;
  if Directory <> '' then
    if not RemoveDir(Directory) then Failed := True;
  if Failed then raise EOSError.Create('Cannot remove sort scratch');
end;

constructor TFixRecSort.Create(RecLen: Integer);
begin
  inherited Create;
  if RecLen <= 0 then
    raise EArgumentException.Create('Record length must be positive');
  FRecLen := RecLen;
  FStable := True;
end;

procedure SortChunk(var Data, Work: TByteBuffer; Count, RecLen: SizeInt;
  Compare: TmSorCompare);
var
  Width, Base, Middle, Finish, L, R, Dest, Selected: SizeInt;
begin
  Width := 1;
  while Width < Count do
  begin
    Base := 0;
    while Base < Count do
    begin
      Middle := Base + Width;
      if Middle > Count then Middle := Count;
      Finish := Middle + Width;
      if Finish > Count then Finish := Count;
      L := Base;
      R := Middle;
      Dest := Base;
      while Dest < Finish do
      begin
        if L = Middle then
        begin
          Selected := R;
          Inc(R);
        end
        else if R = Finish then
        begin
          Selected := L;
          Inc(L);
        end
        else if Compare(@Data[L * RecLen], @Data[R * RecLen]) <= 0 then
        begin
          Selected := L;
          Inc(L);
        end
        else
        begin
          Selected := R;
          Inc(R);
        end;
        Move(Data[Selected * RecLen], Work[Dest * RecLen], RecLen);
        Inc(Dest);
      end;
      Base := Finish;
    end;
    Move(Work[0], Data[0], Count * RecLen);
    Width := Width * 2;
  end;
end;

procedure MergePass(const Source, Destination: String; Total, Run: Int64;
  RecLen: Integer; Compare: TmSorCompare);
var
  LeftStream, RightStream, Output: TFileStream;
  A, B: TByteBuffer;
  Base, Middle, Finish, L, R: Int64;
begin
  SetLength(A, RecLen);
  SetLength(B, RecLen);
  LeftStream := TFileStream.Create(Source, fmOpenRead or fmShareDenyWrite);
  try
    RightStream := TFileStream.Create(Source, fmOpenRead or fmShareDenyWrite);
    try
      Output := TFileStream.Create(Destination, fmCreate);
      try
        Base := 0;
        while Base < Total do
        begin
          Middle := Base + Run;
          if Middle > Total then Middle := Total;
          Finish := Middle + Run;
          if Finish > Total then Finish := Total;
          L := Middle - Base;
          R := Finish - Middle;
          LeftStream.Position := Base * RecLen;
          RightStream.Position := Middle * RecLen;
          if L > 0 then LeftStream.ReadBuffer(A[0], RecLen);
          if R > 0 then RightStream.ReadBuffer(B[0], RecLen);
          while (L > 0) or (R > 0) do
          begin
            { Pascal's short-circuit evaluation avoids comparing absent records. }
            if (R = 0) or ((L > 0) and (Compare(@A[0], @B[0]) <= 0)) then
            begin
              Output.WriteBuffer(A[0], RecLen);
              Dec(L);
              if L > 0 then LeftStream.ReadBuffer(A[0], RecLen);
            end
            else
            begin
              Output.WriteBuffer(B[0], RecLen);
              Dec(R);
              if R > 0 then RightStream.ReadBuffer(B[0], RecLen);
            end;
          end;
          Base := Finish;
        end;
      finally
        Output.Free;
      end;
    finally
      RightStream.Free;
    end;
  finally
    LeftStream.Free;
  end;
end;

procedure TFixRecSort.Start(InFile, OutFile: String; Compare: TmSorCompare);
var
  Input, Output: TFileStream;
  Data, Work: TByteBuffer;
  TempA, TempB, Current, Next, Swap, Directory, ScratchDirectory: String;
  Total, Remaining, Run: Int64;
  Capacity, Count: SizeInt;
begin
  if not Assigned(Compare) then
    raise EArgumentException.Create('Comparison callback is required');
  if ExpandFileName(InFile) = ExpandFileName(OutFile) then
    raise EArgumentException.Create('Input and output paths must differ');
  TempA := '';
  TempB := '';
  ScratchDirectory := '';
  try
    Input := TFileStream.Create(InFile, fmOpenRead or fmShareDenyWrite);
    try
      if Input.Size mod FRecLen <> 0 then
        raise Exception.Create('File can`t be divided through ' + IntToStr(FRecLen));
      Total := Input.Size div FRecLen;
      if Total = 0 then
        raise EArgumentException.Create('Empty direct sort input is unsupported');
      Directory := ExtractFilePath(ExpandFileName(OutFile));
      ScratchDirectory := ReserveScratchDirectory(Directory);
      TempA := IncludeTrailingPathDelimiter(ScratchDirectory) + 'runs-a';
      TempB := IncludeTrailingPathDelimiter(ScratchDirectory) + 'runs-b';
      Capacity := ChunkBytes div FRecLen;
      if Capacity < 1 then Capacity := 1;
      SetLength(Data, Capacity * SizeInt(FRecLen));
      SetLength(Work, Length(Data));
      Output := TFileStream.Create(TempA, fmCreate);
      try
        Remaining := Total;
        while Remaining > 0 do
        begin
          Count := Capacity;
          if Remaining < Count then Count := Remaining;
          Input.ReadBuffer(Data[0], Count * SizeInt(FRecLen));
          SortChunk(Data, Work, Count, FRecLen, Compare);
          Output.WriteBuffer(Data[0], Count * SizeInt(FRecLen));
          Dec(Remaining, Count);
        end;
      finally
        Output.Free;
      end;
    finally
      Input.Free;
    end;
    SetLength(Data, 0);
    SetLength(Work, 0);
    Current := TempA;
    Next := TempB;
    Run := Capacity;
    while Run < Total do
    begin
      MergePass(Current, Next, Total, Run, FRecLen, Compare);
      Swap := Current;
      Current := Next;
      Next := Swap;
      if Run > Total div 2 then Run := Total else Run := Run * 2;
    end;
    Input := TFileStream.Create(Current, fmOpenRead or fmShareDenyWrite);
    try
      Output := TFileStream.Create(OutFile, fmCreate);
      try
        Output.CopyFrom(Input, Input.Size);
      finally
        Output.Free;
      end;
    finally
      Input.Free;
    end;
  finally
    RemoveScratch(ScratchDirectory, TempA, TempB);
  end;
end;
end.
