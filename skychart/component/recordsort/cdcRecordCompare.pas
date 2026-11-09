// SPDX-FileCopyrightText: 2026 catoastro contributors
{ SPDX-License-Identifier: GPL-3.0-or-later }
unit cdcRecordCompare;
{$mode objfpc}{$H+}
interface

function CompSmallAt(const Item1, Item2: Pointer; P: PtrInt): Integer;
function CompareTextFrom(const Item1, Item2; P, Count: Integer): Integer;

implementation
uses SysUtils;

function CompSmallAt(const Item1, Item2: Pointer; P: PtrInt): Integer;
var
  A, B: SmallInt;
begin
  if (Item1 = nil) or (Item2 = nil) or (P < 0) then
    raise EArgumentException.Create('Invalid signed-key address or offset');
  { Move permits keys at unaligned byte addresses. }
  Move((PByte(Item1) + P)^, A, SizeOf(A));
  Move((PByte(Item2) + P)^, B, SizeOf(B));
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function CompareTextFrom(const Item1, Item2; P, Count: Integer): Integer;
var
  A, B: Pointer;
  TextA, TextB: AnsiString;
  Order: Integer;
begin
  { Untyped const parameters reference the caller's pointer variables. }
  Move(Item1, A, SizeOf(A));
  Move(Item2, B, SizeOf(B));
  if (A = nil) or (B = nil) or (P < 1) or (Count < 0) then
    raise EArgumentException.Create('Invalid text address, position or width');
  SetLength(TextA, Count);
  SetLength(TextB, Count);
  if Count > 0 then
  begin
    Move((PByte(A) + (P - 1))^, TextA[1], Count);
    Move((PByte(B) + (P - 1))^, TextB[1], Count);
  end;
  Order := CompareText(TextA, TextB);
  if Order < 0 then Result := -1
  else if Order > 0 then Result := 1
  else Result := 0;
end;
end.
