// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
// Independent Euclidean definitions. One-based vectors; passive axis rotations.
procedure VectorCross(a, b: coordvector; var product: coordvector);
var axis, following, previous: integer;
begin
  for axis:=1 to 3 do begin
    following:=axis mod 3+1; previous:=following mod 3+1;
    product[axis]:=a[following]*b[previous]-a[previous]*b[following];
  end;
end;
procedure VectorLength(p: coordvector; var length: double);
begin length:=Hypot(Hypot(p[1],p[2]),p[3]); end;
procedure ZeroVector(var p: coordvector);
begin FillChar(p,SizeOf(p),0); end;
procedure ScaleVector(factor: double; p: coordvector; var scaled: coordvector);
var axis: integer;
begin for axis:=1 to 3 do scaled[axis]:=factor*p[axis]; end;
procedure SubtractVectors(a, b: coordvector; var difference: coordvector);
var axis: integer;
begin for axis:=1 to 3 do difference[axis]:=a[axis]-b[axis]; end;
procedure AddVectors(a, b: coordvector; var sum: coordvector);
var axis: integer;
begin for axis:=1 to 3 do sum[axis]:=a[axis]+b[axis]; end;
procedure UnitVector(p: coordvector; var length: double; var direction: coordvector);
var axis: integer;
begin
  VectorLength(p,length);
  if length=0 then ZeroVector(direction)
  else for axis:=1 to 3 do direction[axis]:=p[axis]/length;
end;
procedure SphericalToVector(longitude, latitude: double; var p: coordvector);
var radius: double;
begin
  radius:=Cos(latitude);
  p[1]:=radius*Cos(longitude); p[2]:=radius*Sin(longitude); p[3]:=Sin(latitude);
end;
procedure VectorToSpherical(p: coordvector; var longitude, latitude: double);
var equatorial: double;
begin
  equatorial:=Hypot(p[1],p[2]);
  if equatorial=0 then longitude:=0 else longitude:=ArcTan2(p[2],p[1]);
  if (equatorial=0) and (p[3]=0) then latitude:=0
  else latitude:=ArcTan2(p[3],equatorial);
end;
procedure CopyVector(p: coordvector; var destination: coordvector);
begin destination:=p; end;
function DotProduct(a, b: coordvector): double;
var axis: integer;
begin
  Result:=0;
  for axis:=1 to 3 do Result:=Result+a[axis]*b[axis];
end;
procedure CopyMatrix(matrix: rotmatrix; var destination: rotmatrix);
begin destination:=matrix; end;
procedure TransformVector(matrix: rotmatrix; p: coordvector; var transformed: coordvector);
var row, column: integer;
begin
  for row:=1 to 3 do begin
    transformed[row]:=0;
    for column:=1 to 3 do transformed[row]:=transformed[row]+matrix[row,column]*p[column];
  end;
end;
procedure TransposeMatrix(matrix: rotmatrix; var transposed: rotmatrix);
var row, column: integer;
begin
  for row:=1 to 3 do for column:=1 to 3 do transposed[row,column]:=matrix[column,row];
end;
procedure MultiplyMatrices(left, right: rotmatrix; var product: rotmatrix);
var row, column, inner: integer;
begin
  for row:=1 to 3 do for column:=1 to 3 do begin
    product[row,column]:=0;
    for inner:=1 to 3 do product[row,column]:=product[row,column]+left[row,inner]*right[inner,column];
  end;
end;
procedure ZeroMatrix(var matrix: rotmatrix);
begin FillChar(matrix,SizeOf(matrix),0); end;
procedure IdentityMatrix(var matrix: rotmatrix);
var axis: integer;
begin
  ZeroMatrix(matrix);
  for axis:=1 to 3 do matrix[axis,axis]:=1;
end;
procedure RotateAxesZ(angle: double; var matrix: rotmatrix);
var turn: rotmatrix; sine, cosine: double;
begin
  sine:=Sin(angle); cosine:=Cos(angle); IdentityMatrix(turn);
  turn[1,1]:=cosine; turn[1,2]:=sine; turn[2,1]:=-sine; turn[2,2]:=cosine;
  MultiplyMatrices(turn,matrix,matrix);
end;
procedure RotateAxesY(angle: double; var matrix: rotmatrix);
var turn: rotmatrix; sine, cosine: double;
begin
  sine:=Sin(angle); cosine:=Cos(angle); IdentityMatrix(turn);
  turn[1,1]:=cosine; turn[1,3]:=-sine; turn[3,1]:=sine; turn[3,3]:=cosine;
  MultiplyMatrices(turn,matrix,matrix);
end;
procedure RotateAxesX(angle: double; var matrix: rotmatrix);
var turn: rotmatrix; sine, cosine: double;
begin
  sine:=Sin(angle); cosine:=Cos(angle); IdentityMatrix(turn);
  turn[2,2]:=cosine; turn[2,3]:=sine; turn[3,2]:=-sine; turn[3,3]:=cosine;
  MultiplyMatrices(turn,matrix,matrix);
end;
procedure FrameBias2000(var longitude, obliquity, rightAscension: double);
const Milliarcsecond = Pi/(180*3600*1000);
begin
  // Published IAU 2000 parameters; Hilton & Hohenkerk (2004), Table 1.
  longitude:=-41.775*Milliarcsecond;
  obliquity:=-6.8192*Milliarcsecond;
  rightAscension:=-14.6*Milliarcsecond;
end;
