// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program content_vectors;
{$mode objfpc}{$H+}
uses Classes, SysUtils, fpjson, jsonparser, cu_htmlcontent;
var Checks: Integer = 0;
procedure Require(Condition: Boolean; const Name: string);
begin
  if not Condition then begin WriteLn(StdErr, 'FAILED: ', Name); Halt(1); end;
  Inc(Checks);
end;
var Links: TStringList; Input: TStringList; Expected: TJSONData; Images: TLocalImages;
  Rendered, URL, Original: string; Index: Integer;
begin
  Links := TStringList.Create;
  Input := TStringList.Create;
  Expected := nil;
  try
    Input.LoadFromFile('tests/html/detail.html');
    Original := Input.Text;
    Rendered := PrepareHTML(Original, Links);
    Input.LoadFromFile('tests/html/expected.json');
    Expected := GetJSON(Input.Text);
    Require(Links.Count = Expected.FindPath('links').Count, 'baseline link count');
    for Index := 0 to Links.Count - 1 do begin
      Require(Links[Index] = Expected.FindPath('links').Items[Index].AsString, 'baseline decoded href');
      Require(ResolveLink(HTMLLinkPrefix + IntToStr(Index), Links, URL) and (URL = Links[Index]), 'token callback round trip');
    end;
    Require(Pos('<table><tr><td>RA</td><td>12h 34m</td></tr></table>', Rendered) > 0, 'table markup preserved');
    Require(Pos('<img src="/work/tests/html/object.svg" alt="Object image">', Rendered) > 0, 'image reference preserved');
    Require(not ResolveLink('https://example.invalid/', Links, URL), 'unmapped navigation rejected');
    Require(not ResolveLink(HTMLLinkPrefix + '-1', Links, URL), 'negative token rejected');
    Require(not ResolveLink(HTMLLinkPrefix + '9999', Links, URL), 'out of range token rejected');
    Require(not ResolveLink(HTMLLinkPrefix + '0x', Links, URL), 'malformed token rejected');
    Require(not ResolveLink(HTMLLinkPrefix + '+0', Links, URL), 'signed token rejected');
    Require(CSSFontFamily('New York') = '"New York"', 'font family quoted');
    Require(CSSFontFamily('a"b') = '"a\"b"', 'font family quote escaped');
    Require(Pos('<', CSSFontFamily('</style>')) = 0, 'font family cannot terminate style');
    Require(Pos(#10, CSSFontFamily('a' + #10 + 'b')) = 0, 'font family control escaped');
    Require(DecodeHTMLAttribute('&amp;lt;') = '&lt;', 'entities decoded once');
    Require(DecodeHTMLAttribute('&quot;&apos;&lt;&gt;&amp;') = '"' + #39 + '<>&', 'quoted entities');
    Require(DecodeHTMLAttribute('&#65;&#x41;') = 'AA', 'numeric entities');
    Require(DecodeHTMLAttribute('&alpha;') = #$CE#$B1, 'FCL named entity table');
    Require(DecodeHTMLAttribute('&#x1F31F;') = #$F0#$9F#$8C#$9F, 'non-BMP UTF-8');
    Require(DecodeHTMLAttribute('&#0;&#xD800;&unknown;') = '&#0;&#xD800;&unknown;', 'invalid entities remain literal');
    Original := '<p>' + #$CE#$B1 + ' ' + #$F0#$9F#$8C#$9F + '</p>';
    Require(PrepareHTML(Original, Links) = Original, 'UTF-8 markup bytes preserved');
    Require(DecodeHTMLAttribute(#$CE#$B1) = #$CE#$B1, 'UTF-8 attribute bytes preserved');
    Rendered := PrepareHTML('<A class="x" HREF = '+#39+'one&amp;two'+#39+'><b>link</b></A>', Links);
    Require((Links.Count = 1) and (Links[0] = 'one&amp;two'), 'case and quoted attribute');
    Require(Pos('<b>link</b>', Rendered) > 0, 'inline markup preserved');
    Rendered := PrepareHTML('<a href=https://example.invalid/a?q=1>go</a>', Links);
    Require((Links.Count = 1) and (Links[0] = 'https://example.invalid/a?q=1'), 'unquoted attribute');
    Original := '<!-- <a href="ignored"> --><script>"<a href=ignored>"</script><img href="ignored" src="image.png">';
    Rendered := PrepareHTML(Original, Links);
    Require((Links.Count = 0) and (Rendered = Original), 'comments, raw script and unrelated attributes preserved');
    Require(Pos('Object details', HTMLPlainText('<h1>Object details</h1><p>RA &amp; DE</p>')) > 0, 'portable text content');
    Require(Pos('RA & DE', HTMLPlainText('<h1>Object details</h1><p>RA &amp; DE</p>')) > 0, 'portable entity decoding');
    Require(Pos('hidden', HTMLPlainText('<script>hidden</script><p>Visible</p>')) = 0, 'raw script omitted from portable text');
    // Issue #47: absolute local <img> sources become markers the macOS view
    // replaces with attachments it loads itself.
    Rendered := ExtractLocalImages('<p>A</p><IMG alt="x" SRC="/Users/a b/Library/Application Support/Celeste/tmp/info.png" border="0" width="200" height=200><br>', Images);
    Require(Length(Images) = 1, 'local image found');
    Require(Images[0].Path = '/Users/a b/Library/Application Support/Celeste/tmp/info.png', 'local image path with spaces');
    Require((Images[0].Width = 200) and (Images[0].Height = 200), 'local image declared size');
    Require(Rendered = '<p>A</p>' + LocalImageMarker(0) + '<br>', 'local image tag replaced by marker');
    Rendered := ExtractLocalImages('<img src="/a&amp;b.png"><img src="/c.jpg" width="0" height="x">', Images);
    Require((Length(Images) = 2) and (Images[0].Path = '/a&b.png'), 'local image entity decoded');
    Require((Images[1].Width = 0) and (Images[1].Height = 0), 'invalid image size ignored');
    Require(Rendered = LocalImageMarker(0) + LocalImageMarker(1), 'consecutive images marked in order');
    Require(LocalImageMarker(1) <> Copy(LocalImageMarker(10), 1, Length(LocalImageMarker(1))), 'markers are not prefixes of each other');
    Original := '<img src="relative.png"><img src="https://example.invalid/x.png"><!-- <img src="/hidden.png"> --><script>"<img src=/s.png>"</script>';
    Rendered := ExtractLocalImages(Original, Images);
    Require((Length(Images) = 0) and (Rendered = Original), 'relative, remote, commented and scripted images left alone');
    WriteLn('OK: HTML content vectors checks=', Checks, ' failures=0');
  finally
    Expected.Free;
    Input.Free;
    Links.Free;
  end;
end.
