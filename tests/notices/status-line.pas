// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program status_line;

{ Checks that cu_status_line joins two-line status messages onto one line, as the
  macOS status bar shows them. }

{$mode objfpc}{$H+}

uses SysUtils, cu_status_line;

var
  Checks, Failures: Integer;

procedure Expect(const Input, Expected: string);
var
  Actual: string;
begin
  Inc(Checks);
  Actual := OneLineStatus(Input);
  if Actual <> Expected then
  begin
    Inc(Failures);
    WriteLn('FAILED: ', QuotedStr(Input), ' gave ', QuotedStr(Actual), ', not ',
      QuotedStr(Expected));
  end;
end;

begin
  Checks := 0;
  Failures := 0;
  Expect('Az:+74 Alt:+29 ' + #13#10 + 'RA:  8h05m DE:+30',
    'Az:+74 Alt:+29' + StatusSeparator + 'RA:  8h05m DE:+30');
  Expect('Az:+74' + #10 + 'RA: 8h', 'Az:+74' + StatusSeparator + 'RA: 8h');
  Expect('M 31  Galaxy' + #13#10, 'M 31  Galaxy');
  Expect(#13#10 + 'second only', 'second only');
  Expect('one' + #13#10 + '   ' + #13#10 + 'three', 'one' + StatusSeparator + 'three');
  Expect('single line', 'single line');
  Expect('', '');
  if (Failures = 0) and (StatusCornerInset >= 12) and (StatusLinePadding > 0) then
    WriteLn(Format('PASS: %d status line checks', [Checks]))
  else
  begin
    if StatusCornerInset < 12 then
      WriteLn('FAILED: the inset must clear the 16-point window corner');
    Halt(1);
  end;
end.
