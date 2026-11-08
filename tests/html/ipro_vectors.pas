// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program ipro_vectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, fpjson, IpHtml, IpHtmlNodes;
var
  Document: TIpHtml;
  Input: TFileStream;
  Output: TStringList;
  Links, Images: TJSONArray;
  Data: TJSONObject;
procedure Visit(Node: TIpHtmlNode);
var Index: Integer;
begin
  if Node is TIpHtmlNodeA then
    Links.Add(TIpHtmlNodeA(Node).HRef);
  if Node is TIpHtmlNodeIMG then
    Images.Add(TIpHtmlNodeIMG(Node).Src);
  if Node is TIpHtmlNodeMulti then
    for Index := 0 to TIpHtmlNodeMulti(Node).ChildCount - 1 do
      Visit(TIpHtmlNodeMulti(Node).ChildNode[Index]);
end;
begin
  if ParamCount <> 2 then begin WriteLn(StdErr, 'FAILED: fixture and output required'); Halt(2); end;
  Application.Initialize;
  Document := TIpHtml.Create;
  Input := TFileStream.Create(ParamStr(1), fmOpenRead);
  Links := TJSONArray.Create;
  Images := TJSONArray.Create;
  Data := TJSONObject.Create;
  Output := TStringList.Create;
  try
    Document.LoadFromStream(Input);
    Visit(Document.HtmlNode);
    Data.Add('links', Links);
    Data.Add('images', Images);
    Output.Text := Data.FormatJSON;
    Output.SaveToFile(ParamStr(2));
    WriteLn('OK: original IPro fixture parsed; links=', Links.Count, ' images=', Images.Count);
  finally
    Output.Free;
    Data.Free;
    Input.Free;
    Document.Free;
  end;
end.
