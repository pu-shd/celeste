// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program ProfileImportDriver;
{$mode objfpc}{$H+}
uses SysUtils, cu_profileimport;
var ResultCode: TProfileImportResult;
begin
  try
    if (ParamCount <> 3) or ((ParamStr(3) <> 'accept') and (ParamStr(3) <> 'decline')) then
      raise EProfileImportError.Create('Expected source, target and explicit accept/decline');
    ResultCode := ImportPreviousProfile(ParamStr(1), ParamStr(2), ParamStr(3) = 'accept');
    case ResultCode of
      pirImported: WriteLn('PROFILE_IMPORT result=imported');
      pirDeclined: WriteLn('PROFILE_IMPORT result=declined');
      pirAlreadyPresent: raise EProfileImportError.Create('Fixture target already exists');
      pirSourceMissing: raise EProfileImportError.Create('Fixture source is missing');
    end;
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
