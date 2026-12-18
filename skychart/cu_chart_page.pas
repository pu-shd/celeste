// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_chart_page;

{ Draws a chart's printed page on any canvas, for the macOS print panel
  (cu_chart_print). It follows Tf_chart.PrintChart: the chart's printing copy
  takes the chart's settings and time, the colors become printable (except
  "as on screen"), and the margins, header and footer are laid out as for a
  printer. Color and black and white are drawn as lines and text, so they stay
  sharp at any size; "as on screen" is drawn as a picture, as Celeste's bitmap
  printing does. }

{$mode objfpc}{$H+}

interface

uses
  Graphics, fu_chart, cu_chart_print;

procedure DrawChartPage(Chart: Tf_chart; Canvas: TCanvas; Width, Height, Resolution: Integer;
  const Options: TChartPrintOptions);

implementation

uses
  Math, u_constant, u_util, cu_skychart;

const
  { Millimetres, as Tf_chart.PrintChart uses. }
  HeaderMillimetres = 10;
  FooterMillimetres = 20;

procedure UsePrintableColors(Chart: Tskychart; ColorMode: Integer);
var
  i: Integer;
begin
  if ColorMode = 2 then
    Exit;
  // Lines for stars, nebulae and planets, on a white page.
  Chart.plot.cfgplot.starplot := 0;
  Chart.plot.cfgplot.nebplot := 0;
  if Chart.plot.cfgplot.plaplot = 2 then
    Chart.plot.cfgplot.plaplot := 1;
  Chart.plot.cfgplot.autoskycolor := False;
  if ColorMode = 0 then
  begin
    Chart.plot.cfgplot.color[0] := clWhite;
    Chart.plot.cfgplot.color[11] := clBlack;
  end
  else
    Chart.plot.cfgplot.color := DfWBColor;
  for i := 1 to numlabtype do
    Chart.plot.cfgplot.LabelColor[i] := clBlack;
  Chart.plot.cfgplot.bgColor := Chart.plot.cfgplot.color[0];
end;

procedure DrawChartPage(Chart: Tf_chart; Canvas: TCanvas; Width, Height, Resolution: Integer;
  const Options: TChartPrintOptions);
var
  sc: Tskychart;
  HeaderHeight, FooterHeight: Integer;
begin
  if (Chart = nil) or (Canvas = nil) or (Width <= 0) or (Height <= 0) or (Resolution <= 0) then
    Exit;
  // The chart's printing copy, made the first time as PrintChart makes it.
  if Chart.prtImage = nil then
    Chart.prtImage := TChartDrawingControl.Create(Chart);
  if Chart.prtsc = nil then
  begin
    Chart.prtsc := Tskychart.Create(Chart);
    Chart.prtsc.Image := Chart.prtImage.Canvas;
    Chart.prtsc.catalog := Chart.sc.catalog;
    Chart.prtsc.Fits := Chart.sc.Fits;
    Chart.prtsc.planet := Chart.sc.planet;
    Chart.prtsc.cdb := Chart.sc.cdb;
    Chart.prtsc.plot.starshape := Chart.sc.plot.starshape;
    Chart.prtsc.plot.compassrose := Chart.sc.plot.compassrose;
    Chart.prtsc.plot.compassarrow := Chart.sc.plot.compassarrow;
  end;
  sc := Chart.prtsc;
  sc.plot.cfgplot.Assign(Chart.sc.plot.cfgplot);
  sc.cfgsc.Assign(Chart.sc.cfgsc);
  sc.ObjectListLabels := Chart.sc.ObjectListLabels;
  sc.cfgsc.UseSystemTime := False; // the chart's own time
  sc.cfgsc.Editlabels := False;    // labels as text
  HeaderHeight := 0;
  FooterHeight := 0;
  if Options.Header then
    HeaderHeight := HeaderMillimetres;
  if Options.Footer then
    FooterHeight := FooterMillimetres;
  UsePrintableColors(sc, Options.ColorMode);
  sc.cfgsc.PlotImageFirst := True;
  sc.plot.cfgchart.drawpen := Max(1, Resolution div 150);
  sc.plot.cfgchart.drawsize := Max(1, Resolution div 100);
  sc.cfgsc.LeftMargin := mm2pi(Options.LeftMargin, Resolution);
  sc.cfgsc.RightMargin := mm2pi(Options.RightMargin, Resolution);
  sc.cfgsc.TopMargin := mm2pi(Options.TopMargin + HeaderHeight, Resolution);
  sc.cfgsc.BottomMargin := mm2pi(Options.BottomMargin + FooterHeight, Resolution);
  sc.cfgsc.HeaderHeight := mm2pi(HeaderHeight, Resolution);
  sc.cfgsc.FooterHeight := mm2pi(FooterHeight, Resolution);
  sc.cfgsc.xshift := sc.cfgsc.LeftMargin;
  sc.cfgsc.yshift := sc.cfgsc.TopMargin;
  if Options.ColorMode = 2 then
  begin
    // As on screen: draw the picture, then put it on the page.
    sc.plot.cfgplot.UseBMP := True;
    sc.plot.cfgchart.onprinter := False;
    // A picture has no resolution of its own, so its text is scaled as
    // Celeste's bitmap printing scales it.
    sc.plot.cfgchart.fontscale := sc.plot.cfgchart.drawsize;
  end
  else
  begin
    sc.plot.destcnv := Canvas;
    sc.plot.cfgplot.UseBMP := False;
    sc.plot.cfgchart.onprinter := True;
    sc.plot.cfgplot.MinDsoSize := 5;
    sc.plot.cfgchart.fontscale := 1;
  end;
  sc.plot.init(Width, Height);
  sc.Refresh(False);
  if HeaderHeight > 0 then
    sc.plot.PlotText(Width div 2, sc.cfgsc.TopMargin - (sc.cfgsc.HeaderHeight div 2), 6,
      sc.plot.cfgplot.LabelColor[8], laCenter, laCenter, Options.HeaderText, sc.cfgsc.WhiteBg);
  if Options.ColorMode = 2 then
    sc.plot.cbmp.Draw(Canvas, 0, 0, True);
end;

end.
