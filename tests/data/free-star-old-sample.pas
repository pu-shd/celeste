// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program FreeStarOldSample;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, fpjson, jsonparser, gcatunit, cu_freestars;
var Data: TJSONData; Samples: TJSONArray; Item: TJSONObject; Lines: TStringList;
    Before, After: GCatRec; OK: Boolean; I, GaiaCount, BrightCount: Integer;
    AR1, DE1, AR2, DE2, Separation, Delta, MaxSeparation, MaxV, MaxGV: Double;
    ExpectedID: String;
procedure Require(Value: Boolean; const Description: String);
begin if not Value then raise Exception.Create(Description); end;
procedure Epoch2000(const Row: GCatRec; out RA, Dec: Double);
var Years: Double;
begin
  Require(Row.star.valid[vsPmra] and Row.star.valid[vsPmdec], 'Measured motion needed for common epoch');
  Years := 2000 - Row.options.Epoch;
  Dec := Row.dec + Years * Row.star.pmdec / 3600;
  RA := Row.ra + Years * Row.star.pmra / (3600 * Cos(DegToRad(Row.dec)));
end;
begin
  try
    Require(ParamCount = 3, 'Expected old primary, new primary and fixed sample JSON');
    Lines := TStringList.Create;
    try Lines.LoadFromFile(ParamStr(3)); Data := GetJSON(Lines.Text); finally Lines.Free; end;
    try
      Samples := TJSONObject(Data).Arrays['samples']; Require(Samples.Count = 24, 'Frozen24 sample rows');
      for I := 0 to Samples.Count - 1 do begin
        Item := TJSONObject(Samples[I]);
        FindFreeDefaultStar(ParamStr(1),Item.Strings['hr'],Before,OK);
        Require(OK,'Old HR identity resolves: ' + Item.Strings['hr']);
        FindFreeDefaultStar(ParamStr(2),Item.Strings['hr'],After,OK);
        Require(OK,'New HR identity resolves: ' + Item.Strings['hr']);
        if Item.Strings['source'] = 'gaia-dr3' then ExpectedID := 'GaiaDR3' + Item.Strings['identifier']
        else ExpectedID := Item.Strings['hr'];
        Require(StringReplace(After.star.id,' ','',[rfReplaceAll]) = ExpectedID, 'Exact new source identifier');
        Epoch2000(Before,AR1,DE1); Epoch2000(After,AR2,DE2);
        AR1 := DegToRad(AR1); AR2 := DegToRad(AR2); DE1 := DegToRad(DE1); DE2 := DegToRad(DE2);
        Separation := 2 * ArcSin(Min(1,Sqrt(Sqr(Sin((DE2-DE1)/2)) +
          Cos(DE1)*Cos(DE2)*Sqr(Sin((AR2-AR1)/2))))) * 180/Pi * 3600;
        Require(Separation <= 5,'Recorded5arcsec common-epoch position bound: ' + Item.Strings['hr']);
        MaxSeparation := Max(MaxSeparation,Separation); Delta := Abs(After.star.magv - Before.star.magv);
        if Item.Strings['source'] = 'gaia-dr3' then begin
          Require(Delta <= 3,'Recorded different-passband sanity bound'); Inc(GaiaCount); MaxGV := Max(MaxGV,Delta);
        end else begin
          Require(Delta <= 1.5,'Recorded V variability bound'); Inc(BrightCount); MaxV := Max(MaxV,Delta);
        end;
        WriteLn('PASS: ',Item.Strings['hr'],' identity and common-epoch position; band=',Item.Strings['source']);
      end;
      Require((GaiaCount = 12) and (BrightCount = 12),'Both fixed sample groups complete');
      WriteLn('PASS: fixed old-catalog sample=24 gaia=12 bright=12');
      WriteLn('MAX separation_arcsec=',MaxSeparation:0:9,' V_difference=',MaxV:0:6,' G_minus_V_absolute=',MaxGV:0:6);
    finally Data.Free; end;
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
