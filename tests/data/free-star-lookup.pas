// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program FreeStarLookup;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, gcatunit, cu_freestars;
var Rows, Fields: TStringList;
    Row: GCatRec;
    OK: Boolean;
    I, Expected, Checked, Rejected: Integer;
    Wanted, Actual: String;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
end;
procedure RejectMap(Number: Integer; const Content: String);
var Directory: String; Source, Target: TFileStream;
    Text: TStringList; RaisedError: Boolean;
begin
  Directory := IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(ParamStr(1)))) + 'invalid-map-' + IntToStr(Number);
  Require(CreateDir(Directory), 'Owned invalid-map fixture created');
  Source := TFileStream.Create(IncludeTrailingPathDelimiter(ParamStr(1)) + 'star.hdr', fmOpenRead);
  try
    Target := TFileStream.Create(IncludeTrailingPathDelimiter(Directory) + 'star.hdr', fmCreate);
    try Target.CopyFrom(Source, 0); finally Target.Free; end;
  finally Source.Free; end;
  Text := TStringList.Create;
  try
    Text.Text := Content;
    Text.SaveToFile(IncludeTrailingPathDelimiter(Directory) + FreeStarIdentifiersFile);
  finally Text.Free; end;
  RaisedError := False;
  try FindFreeDefaultStar(Directory, 'HR1', Row, OK);
  except on E: Exception do RaisedError := True; end;
  Require(RaisedError, 'Malformed identifier map rejected explicitly');
  Inc(Rejected);
end;
begin
  try
    Require(ParamCount = 2, 'Expected primary path and exact mapping count');
    Expected := StrToInt(ParamStr(2));
    Require(Expected > 0, 'Positive complete mapping count');
    Rows := TStringList.Create;
    Fields := TStringList.Create;
    try
      Rows.LoadFromFile(IncludeTrailingPathDelimiter(ParamStr(1)) + FreeStarIdentifiersFile);
      Require((Rows.Count = Expected + 1) and (Rows[0] = FreeStarIdentifiersHeader), 'Complete declared identifier map');
      Fields.Delimiter := #9;
      Fields.StrictDelimiter := True;
      Checked := 0;
      for I := 1 to Rows.Count - 1 do begin
        Fields.DelimitedText := Rows[I];
        Require(Fields.Count = 3, 'All map fields read');
        FindFreeDefaultStar(ParamStr(1), Fields[0], Row, OK);
        Require(OK, 'HR reference resolves to its free observation: ' + Rows[I]);
        Actual := StringReplace(Trim(Row.star.id), ' ', '', [rfReplaceAll]);
        if Fields[1] = 'gaia-dr3' then begin
          Wanted := 'GaiaDR3' + Fields[2];
          Require(Row.options.Epoch = 2016, 'Gaia reference epoch preserved');
          Require(Trim(Row.options.flabel[4]) = 'mG', 'Gaia observed band preserved');
        end else begin
          Wanted := 'HR' + Fields[2];
          Require(Row.options.Epoch = 2000, 'BSC reference epoch preserved');
          Require(Trim(Row.options.flabel[4]) = 'mV', 'BSC observed band preserved');
        end;
        Require(Actual = Wanted, 'Exact source identifier retained');
        Require(not IsNan(Row.ra) and not IsNan(Row.dec) and
          (Row.ra >= 0) and (Row.ra < 360) and (Row.dec >= -90) and (Row.dec <= 90), 'Valid free endpoint');
        Inc(Checked);
      end;
      Require(Checked = Expected, 'Every expected endpoint checked');
      FindFreeDefaultStar(ParamStr(1), 'HR99999', Row, OK);
      Require(not OK, 'Unknown identifier cannot claim success');
      Require(ConstellationYearOffset(2026, 2016, 1991.25) = 10, 'Gaia endpoint uses its2016 epoch');
      Require(ConstellationYearOffset(2026, 2000, 2016) = 26, 'BSC endpoint uses its2000 epoch');
      Require(ConstellationYearOffset(2026, 0, 1991.25) = 34.75, 'Legacy endpoint preserves fallback epoch');
      Row.options.LongName := FreeGaiaTitle;
      Row.star.comment := 'NO_PM NO_PARALLAX NO_BP NO_RP';
      Row.star.valid[vsPmra] := True; Row.star.valid[vsPmdec] := True;
      Row.star.valid[vsPx] := True; Row.star.valid[vsMagB] := True; Row.star.valid[vsMagR] := True;
      NormalizeFreeStarRecord(Row);
      Require(not Row.star.valid[vsPmra] and not Row.star.valid[vsPmdec], 'Unknown proper motion is not a measured zero');
      Require(not Row.star.valid[vsPx], 'Unknown parallax is not a measured zero');
      Require(not Row.star.valid[vsMagB], 'Unknown BP is not a measured magnitude');
      Require(not Row.star.valid[vsMagR], 'Unknown RP is not a measured magnitude');
      Row.options.LongName := 'Legacy fixture'; Row.star.valid[vsPmra] := True;
      NormalizeFreeStarRecord(Row);
      Require(Row.star.valid[vsPmra], 'Unrelated legacy records remain unchanged');
      Rejected := 0;
      RejectMap(1, 'UNSUPPORTED' + LineEnding + 'HR1' + #9 + 'gaia-dr3' + #9 + '1');
      RejectMap(2, FreeStarIdentifiersHeader);
      RejectMap(3, FreeStarIdentifiersHeader + LineEnding + 'HR1' + #9 + 'gaia-dr3' + #9 + '1' + LineEnding + 'HR1' + #9 + 'gaia-dr3' + #9 + '2');
      RejectMap(4, FreeStarIdentifiersHeader + LineEnding + 'HR1' + #9 + 'hipparcos' + #9 + '1');
      RejectMap(5, FreeStarIdentifiersHeader + LineEnding + 'HR99999' + #9 + 'gaia-dr3' + #9 + '1');
      RejectMap(6, FreeStarIdentifiersHeader + LineEnding + 'HR1' + #9 + 'gaia-dr3' + #9 + '../escape');
      Require(Rejected = 6, 'Every malformed-map vector executed');
      WriteLn('PASS: native free-star HR lookups=', Checked);
      WriteLn('PASS: 3 separate endpoint epoch vectors');
      WriteLn('PASS: 5 unknown-observation flag vectors');
      WriteLn('PASS: 6 rejected identifier metadata fixtures');
    finally Fields.Free; Rows.Free; end;
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
