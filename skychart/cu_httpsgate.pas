// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_httpsgate;
{$mode objfpc}{$H+}
interface
uses SysUtils;
type
  TEndpointState = (esUnavailable, esVerified, esWrongBytes, esCertificateFailure);
function HTTPSGatePass(const States: array of TEndpointState): Boolean;
function HTTPSBackoffMilliseconds(Retry: Integer): Cardinal;
implementation
function HTTPSGatePass(const States: array of TEndpointState): Boolean;
var State: TEndpointState;
begin
  Result := False;
  for State in States do
    case State of
      esVerified: Result := True;
      esWrongBytes, esCertificateFailure: Exit(False);
    end;
end;
function HTTPSBackoffMilliseconds(Retry: Integer): Cardinal;
begin
  case Retry of
    1: Result := 5000;
    2: Result := 20000;
    3: Result := 60000;
    else raise ERangeError.Create('HTTPS retry is outside the bounded schedule');
  end;
end;
end.
