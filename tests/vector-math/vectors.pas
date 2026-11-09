// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program vector_math_tests;
{$mode objfpc}{$H+}
uses Math, SysUtils;
type coordvector=array[1..3] of double;
     rotmatrix=array[1..3,1..3] of double;
{$I ../../skychart/library/catalog/cdc_vector_math.inc}
const A0: rotmatrix=((1,2,3),(4,5,6),(7,8,10));
      B0: rotmatrix=((-1,0,2),(3,1,0),(4,-2,1));
      AB: rotmatrix=((17,-4,5),(35,-7,14),(57,-12,24));
var Checks: integer=0;
procedure Near(actual, expected: double; const context: string);
begin
 Inc(Checks);
 if IsNan(actual) or IsInfinite(actual) or (Abs(actual-expected)>2e-14) then
   raise Exception.CreateFmt('%s: %.17g <> %.17g',[context,actual,expected]);
end;
procedure Vec(actual: coordvector; x,y,z: double; const context: string);
begin Near(actual[1],x,context); Near(actual[2],y,context); Near(actual[3],z,context); end;
procedure Mat(actual, expected: rotmatrix; const context: string);
var i,j: integer;
begin for i:=1 to 3 do for j:=1 to 3 do Near(actual[i,j],expected[i,j],context); end;
var a,b,c: coordvector; m,n,o,identity: rotmatrix;
    length,longitude,latitude,x,y,z: double; axis: integer;
begin
 try
  a[1]:=2; a[2]:=-3; a[3]:=4; b[1]:=-5; b[2]:=6; b[3]:=7;
  Near(DotProduct(a,b),0,'non-basis dot');
  VectorCross(a,b,c); Vec(c,-45,-34,-3,'cross');
  VectorCross(a,b,a); Vec(a,-45,-34,-3,'cross aliases input');
  a[1]:=3; a[2]:=4; a[3]:=12;
  UnitVector(a,length,a); Near(length,13,'3-4-12 length');
  Vec(a,3/13,4/13,12/13,'unit aliases input');
  VectorLength(a,length); Near(length,1,'unit length');
  ZeroVector(a); UnitVector(a,length,c); Near(length,0,'zero norm');
  Vec(c,0,0,0,'zero unit'); VectorToSpherical(a,longitude,latitude);
  Near(longitude,0,'zero longitude'); Near(latitude,0,'zero latitude');
  a[1]:=1e300; a[2]:=1e300; a[3]:=0; UnitVector(a,length,b);
  Near(length/1e300,Sqrt(2),'overflow-safe norm');
  Vec(b,1/Sqrt(2),1/Sqrt(2),0,'overflow-safe direction');
  a[1]:=1e-300; a[2]:=0; a[3]:=0; UnitVector(a,length,b);
  Vec(b,1,0,0,'underflow-safe direction');
  SphericalToVector(Pi/2,0,a); Vec(a,0,1,0,'equatorial y');
  VectorToSpherical(a,longitude,latitude); Near(longitude,Pi/2,'longitude'); Near(latitude,0,'latitude');
  a[1]:=0; a[2]:=0; a[3]:=-2; VectorToSpherical(a,longitude,latitude);
  Near(longitude,0,'pole longitude'); Near(latitude,-Pi/2,'south pole');
  for axis:=1 to 3 do begin
   ZeroVector(a); a[axis]:=1; CopyVector(a,b); Vec(b,a[1],a[2],a[3],'copy');
   ScaleVector(3,b,b); SubtractVectors(b,a,c); AddVectors(c,a,c);
   Vec(c,b[1],b[2],b[3],'sum-difference aliases');
  end;
  m:=A0; n:=B0; MultiplyMatrices(m,n,m); Mat(m,AB,'product aliases left');
  m:=A0; n:=B0; MultiplyMatrices(m,n,n); Mat(n,AB,'product aliases right');
  CopyMatrix(A0,m); TransposeMatrix(m,m); TransposeMatrix(m,m); Mat(m,A0,'double transpose');
  a[1]:=2; a[2]:=-1; a[3]:=3; TransformVector(A0,a,a); Vec(a,9,21,36,'matrix-vector aliases');
  IdentityMatrix(identity); ZeroMatrix(m); MultiplyMatrices(m,A0,n); Mat(n,m,'zero product');
  IdentityMatrix(m); RotateAxesX(Pi/2,m); a[1]:=0; a[2]:=1; a[3]:=0;
  TransformVector(m,a,a); Vec(a,0,0,-1,'passive X');
  IdentityMatrix(m); RotateAxesY(Pi/2,m); a[1]:=0; a[2]:=0; a[3]:=1;
  TransformVector(m,a,a); Vec(a,-1,0,0,'passive Y');
  IdentityMatrix(m); RotateAxesZ(Pi/2,m); a[1]:=1; a[2]:=0; a[3]:=0;
  TransformVector(m,a,a); Vec(a,0,-1,0,'passive Z');
  IdentityMatrix(m); RotateAxesX(0.31,m); RotateAxesY(-0.47,m); RotateAxesZ(1.23,m);
  TransposeMatrix(m,n); MultiplyMatrices(m,n,o); Mat(o,identity,'composite orthogonal');
  FrameBias2000(x,y,z); Near(x*180/Pi*3600000,-41.775,'longitude bias');
  Near(y*180/Pi*3600000,-6.8192,'obliquity bias');
  Near(z*180/Pi*3600000,-14.6,'right-ascension bias');
  WriteLn('CATOASTRO_VECTOR_MATH result=pass checks=',Checks,' failures=0');
 except on E:Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
