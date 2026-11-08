// SPDX-FileCopyrightText: 2026 catoastro contributors
{ SPDX-License-Identifier: GPL-3.0-or-later }
program compare_tests;
{$mode objfpc}{$H+}
uses SysUtils, cdcRecordCompare;
var
  Checks: Integer = 0;
  A, B: array[0..9] of Byte;
  PA, PB: Pointer;
  SmallA, SmallB: SmallInt;

procedure Check(Value: Boolean; const Name: String);
begin
  if not Value then
  begin
    WriteLn(StdErr, 'FAIL ', Name);
    Halt(1);
  end;
  Inc(Checks);
  WriteLn('PASS ', Name);
end;

begin
  PA := @A[0];
  PB := @B[0];
  FillChar(A, SizeOf(A), 0);
  FillChar(B, SizeOf(B), 0);
  SmallA := -32768;
  SmallB := 32767;
  Move(SmallA, A[1], 2);
  Move(SmallB, B[1], 2);
  Check(CompSmallAt(PA, PB, 1) = -1, 'signed minimum before maximum, unaligned');
  Check(CompSmallAt(PB, PA, 1) = 1, 'signed maximum after minimum');
  Check(CompSmallAt(PA, PA, 1) = 0, 'signed equality');
  A[0] := Ord('a'); B[0] := Ord('A');
  A[1] := Ord('z'); B[1] := Ord('a');
  Check(CompareTextFrom(PA, PB, 1, 1) = 0, 'pointer-variable const ABI and bounded equality');
  Check(CompareTextFrom(PA, PB, 2, 1) = 1, 'one-based position');
  Check(CompareTextFrom(PB, PA, 2, 1) = -1, 'negative text result');
  A[1] := 0; B[1] := 0;
  A[2] := Ord('a'); B[2] := Ord('b');
  Check(CompareTextFrom(PA, PB, 1, 3) = -1, 'embedded zero is a byte, not a terminator');
  Check(CompareTextFrom(PA, PB, 1, 0) = 0, 'zero requested width');
  Check(Checks = 8, 'nonempty exact check count');
  WriteLn('PASS comparison suite: ', Checks, ' checks');
end.
