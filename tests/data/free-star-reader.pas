// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program FreeStarReader;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, gcatunit;
var Header: TCatHeader;
    Info: TCatHdrInfo;
    Version, Region, Count, Expected, RecordsInFile, ReadInFile: LongInt;
    Filter, OK: Boolean;
    Row: GCatRec;
    Stream: TFileStream;
    Filename: String;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
end;
begin
  try
    Require(ParamCount = 5, 'Expected folder, short name, epoch, band and count');
    Expected := StrToInt(ParamStr(5));
    Require(Expected > 0, 'Positive expected record count');
    SetGCatPath(ParamStr(1), ParamStr(2));
    GetGCatInfo(Header, Info, Version, Filter, OK);
    Require(OK and (Version = rtStar), 'Generic star header recognized');
    Require((Header.FileNum = 50) and (Header.reclen > 0) and Header.HighPrecPM,
      'Declared region count and precise-motion layout');
    Require((Header.Equinox = 2000) and (Header.Epoch = StrToFloat(ParamStr(3))),
      'Coordinate frame and epoch retained');
    Require(Trim(Header.flabel[4]) = 'm' + ParamStr(4), 'Observed magnitude band retained');
    Count := 0;
    for Region := 1 to Header.FileNum do begin
      Filename := IncludeTrailingPathDelimiter(ParamStr(1)) + LowerCase(ParamStr(2)) +
        Format('%.2d', [Region]) + '.dat';
      Stream := TFileStream.Create(Filename, fmOpenRead);
      try
        Require((Stream.Size mod Header.reclen) = 0, 'No truncated catalog records');
        RecordsInFile := Stream.Size div Header.reclen;
      finally Stream.Free; end;
      if RecordsInFile = 0 then Continue;
      OpenGCatFileNum(Region, OK);
      Require(OK, 'Nonempty native region opens');
      ReadInFile := 0;
      while True do begin
        OK := True;
        ReadGCat(Row, OK, False);
        if not OK then Break;
        Inc(Count); Inc(ReadInFile);
        Require((Count <= Expected) and (ReadInFile <= RecordsInFile), 'Bounded record count');
        Require(Row.star.valid[vsID] and Row.star.valid[vsMagV], 'Required ID and magnitude present');
        Require(not IsNan(Row.ra) and (Row.ra >= 0) and (Row.ra < 360) and
          not IsNan(Row.dec) and (Row.dec >= -90) and (Row.dec <= 90), 'Valid native position');
        WriteLn('STAR', #9, Row.star.id, #9, Row.ra:0:12, #9, Row.dec:0:12, #9,
          Row.star.magv:0:6, #9, Row.star.pmra:0:12, #9, Row.star.pmdec:0:12, #9,
          Row.star.px:0:12, #9, Row.star.magb:0:6, #9, Row.star.magr:0:6, #9, Row.star.comment);
      end;
      CloseGCat;
      Require(ReadInFile = RecordsInFile, 'Native reader consumes every complete region record');
    end;
    Require(Count = Expected, 'All expected stars read');
    WriteLn('PASS: native free star records=', Count);
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
