// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program https_vectors;
{$mode objfpc}{$H+}
uses cthreads, Classes, SysUtils, Dynlibs, fpjson, jsonparser, URIParser,
  httpsend, blcksock, synsock, ssl_openssl3, ssl_openssl3_lib, cu_filehash, cu_httpsgate;
type
  TVersion = function(Kind: LongInt): PAnsiChar; cdecl;
  TTLSObservation = record
    Attempted, WasVerified, Failed: Boolean;
    VerifyStatus: Integer;
  end;
  TProbeSSL = class(TSSLOpenSSL3)
  public
    function Connect: Boolean; override;
  end;
var Observation: TTLSObservation;
function TProbeSSL.Connect: Boolean;
begin
  Observation.Attempted := True;
  Result := inherited Connect;
  Observation.VerifyStatus := GetVerifyCert;
  Observation.WasVerified := Result and VerifyCert and (Observation.VerifyStatus=0);
  Observation.Failed := Observation.Failed or not Observation.WasVerified;
end;
var
  Input: TFileStream;
  Expected, Report, EndpointReport, AttemptReport, HeadersReport: TJSONObject;
  Endpoints, Results, Attempts, Errors: TJSONArray;
  Client: THTTPSend;
  Version: TVersion;
  VersionText, URL, Digest, Payload, Prefix, Line, Key: string;
  Hosts: TStringList;
  URI: TURI;
  States: array of TEndpointState;
  I, J, Attempt, Checks, VerifyCode, HeaderEnd, PrefixSize: Integer;
  HTTPResult, Passed: Boolean;
  C: Char;
procedure Require(Condition: Boolean; const MessageText: string);
begin
  Inc(Checks);
  if not Condition then raise Exception.Create(MessageText);
end;
function StateName(State: TEndpointState): string;
begin
  case State of
    esUnavailable: Result := 'unavailable';
    esVerified: Result := 'verified';
    esWrongBytes: Result := 'wrong_bytes';
    esCertificateFailure: Result := 'certificate_failure';
  end;
end;
begin
  Checks:=0; Passed:=False;
  Report:=TJSONObject.Create; Results:=TJSONArray.Create; Errors:=TJSONArray.Create;
  Report.Add('schema_version',1); Report.Add('endpoints',Results); Report.Add('errors',Errors);
  try
    try
      Require(ParamCount=3,'expected fixture, report and public CA bundle are required');
      Require(FileExists(ParamStr(3)),'public CA bundle is missing');
      Input:=TFileStream.Create(ParamStr(1),fmOpenRead or fmShareDenyWrite);
      try Expected:=TJSONObject(GetJSON(Input)); finally Input.Free; end;
      try
        Report.Add('fixture_sha256',FileSHA256(ParamStr(1)));
        Report.Add('ca_bundle_sha256',FileSHA256(ParamStr(3)));
        Endpoints:=Expected.Arrays['endpoints'];
        Require((Endpoints.Count>=2) and (Endpoints.Count<=3),'two or three pinned endpoints required');
        Hosts:=TStringList.Create;
        try
          Hosts.CaseSensitive:=False;
          for I:=0 to Endpoints.Count-1 do begin
            URL:=Endpoints.Objects[I].Get('url',''); Digest:=Endpoints.Objects[I].Get('sha256','');
            URI:=ParseURI(URL);
            Require((Pos('https://',URL)=1) and (URI.Host<>'') and (Pos('@',URL)=0),'credential-free HTTPS URL required');
            for C in URL do Require(Ord(C)>32,'control/space in HTTPS URL');
            Require(Hosts.IndexOf(URI.Host)<0,'independent endpoint hosts required'); Hosts.Add(URI.Host);
            Require(Length(Digest)=64,'pinned SHA256 required');
            for C in Digest do Require(C in ['0'..'9','a'..'f'],'invalid pinned SHA256');
            Require((Endpoints.Objects[I].Get('bytes',Int64(-1))>0) and
              (Endpoints.Objects[I].Get('bytes',Int64(-1))<=1048576),'invalid pinned payload size');
          end;
        finally Hosts.Free; end;
        Require(InitSSLInterface,'OpenSSL interface did not initialize');
        SSLImplementation := TProbeSSL;
        Pointer(Version):=GetProcedureAddress(SSLUtilHandle,'OpenSSL_version');
        Require(Assigned(Version),'OpenSSL version API is absent');
        VersionText:=StrPas(Version(0));
        Require(Pos('OpenSSL '+Expected.Get('version','')+' ',VersionText)=1,'wrong OpenSSL runtime version: '+VersionText);
        Report.Add('runtime_version',VersionText); Writeln('PASS: runtime ',VersionText);
        SetLength(States,Endpoints.Count);
        for I:=0 to Endpoints.Count-1 do begin
          URL:=Endpoints.Objects[I].Get('url',''); Digest:=Endpoints.Objects[I].Get('sha256','');
          EndpointReport:=TJSONObject.Create; Results.Add(EndpointReport);
          EndpointReport.Add('url',URL); EndpointReport.Add('expected_sha256',Digest);
          EndpointReport.Add('expected_bytes',Endpoints.Objects[I].Get('bytes',Int64(-1)));
          Attempts:=TJSONArray.Create; EndpointReport.Add('attempts',Attempts); States[I]:=esUnavailable;
          for Attempt:=1 to 4 do begin
            if Attempt>1 then Sleep(HTTPSBackoffMilliseconds(Attempt-1));
            Client:=THTTPSend.Create;
            try
              Client.UserAgent:='HTTPS build validation'; Client.Timeout:=15000;
              Client.Sock.ConnectionTimeout:=15000;
              Client.Sock.SSL.VerifyCert := True;
              Client.Sock.SSL.CertCAFile:=ParamStr(3);
              Require(Client.Sock.SSL is TProbeSSL, 'TLS observer was not installed');
              Observation:=Default(TTLSObservation);
              HTTPResult:=Client.HTTPMethod('GET',URL); VerifyCode:=Observation.VerifyStatus;
              AttemptReport:=TJSONObject.Create; Attempts.Add(AttemptReport);
              AttemptReport.Add('attempt',Attempt); AttemptReport.Add('http_status',Client.ResultCode);
              AttemptReport.Add('transport_ok',HTTPResult); AttemptReport.Add('certificate_verified',Observation.WasVerified);
              AttemptReport.Add('certificate_attempted',Observation.Attempted);
              if Observation.Attempted then AttemptReport.Add('certificate_status',VerifyCode)
              else AttemptReport.Add('certificate_status',TJSONNull.Create); AttemptReport.Add('socket_error',Client.Sock.LastError);
              AttemptReport.Add('tls_error',Client.Sock.SSL.LastErrorDesc);
              HeadersReport:=TJSONObject.Create; AttemptReport.Add('response_headers',HeadersReport);
              for Line in Client.Headers do begin
                HeaderEnd:=Pos(':',Line); if HeaderEnd<=0 then Continue;
                Key:=LowerCase(Copy(Line,1,HeaderEnd-1));
                if (Key='server') or (Key='x-github-request-id') or (Key='retry-after') or
                  (Key='content-type') or (Key='content-length') or (Key='date') or
                  (Key='via') or (Key='x-cache') or (Key='x-served-by') then
                  HeadersReport.Add(Key,Copy(Line,HeaderEnd+1,2048));
              end;
              if Client.Document.Size>512 then PrefixSize:=512 else PrefixSize:=Client.Document.Size;
              Prefix:='';
              for J:=0 to PrefixSize-1 do
                Prefix:=Prefix+IntToHex(PByte(PtrUInt(Client.Document.Memory)+PtrUInt(J))^,2);
              AttemptReport.Add('body_prefix',Prefix); AttemptReport.Add('body_prefix_encoding','hex');
              if Observation.Failed or
                (HTTPResult and not Observation.WasVerified) then States[I]:=esCertificateFailure
              else if Client.ResultCode=200 then begin
                Payload:=IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(2)))+
                  'payload-'+IntToStr(I)+'-'+IntToStr(Attempt)+'.download';
                Client.Document.SaveToFile(Payload);
                AttemptReport.Add('received_bytes',Client.Document.Size);
                AttemptReport.Add('received_sha256',FileSHA256(Payload));
                if Observation.WasVerified and HTTPResult and
                  (Client.Document.Size=Endpoints.Objects[I].Get('bytes',Int64(-1))) and
                  (FileSHA256(Payload)=Digest) then States[I]:=esVerified else States[I]:=esWrongBytes;
              end;
              AttemptReport.Add('result',StateName(States[I])); Writeln('HTTPS ',URL,' ',AttemptReport.AsJSON);
            finally Client.Free; end;
            if States[I]<>esUnavailable then Break;
          end;
          EndpointReport.Add('result',StateName(States[I]));
        end;
        Passed:=HTTPSGatePass(States);
        Require(Passed,'HTTPS endpoints lack a verified result or include wrong bytes/certificate failure');
      finally Expected.Free; end;
    except on Error: Exception do begin
      Passed:=False; Errors.Add(Error.Message); Writeln('FAILED: HTTPS checks=',Checks,' ',Error.Message);
    end; end;
    if Passed then Report.Add('result','pass') else Report.Add('result','fail'); Report.Add('checks',Checks);
    if ParamCount>=2 then begin
      with TStringList.Create do try Text:=Report.FormatJSON; SaveToFile(ParamStr(2)); finally Free; end;
    end;
    if Passed then Writeln('PASS: source-built OpenSSL verified HTTPS endpoints checks=',Checks,' failures=0');
  finally Report.Free; end;
  if not Passed then Halt(1);
end.
