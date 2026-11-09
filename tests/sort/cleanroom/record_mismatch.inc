// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
{ Diagnostic only: never contributes to acceptance or alters expected bytes. }
function CatalogMismatch(const Actual, Expected: TBytes): string;
const RecordBytes = 14;
var Offset, Common, RecordStart: SizeInt;
  function RecordHex(const Data: TBytes): string;
  var I, Finish: SizeInt;
  begin
    Result := '';
    if RecordStart >= Length(Data) then exit('<eof>');
    Finish := RecordStart + RecordBytes;
    if Finish > Length(Data) then Finish := Length(Data);
    for I := RecordStart to Finish - 1 do
      Result := Result + LowerCase(IntToHex(Data[I], 2));
  end;
begin
  Result := '';
  Common := Length(Actual);
  if Length(Expected) < Common then Common := Length(Expected);
  Offset := 0;
  while Offset < Common do begin
    if Actual[Offset] <> Expected[Offset] then break;
    Inc(Offset);
  end;
  if (Offset = Common) and (Length(Actual) = Length(Expected)) then exit;
  RecordStart := (Offset div RecordBytes) * RecordBytes;
  Result := 'byte_offset=' + IntToStr(Offset) +
    ' record_index=' + IntToStr(Offset div RecordBytes) +
    ' record_offset=' + IntToStr(RecordStart) +
    ' actual_size=' + IntToStr(Length(Actual)) +
    ' expected_size=' + IntToStr(Length(Expected)) +
    ' actual_hex=' + RecordHex(Actual) +
    ' expected_hex=' + RecordHex(Expected);
end;
