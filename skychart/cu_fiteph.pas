// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_fiteph;
{$mode objfpc}{$H+}{$B-}
interface
uses cu_primaryeph;
function FitLoad(const Filename: string): boolean;
function FitCompute(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
procedure FitClose;
var FitStart, FitStop: double;
    FitFilename: string;
implementation
uses Classes, SysUtils, Math, fpjson, jsonparser, cu_filehash;
const ExpectedHash = 'b661ff5cedd47e2a3b88d5efcc355f58226d9b6eaa24da2bc8a02f5a64fcb042';
type
  THeader = packed record
    Magic: array[0..7] of char;
    InfoSize, BodyCount, RecordCount, Flags: longword;
    StartJD, StopJD: double;
  end;
  TBody = packed record
    Target, Center: longint;
    First, Count: longword;
  end;
  TAxis = packed record
    ConstantValue: double;
    Higher: array[1..18] of single;
  end;
  TFitRecord = packed record
    StartJD, StopJD: double;
    Axes: array[0..2] of TAxis;
  end;
var Bodies: array of TBody;
    Records: array of TFitRecord;

procedure Require(OK: boolean; const Message: string);
begin
  if not OK then raise Exception.Create('Invalid fitted ephemeris: ' + Message);
end;
function Finite(Value: double): boolean;
begin
  Result := not IsNan(Value) and not IsInfinite(Value);
end;
procedure FitClose;
begin
  SetLength(Bodies,0); SetLength(Records,0);
  FitFilename := ''; FitStart := 0; FitStop := 0;
end;
function BodyIndex(Target: integer): integer;
var I: integer;
begin
  for I:=0 to High(Bodies) do if Bodies[I].Target=Target then exit(I);
  Result := -1;
end;
function FitLoad(const Filename: string): boolean;
var Stream: TFileStream;
    Header: THeader;
    Info: TJSONData;
    Text: AnsiString;
    I, J, K, B, Depth: integer;
    Cursor: int64;
begin
  if (FitFilename=Filename) and (Length(Records)>0) then exit(true);
  FitClose;
  Result := false;
  try
    Require(FileSHA256(Filename)=ExpectedHash,'SHA-256');
    Stream := TFileStream.Create(Filename,fmOpenRead or fmShareDenyWrite);
    try
      Require((SizeOf(Header)=40) and (SizeOf(TBody)=16) and
        (SizeOf(TFitRecord)=256),'native layout');
      Require((Stream.Size>=40) and (Stream.Size<=1073741824),'file size');
      Stream.ReadBuffer(Header,SizeOf(Header));
      Require((Header.Magic='CATOEPH1') and (Header.Flags=0),'version');
      Require((Header.InfoSize>0) and (Header.InfoSize<=65536) and
        (Header.BodyCount>0) and (Header.BodyCount<=64) and
        (Header.RecordCount>0) and (Header.RecordCount<=2000000),'counts');
      Require(Finite(Header.StartJD) and Finite(Header.StopJD) and
        (Header.StartJD<Header.StopJD),'coverage');
      Require(Stream.Size=40+int64(Header.InfoSize)+int64(Header.BodyCount)*16+
        int64(Header.RecordCount)*256,'exact byte length');
      SetLength(Text,Header.InfoSize); Stream.ReadBuffer(Text[1],Length(Text));
      Info := GetJSON(Text);
      try
        Require(Info.JSONType=jtObject,'metadata object');
        Require((Info.FindPath('frame').AsString='ICRF') and
          (Info.FindPath('time_scale').AsString='TDB') and
          (Info.FindPath('units').AsString='km') and
          (Info.FindPath('producer').AsString='catoastro contributors') and
          (Info.FindPath('degree').AsInteger=18) and
          (Info.FindPath('record_size').AsInteger=256),'metadata contracts');
      finally Info.Free; end;
      SetLength(Bodies,Header.BodyCount);
      Stream.ReadBuffer(Bodies[0],Length(Bodies)*SizeOf(TBody));
      Cursor:=0;
      for I:=0 to High(Bodies) do begin
        Require((Bodies[I].Target>0) and (Bodies[I].Center>=0) and
          (Bodies[I].First=Cursor) and (Bodies[I].Count>0) and
          (Cursor+Bodies[I].Count<=Header.RecordCount),'body table');
        if I>0 then Require(Bodies[I].Target>Bodies[I-1].Target,'body order');
        Inc(Cursor,Bodies[I].Count);
      end;
      Require(Cursor=Header.RecordCount,'record ownership');
      for I:=0 to High(Bodies) do begin
        B:=I; Depth:=0;
        while Bodies[B].Center<>0 do begin
          B:=BodyIndex(Bodies[B].Center); Inc(Depth);
          Require((B>=0) and (Depth<=Length(Bodies)),'center graph');
        end;
      end;
      SetLength(Records,Header.RecordCount);
      Stream.ReadBuffer(Records[0],Length(Records)*SizeOf(TFitRecord));
      for I:=0 to High(Records) do begin
        Require(Finite(Records[I].StartJD) and Finite(Records[I].StopJD) and
          (Records[I].StartJD<Records[I].StopJD),'record dates');
        for J:=0 to 2 do begin
          Require(Finite(Records[I].Axes[J].ConstantValue),'constant coefficient');
          for K:=1 to 18 do Require(Finite(Records[I].Axes[J].Higher[K]),'coefficient');
        end;
      end;
      for I:=0 to High(Bodies) do begin
        B:=Bodies[I].First;
        Require((Records[B].StartJD=Header.StartJD) and
          (Records[B+Bodies[I].Count-1].StopJD=Header.StopJD),'body coverage');
        for J:=B+1 to B+Bodies[I].Count-1 do
          Require(Records[J-1].StopJD=Records[J].StartJD,'gap or overlap');
      end;
      FitStart:=Header.StartJD; FitStop:=Header.StopJD; FitFilename:=Filename;
      Result:=true;
    finally Stream.Free; end;
  except FitClose; end;
end;
function AbsoluteState(JD: double; Target, Depth: integer;
  out PV: TPrimaryVector): boolean;
var B,L,R,M,A,K: integer;
    X,Span,T0,T1,T2,D0,D1,D2,C: double;
    Parent: TPrimaryVector;
begin
  FillChar(PV,SizeOf(PV),0);
  if Target=0 then exit(true);
  if Depth>Length(Bodies) then exit(false);
  B:=BodyIndex(Target); if B<0 then exit(false);
  L:=Bodies[B].First; R:=L+Bodies[B].Count;
  while L+1<R do begin
    M:=L+(R-L) div 2;
    if Records[M].StartJD<=JD then L:=M else R:=M;
  end;
  if (JD<Records[L].StartJD) or (JD>Records[L].StopJD) then exit(false);
  Span:=Records[L].StopJD-Records[L].StartJD;
  X:=(JD-Records[L].StartJD)*2/Span-1;
  for A:=0 to 2 do begin
    T0:=1; T1:=X; D0:=0; D1:=1;
    PV[A]:=Records[L].Axes[A].ConstantValue+Records[L].Axes[A].Higher[1]*T1;
    PV[A+3]:=Records[L].Axes[A].Higher[1];
    for K:=2 to 18 do begin
      T2:=2*X*T1-T0; D2:=2*T1+2*X*D1-D0;
      C:=Records[L].Axes[A].Higher[K];
      PV[A]:=PV[A]+C*T2; PV[A+3]:=PV[A+3]+C*D2;
      T0:=T1; T1:=T2; D0:=D1; D1:=D2;
    end;
    PV[A+3]:=PV[A+3]*2/Span;
  end;
  Result:=AbsoluteState(JD,Bodies[B].Center,Depth+1,Parent);
  if Result then for A:=0 to 5 do PV[A]:=PV[A]+Parent[A];
end;
function FitCompute(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
var Observer: TPrimaryVector;
    I: integer;
    Scale: double;
begin
  FillChar(PV,SizeOf(PV),0); Result:=false;
  if (FitFilename='') or not Finite(JD) or (JD<FitStart) or (JD>FitStop) or
    (Target<0) or (Center<0) then exit;
  if not AbsoluteState(JD,Target,0,PV) or
    not AbsoluteState(JD,Center,0,Observer) then begin
    FillChar(PV,SizeOf(PV),0); exit;
  end;
  Scale:=1; if InAU then Scale:=149597870.7;
  for I:=0 to 5 do begin
    PV[I]:=(PV[I]-Observer[I])/Scale;
    if not Finite(PV[I]) then begin FillChar(PV,SizeOf(PV),0); exit; end;
  end;
  Result:=true;
end;
finalization FitClose;
end.
