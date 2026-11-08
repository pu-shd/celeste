// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program vectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, Math, cu_primaryeph, uDE,
  cu_planet, u_constant, cu_filehash;
var Rows, Fields: TStringList;
    Planet: TPlanet;
    I, J, Target, Center, LegacyTarget, LegacyCenter, Count: integer;
    JD, CrossNorm, Dot, Angle, Maximum: double;
    Expected, Actual, Solar: TPrimaryVector;
    Legacy: Array_5D;
    Cross: array[0..2] of double;
    P: TPlanData;
    HashFixture: TFileStream;
    ABC: AnsiString;
procedure Check(OK: boolean; const Message: string);
begin
  if not OK then begin Writeln('FAILED: ', Message); Halt(1); end;
  Inc(Count);
end;
function LegacyID(Value: integer): integer;
begin
  case Value of
    1,2,4..9: Result:=Value;
    399: Result:=3;
    301: Result:=10;
    10: Result:=11;
    0: Result:=12;
    3: Result:=13;
    else Result:=-1;
  end;
end;
begin
  Check(ParamCount=4, 'usage: vectors CSV kernel-folder library-folder hash-test-path');
  HashFixture:=TFileStream.Create(ParamStr(4),fmCreate);
  HashFixture.Free;
  Check(FileSHA256(ParamStr(4))='e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'NIST empty SHA-256');
  HashFixture:=TFileStream.Create(ParamStr(4),fmCreate);
  ABC:='abc'; HashFixture.WriteBuffer(ABC[1],Length(ABC)); HashFixture.Free;
  Check(FileSHA256(ParamStr(4))='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'NIST abc SHA-256');
  DeleteFile(ParamStr(4));
  Application.Initialize;
  Appdir:=IncludeTrailingPathDelimiter(ParamStr(3));
  Planet:=TPlanet.Create(nil);
  Rows:=TStringList.Create;
  Fields:=TStringList.Create;
  Fields.StrictDelimiter:=true;
  Fields.Delimiter:=',';
  try
    Planet.SetDE(ParamStr(2), ParamStr(2));
    Rows.LoadFromFile(ParamStr(1));
    Check(Rows.Count=520, 'all 520 frozen Horizons states required');
    Maximum:=0;
    for I:=0 to Rows.Count-1 do begin
      Fields.DelimitedText:=Rows[I];
      Check(Fields.Count=9, 'complete numeric state');
      Target:=StrToInt(Fields[0]); Center:=StrToInt(Fields[1]);
      JD:=StrToFloat(Fields[2]);
      for J:=0 to 5 do Expected[J]:=StrToFloat(Fields[J+3]);
      Check(Planet.load_de(JD), 'application loads CALCEPH kernel for every epoch');
      Check(PrimaryActive and (de_type=441), 'primary path is DE441');
      Check(PrimaryCompute(JD, Target, Center, true, Actual), 'NAIF state computed');
      Cross[0]:=Actual[1]*Expected[2]-Actual[2]*Expected[1];
      Cross[1]:=Actual[2]*Expected[0]-Actual[0]*Expected[2];
      Cross[2]:=Actual[0]*Expected[1]-Actual[1]*Expected[0];
      CrossNorm:=Sqrt(Sqr(Cross[0])+Sqr(Cross[1])+Sqr(Cross[2]));
      Dot:=Actual[0]*Expected[0]+Actual[1]*Expected[1]+Actual[2]*Expected[2];
      Angle:=ArcTan2(CrossNorm, Dot)*180/Pi*3600;
      Maximum:=Max(Maximum,Angle);
      Check(Angle<=0.1, 'Horizons position <=0.1 arcsec, row '+IntToStr(I));
      for J:=3 to 5 do Check(Abs(Actual[J]-Expected[J])<=1e-10, 'Horizons velocity AU/day');
      LegacyTarget:=LegacyID(Target); LegacyCenter:=LegacyID(Center);
      Check(Calc_Planet_de(JD,LegacyTarget,Legacy,true,LegacyCenter,true), 'actual legacy application API');
      for J:=0 to 5 do Check(Abs(Legacy[J]-Actual[J])<=1e-12, 'application body/center/unit mapping');
      if (Target in [1,2,4,5,6,7,8,9]) and (Center=10) then begin
        Planet.Plan(Target,JD,P);
        Check(Planet.eph_method='DE441','chart planetary path chooses DE441');
        Check(PrimaryCompute(JD,10,0,true,Solar),'Sun barycentric offset');
        Check(Abs(P.x-Solar[0]-Expected[0])<1e-10,'chart x heliocentric correspondence');
        Check(Abs(P.y-Solar[1]-Expected[1])<1e-10,'chart y heliocentric correspondence');
        Check(Abs(P.z-Solar[2]-Expected[2])<1e-10,'chart z heliocentric correspondence');
      end;
    end;
    Check(not PrimaryCompute(PrimaryStart-1,301,399,true,Actual),'before range fails');
    Check(not PrimaryCompute(PrimaryStop+1,301,399,true,Actual),'after range fails');
    Check(not PrimaryLegacy(2451545,14,0,true,Actual),'missing nutations use existing fallback');
    PrimaryClose;
    Check(not PrimaryCompute(2451545,301,399,true,Actual),'closed kernel fails');
    Writeln('PASS: CALCEPH/Horizons 520 states; checks=',Count,
      '; max_arcsec=',FloatToStr(Maximum));
  finally
    Fields.Free; Rows.Free; Planet.Free;
  end;
end.
