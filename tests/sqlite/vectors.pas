// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program sqlite_vectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, Math, passqlite, cu_database, u_constant;
var Raw: TLiteDB; App: TCDCdb; Root, RawPath, AppPath: string;
    Kind, Lat, Lon, Elev, TZ, Name, Element: string;
    TP,Q,EC,AP,AN,IC,H,G,EQ: double; Count: integer=0;
procedure Check(OK: boolean; const Message: string);
begin
  Inc(Count); if not OK then raise Exception.Create('FAILED: '+Message);
  Writeln('PASS ',Message);
end;
begin
  Raw:=nil; App:=nil;
  try
    Check(ParamCount=1,'one isolated scratch folder required');
    Root:=IncludeTrailingPathDelimiter(ParamStr(1));
    Check(DirectoryExists(Root),'scratch parent exists');
    RawPath:=Root+'raw.db'; AppPath:=Root+'application.db';
    if FileExists(RawPath) or FileExists(AppPath) then raise Exception.Create('Refuse existing database');
    Application.Initialize;
    DefaultFormatSettings.DecimalSeparator:='.';
    Raw:=TLiteDB.Create(nil); Raw.SQLiteVersion:=sv3;
    Check(Raw.Use(RawPath),'actual SQLite backend opens');
    Check(Raw.Query('CREATE TABLE fixture (id INTEGER PRIMARY KEY, name TEXT, value REAL)'),'create synthetic table');
    Check(Raw.Query('INSERT INTO fixture VALUES (1,''O''''Brien'',1.25)'),'insert fixed quote-bearing value');
    Check(Raw.QueryOne('SELECT count(*) FROM fixture')='1','count inserted row');
    Check(Raw.Query('SELECT name,value FROM fixture WHERE id=1'),'select row');
    Check(Raw.RowCount=1,'one result row');
    Check((Raw.Results[0][0]='O''Brien') and (Raw.Results[0][1]='1.25'),'exact quoted text and numeric read');
    Raw.StartTransaction;
    Check(Raw.Query('UPDATE fixture SET value=2.5 WHERE id=1'),'transaction update');
    Check(Raw.QueryOne('SELECT value FROM fixture WHERE id=1')='2.5','transaction sees update');
    Raw.Rollback;
    Check(Raw.QueryOne('SELECT value FROM fixture WHERE id=1')='1.25','rollback restores row');
    Check(Raw.Query('DELETE FROM fixture WHERE id=1'),'delete row');
    Check(Raw.QueryOne('SELECT count(*) FROM fixture')='0','delete persisted');
    Raw.Free; Raw:=nil;
    App:=TCDCdb.Create(nil);
    Check(App.ConnectDB(AppPath),'actual application connects SQLite');
    Check(App.CheckDB,'application creates its unchanged schema');
    Check(App.UpdateCity(0,'ZZ','Synthetic Observatory','P','12.5','-45.25','100','0')='','application adds observatory');
    Check(App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'application reads observatory');
    Check((Kind='P') and (StrToFloat(Lat)=12.5) and (StrToFloat(Lon)=-45.25) and
      (StrToFloat(Elev)=100),'observatory coordinates round trip');
    Check(App.UpdateCity(StrToInt(CdcMinLocid),'ZZ','Synthetic Observatory','P','13.5','-44.25','101','0')='','application updates observatory');
    Check(App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'reads updated observatory');
    Check((StrToFloat(Lat)=13.5) and (StrToFloat(Elev)=101),'updated numeric values');
    Check(App.DeleteCity(StrToInt(CdcMinLocid))='','application deletes observatory');
    Check(not App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'deleted observatory absent');
    Check(App.AddCom('W7TEST','2026.1.2.5','2461042.5','1.25','0.5','20','30','40','8','4','Synthetic Comet','2000')='OK!','application inserts comet elements');
    Check(App.GetComElem('W7TEST',2461042.5,TP,Q,EC,AP,AN,IC,H,G,EQ,Name,Element),'application reads comet elements');
    Check((Q=1.25) and (EC=0.5) and (AP=20) and (AN=30) and (IC=40) and
      (H=8) and (G=4) and (EQ=2000),'comet numeric values round trip');
    Check((Name='Synthetic Comet') and (Element='1'),'comet name and element identity');
    App.Free; App:=TCDCdb.Create(nil);
    Check(App.ConnectDB(AppPath),'application reopens database');
    Check(App.CheckDB,'unchanged schema remains valid');
    Check(App.GetComElem('W7TEST',2461042.5,TP,Q,EC,AP,AN,IC,H,G,EQ,Name,Element),'comet persists across reopen');
    App.Free; App:=nil;
    Check(Count=31,'exact nonempty check count');
    Writeln('PASS: SQLite application suite checks=',Count);
  except on E: Exception do begin Writeln(StdErr,E.ClassName,': ',E.Message); Halt(1); end; end;
  Raw.Free; App.Free;
  if FileExists(RawPath) then if not DeleteFile(RawPath) then Halt(1);
  if FileExists(AppPath) then if not DeleteFile(AppPath) then Halt(1);
end.
