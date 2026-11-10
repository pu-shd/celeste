// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program https_policy_vectors;
{$mode objfpc}{$H+}
uses SysUtils, cu_httpsgate;
var Checks: Integer;
procedure Require(Condition: Boolean; const Name: string);
begin
  Inc(Checks);
  if not Condition then begin Writeln('FAILED: ',Name); Halt(1); end;
  Writeln('PASS: ',Name);
end;
begin
  Checks := 0;
  Require(not HTTPSGatePass([]), 'empty results fail closed');
  Require(not HTTPSGatePass([esUnavailable,esUnavailable]), 'all unavailable');
  Require(not HTTPSGatePass([esVerified,esWrongBytes]), 'wrong bytes despite success');
  Require(not HTTPSGatePass([esWrongBytes,esVerified]), 'wrong bytes before success');
  Require(not HTTPSGatePass([esVerified,esCertificateFailure]), 'certificate failure despite success');
  Require(not HTTPSGatePass([esCertificateFailure,esVerified]), 'certificate failure before success');
  Require(HTTPSGatePass([esUnavailable,esVerified]), 'outage plus correct');
  Require(HTTPSGatePass([esVerified,esUnavailable]), 'correct plus outage');
  Require(HTTPSGatePass([esVerified,esVerified]), 'all correct');
  Require(HTTPSBackoffMilliseconds(1)=5000, 'first bounded backoff');
  Require(HTTPSBackoffMilliseconds(2)=20000, 'second bounded backoff');
  Require(HTTPSBackoffMilliseconds(3)=60000, 'third bounded backoff');
  try
    HTTPSBackoffMilliseconds(4);
    Require(False,'unbounded retry rejected');
  except on E: ERangeError do Require(True,'unbounded retry rejected'); end;
  Writeln('PASS: HTTPS policy checks=',Checks,' failures=0');
end.
