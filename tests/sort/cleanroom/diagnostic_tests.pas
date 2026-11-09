// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program diagnostic_tests;
{$mode objfpc}{$H+}
uses SysUtils;
type TBytes = array of Byte;
var Actual, Expected: TBytes; Message: string; Checks: Integer;
{$I record_mismatch.inc}
procedure Require(OK: Boolean; const LabelText: string);
begin
  Inc(Checks);
  if not OK then begin WriteLn('FAIL diagnostic: ', LabelText); Halt(1); end;
end;
begin
  Require(CatalogMismatch(Actual, Expected) = '', 'equal empty buffers');
  SetLength(Expected, 420000);
  FillChar(Expected[0], Length(Expected), 0);
  Actual := Copy(Expected, 0, Length(Expected));
  Require(CatalogMismatch(Actual, Expected) = '', 'equal F4-sized buffers');
  { First difference at the 18,724-record chunk boundary; later differences
    must not extend the one-record diagnostic or replace the first offset. }
  Actual[262136] := $ab;
  Actual[419999] := $cd;
  Message := CatalogMismatch(Actual, Expected);
  Require(Message = 'byte_offset=262136 record_index=18724 record_offset=262136' +
    ' actual_size=420000 expected_size=420000' +
    ' actual_hex=ab00000000000000000000000000' +
    ' expected_hex=0000000000000000000000000000', 'first differing full record');
  SetLength(Actual, 0);
  Message := CatalogMismatch(Actual, Expected);
  Require(Pos('actual_hex=<eof>', Message) > 0, 'missing actual record');
  SetLength(Actual, 1); Actual[0] := 0;
  Message := CatalogMismatch(Actual, Expected);
  Require(Pos('byte_offset=1 record_index=0 record_offset=0', Message) > 0,
    'partial actual record offset');
  Require(Pos('actual_hex=00 expected_hex=0000000000000000000000000000', Message) > 0,
    'partial actual record hex');
  Message := CatalogMismatch(Expected, Actual);
  Require(Pos('actual_hex=0000000000000000000000000000 expected_hex=00', Message) > 0,
    'extra actual bytes');
  SetLength(Actual, 14);
  FillChar(Actual[0], Length(Actual), 0);
  Message := CatalogMismatch(Actual, Expected);
  Require(Pos('byte_offset=14 record_index=1 record_offset=14', Message) > 0,
    'missing record at exact record boundary');
  Require(Pos('actual_hex=<eof>', Message) > 0, 'record boundary EOF');
  WriteLn('PASS catalog diagnostic suite: ', Checks, ' checks');
end.
