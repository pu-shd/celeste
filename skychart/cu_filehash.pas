// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_filehash;
{$mode objfpc}{$H+}
interface
function FileSHA256(const Filename: string): string;
implementation
uses Classes, SysUtils, Dynlibs, ssl_openssl3_lib;
type TNew = function: pointer; cdecl;
     TFree = procedure(Context: pointer); cdecl;
     TInit = function(Context, Algorithm, Engine: pointer): longint; cdecl;
     TUpdate = function(Context, Data: pointer; Size: SizeUInt): longint; cdecl;
     TFinal = function(Context, Digest: pointer; Length: PLongWord): longint; cdecl;
function FileSHA256(const Filename: string): string;
var NewContext: TNew;
    FreeContext: TFree;
    Init: TInit;
    Update: TUpdate;
    Finish: TFinal;
    Context: pointer;
    Stream: TFileStream;
    Buffer: array[0..65535] of byte;
    Digest: array[0..31] of byte;
    Count, I: integer;
    Length: longword;
begin
  Result:='';
  if not InitSSLInterface then raise Exception.Create('SHA-256: OpenSSL unavailable');
  NewContext:=TNew(GetProcedureAddress(SSLUtilHandle,'EVP_MD_CTX_new'));
  FreeContext:=TFree(GetProcedureAddress(SSLUtilHandle,'EVP_MD_CTX_free'));
  Init:=TInit(GetProcedureAddress(SSLUtilHandle,'EVP_DigestInit_ex'));
  Update:=TUpdate(GetProcedureAddress(SSLUtilHandle,'EVP_DigestUpdate'));
  Finish:=TFinal(GetProcedureAddress(SSLUtilHandle,'EVP_DigestFinal_ex'));
  if not Assigned(NewContext) or not Assigned(FreeContext) or not Assigned(Init)
     or not Assigned(Update) or not Assigned(Finish) then
    raise Exception.Create('SHA-256: required digest interface unavailable');
  Context:=NewContext();
  if Context=nil then raise Exception.Create('SHA-256: context allocation failed');
  try
    if Init(Context,EvpGetDigestByName('SHA256'),nil)<>1 then
      raise Exception.Create('SHA-256: initialization failed');
    Stream:=TFileStream.Create(Filename,fmOpenRead or fmShareDenyWrite);
    try
      repeat
        Count:=Stream.Read(Buffer,SizeOf(Buffer));
        if (Count>0) and (Update(Context,@Buffer[0],Count)<>1) then
          raise Exception.Create('SHA-256: update failed');
      until Count=0;
    finally Stream.Free; end;
    if (Finish(Context,@Digest[0],@Length)<>1) or (Length<>32) then
      raise Exception.Create('SHA-256: finalization failed');
    for I:=0 to 31 do Result:=Result+LowerCase(IntToHex(Digest[I],2));
  finally FreeContext(Context); end;
end;
end.
