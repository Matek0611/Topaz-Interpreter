{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$define D3D12_HEADER_ONLY}
{$i topaz.gpu.d3d12.inc}
{$packenum 4}

const
  D2D1_DLL = 'd2d1.dll';
  DComp_DLL = 'dcomp.dll';

  UINT_MAX = UINT($ffffffff);
  ULONGLONG_MAX = UINT64($ffffffffffffffff);

  D2D1_INVALID_PROPERTY_INDEX = UINT_MAX;
  FACILITY_D2D = $899;

  MAKE_D2DHR_ERR = longword(1 shl 31) or longword(FACILITY_D2D shl 16);

  D2D1_INVALID_TAG = ULONGLONG_MAX;
  D2D1_DEFAULT_FLATTENING_TOLERANCE = 0.25;

  D2D1_INTERPOLATION_MODE_DEFINITION_NEAREST_NEIGHBOR = 0;
  D2D1_INTERPOLATION_MODE_DEFINITION_LINEAR = 1;
  D2D1_INTERPOLATION_MODE_DEFINITION_CUBIC = 2;
  D2D1_INTERPOLATION_MODE_DEFINITION_MULTI_SAMPLE_LINEAR = 3;
  D2D1_INTERPOLATION_MODE_DEFINITION_ANISOTROPIC = 4;
  D2D1_INTERPOLATION_MODE_DEFINITION_HIGH_QUALITY_CUBIC = 5;
  D2D1_INTERPOLATION_MODE_DEFINITION_FANT = 6;
  D2D1_INTERPOLATION_MODE_DEFINITION_MIPMAP_LINEAR = 7;

  DXGI_USAGE_RENDER_TARGET_OUTPUT = $00000020;

type

  PIUnknown = ^IUnknown;

  TtagPROPBAG2_TYPE = (
    PROPBAG2_TYPE_UNDEFINED = 0,
    PROPBAG2_TYPE_DATA = 1,
    PROPBAG2_TYPE_URL = 2,
    PROPBAG2_TYPE_OBJECT = 3,
    PROPBAG2_TYPE_STREAM = 4,
    PROPBAG2_TYPE_STORAGE = 5,
    PROPBAG2_TYPE_MONIKER = 6
  );

  { TtagPROPBAG2 }

  TtagPROPBAG2 = record
    dwType: DWORD;
    vt: TVARTYPE;
    cfType: TClipFormat;
    dwHint: DWORD;
    pstrName: POLESTR;
    clsid: TGUID;
  end;

  PtagPROPBAG2 = ^TtagPROPBAG2;

  TPROPBAG2 = TtagPROPBAG2;
  PPROPBAG2 = ^TPROPBAG2;

  { IPropertyBag2 }

  IPropertyBag2 = interface(IUnknown)
    ['{22f55882-280b-11d0-a8a9-00a0c90c2004}']
    function Read(cProperties: ULONG; pPropBag: PPROPBAG2; pErrLog: IErrorLog; pvarValue: PVARIANT;
        var phrError: HRESULT): HResult; stdcall;
    function Write(cProperties: ULONG; pPropBag: PPROPBAG2; pvarValue: PVARIANT): HResult; stdcall;
    function CountProperties(out pcProperties: ULONG): HResult; stdcall;
    function GetPropertyInfo(iProperty: ULONG; cProperties: ULONG; out pPropBag: PPROPBAG2;
      out pcProperties: ULONG): HResult; stdcall;
    function LoadObject(pstrName: POleStr; dwHint: DWORD; pUnkObject: IUnknown; pErrLog: IErrorLog):
      HResult; stdcall;
  end;

  PIPropertyBag2 = ^IPropertyBag2;

  TDWRITE_MEASURING_MODE = (
    DWRITE_MEASURING_MODE_NATURAL,
    DWRITE_MEASURING_MODE_GDI_CLASSIC,
    DWRITE_MEASURING_MODE_GDI_NATURAL
  );

  TDWRITE_GLYPH_IMAGE_FORMATS = (
    DWRITE_GLYPH_IMAGE_FORMATS_NONE = $00000000,
    DWRITE_GLYPH_IMAGE_FORMATS_TRUETYPE = $00000001,
    DWRITE_GLYPH_IMAGE_FORMATS_CFF = $00000002,
    DWRITE_GLYPH_IMAGE_FORMATS_COLR = $00000004,

    DWRITE_GLYPH_IMAGE_FORMATS_SVG = $00000008,
    DWRITE_GLYPH_IMAGE_FORMATS_PNG = $00000010,
    DWRITE_GLYPH_IMAGE_FORMATS_JPEG = $00000020,
    DWRITE_GLYPH_IMAGE_FORMATS_TIFF = $00000040,
    DWRITE_GLYPH_IMAGE_FORMATS_PREMULTIPLIED_B8G8R8A8 = $00000080
  );

  TD2D1_ALPHA_MODE = (
    D2D1_ALPHA_MODE_UNKNOWN = 0,
    D2D1_ALPHA_MODE_PREMULTIPLIED = 1,
    D2D1_ALPHA_MODE_STRAIGHT = 2,
    D2D1_ALPHA_MODE_IGNORE = 3,
    D2D1_ALPHA_MODE_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_PIXEL_FORMAT }

  TD2D1_PIXEL_FORMAT = record
    format: TDXGI_FORMAT;
    alphaMode: TD2D1_ALPHA_MODE;
  end;

  PD2D1_PIXEL_FORMAT = ^TD2D1_PIXEL_FORMAT;

  TDWRITE_COLOR_F = TD3DCOLORVALUE;
  PDWRITE_COLOR_F = ^TDWRITE_COLOR_F;

  { TD2D_POINT_2U }

  TD2D_POINT_2U = record
    x: UINT32;
    y: UINT32;
  end;

  { TD2D_POINT_2F }

  TD2D_POINT_2F = record
    x: single;
    y: single;
  end;

  TD2D_POINT_2L = TPOINT;

  { TD2D_VECTOR_2F }

  TD2D_VECTOR_2F = record
    x: single;
    y: single;
  end;

  { TD2D_VECTOR_3F }

  TD2D_VECTOR_3F = record
    x: single;
    y: single;
    z: single;
  end;

  { TD2D_VECTOR_4F }

  TD2D_VECTOR_4F = record
    x: single;
    y: single;
    z: single;
    w: single;
  end;

  { TD2D_RECT_F }

  TD2D_RECT_F = record
  public
    left: single;
    top: single;
    right: single;
    bottom: single;
  public
    constructor Create(ALeft, ATop, ARight, ABottom: single);
    procedure Init(ALeft: single = 0; ATop: single = 0; ARight: single = 0; ABottom: single = 0);
  end;

  { TD2D_RECT_U }

  TD2D_RECT_U = record
  public
    left: UINT32;
    top: UINT32;
    right: UINT32;
    bottom: UINT32;
  public
    class operator =(a, b: TD2D_RECT_U): longbool;
  end;

  TD2D_RECT_L = TRECT;

  { TD2D_SIZE_F }

  TD2D_SIZE_F = record
  public
    Width: single;
    Height: single;
  end;

  { TD2D_SIZE_U }

  TD2D_SIZE_U = record
  public
    Width: UINT32;
    Height: UINT32;
  public
    class operator =(a, b: TD2D_SIZE_U): longbool;
  end;

  TD2D_COLOR_F = TD3DCOLORVALUE;

  TD2D1_POINT_2U = TD2D_POINT_2U;
  PD2D1_POINT_2U = ^TD2D1_POINT_2U;

  TD2D1_POINT_2F = TD2D_POINT_2F;
  PD2D1_POINT_2F = ^TD2D1_POINT_2F;

  TD2D1_RECT_F = TD2D_RECT_F;
  PD2D1_RECT_F = ^TD2D1_RECT_F;

  TD2D1_RECT_U = TD2D_RECT_U;
  PD2D1_RECT_U = ^TD2D1_RECT_U;

  TD2D1_SIZE_F = TD2D_SIZE_F;
  PD2D1_SIZE_F = ^TD2D1_SIZE_F;

  TD2D1_SIZE_U = TD2D_SIZE_U;
  PD2D1_SIZE_U = ^TD2D1_SIZE_U;

  TD2D1_COLOR_F = TD2D_COLOR_F;
  PD2D1_COLOR_F = ^TD2D1_COLOR_F;

  TD2D1_VECTOR_2F = TD2D_VECTOR_2F;
  TD2D1_VECTOR_3F = TD2D_VECTOR_3F;
  TD2D1_VECTOR_4F = TD2D_VECTOR_4F;

  { TD2D_MATRIX_3X2_F }

  TD2D_MATRIX_3X2_F = record
  public
    _11: single;
    _12: single;
    _21: single;
    _22: single;
    _31: single;
    _32: single;
  public
    class operator *(a: TD2D_MATRIX_3X2_F; b: TD2D_MATRIX_3X2_F): TD2D_MATRIX_3X2_F; overload;
    class operator *(a: TD2D_POINT_2F; b: TD2D_MATRIX_3X2_F): TD2D_POINT_2F; overload;

    procedure Identity;
    procedure Translation(size: TD2D_SIZE_F); overload;
    procedure Translation(x, y: single); overload;
    procedure Rotation(angle: single; center: TD2D_POINT_2F); overload;
    procedure Rotation(angle: single; x, y: single); overload;
    procedure Rotation(angle: single); overload;
    procedure Skew(angleX, angleY: single; center: TD2D_POINT_2F); overload;
    procedure Skew(angleX, angleY: single); overload;
    procedure Scale(size: TD2D_SIZE_F; center: TD2D_POINT_2F); overload;
    procedure Scale(x, y: single; center: TD2D_POINT_2F); overload;
    procedure Scale(size: TD2D_SIZE_F); overload;
    procedure Scale(x, y: single); overload;
    function Determinant: single;
    function IsInvertible: longbool;
    function Invert: longbool;
    function IsIdentity: longbool;
    procedure SetProduct(a, b: TD2D_MATRIX_3X2_F);
    function TransformPoint(point: TD2D_POINT_2F): TD2D_POINT_2F;
  end;

  TD2D1_MATRIX_3X2_F = TD2D_MATRIX_3X2_F;
  PD2D1_MATRIX_3X2_F = ^TD2D1_MATRIX_3X2_F;

  { TD2D_MATRIX_4X3_F }

  TD2D_MATRIX_4X3_F = record
  public
    procedure Init; overload;
    procedure Init(m11, m12, m13, m21, m22, m23, m31, m32, m33, m41, m42, m43: single); overload;
  public
    case integer of
      0: (_11, _12, _13: single;
          _21, _22, _23: single;
          _31, _32, _33: single;
          _41, _42, _43: single);
      1: (m: array [0 .. 3, 0 .. 2] of single);
  end;

  { TD2D_MATRIX_4X4_F }

  TD2D_MATRIX_4X4_F = record
  public
    procedure Translation(x, y, z: single);
    procedure Scale(x, y, z: single);
    procedure RotationX(degreeX: single);
    procedure RotationY(degreeY: single);
    procedure RotationZ(degreeZ: single);
    procedure RotationArbitraryAxis(x, y, z, degree: single);
    procedure SkewX(degreeX: single);
    procedure SkewY(degreeY: single);
    procedure PerspectiveProjection(depth: single);
    procedure Init; overload;
    procedure Init(m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43,
      m44: single); overload;
    function Determinant: single;
    function IsIdentity: longbool;
    procedure SetProduct(a, b: TD2D_MATRIX_4X4_F);

    class operator *(a: TD2D_MATRIX_4X4_F; b: TD2D_MATRIX_4X4_F): TD2D_MATRIX_4X4_F;
    class operator =(a, b: TD2D_MATRIX_4X4_F): longbool;
    class operator <>(a, b: TD2D_MATRIX_4X4_F): longbool;
  public
    case integer of
      0: (_11, _12, _13, _14: single;
          _21, _22, _23, _24: single;
          _31, _32, _33, _34: single;
          _41, _42, _43, _44: single);
      1: (m: array [0 .. 3, 0 .. 3] of single);
  end;

  { TD2D_MATRIX_5X4_F }

  TD2D_MATRIX_5X4_F = record
  public
    procedure Init; overload;
    procedure Init(m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34,
      m41, m42, m43, m44, m51, m52, m53, m54: single); overload;
  public
    case integer of
      0: (_11, _12, _13, _14: single;
          _21, _22, _23, _24: single;
          _31, _32, _33, _34: single;
          _41, _42, _43, _44: single;
          _51, _52, _53, _54: single);
      1: (m: array [0..4, 0..3] of single);
  end;

  TD2D1_MATRIX_4X3_F = TD2D_MATRIX_4X3_F;
  PD2D1_MATRIX_4X3_F = ^TD2D1_MATRIX_4X3_F;

  TD2D1_MATRIX_4X4_F = TD2D_MATRIX_4X4_F;
  PD2D1_MATRIX_4X4_F = ^TD2D1_MATRIX_4X4_F;

  TD2D1_MATRIX_5X4_F = TD2D_MATRIX_5X4_F;
  PD2D1_MATRIX_5X4_F = ^TD2D1_MATRIX_5X4_F;

  { TD3DMATRIX }

  TD3DMATRIX = record
    case integer of
      0: (
          _11, _12, _13, _14: single;
          _21, _22, _23, _24: single;
          _31, _32, _33, _34: single;
          _41, _42, _43, _44: single
      );
      1: (m: array[0..3, 0..3] of single);
  end;

procedure D2D1SinCos(angle: single; out s: single; out c: single); stdcall; external D2D1_DLL;
function D2D1Tan(angle: single): single; stdcall; external D2D1_DLL;
function D2D1Vec3Length(x: single; y: single; z: single): single; stdcall; external D2D1_DLL;

procedure D2D1MakeRotateMatrix(angle: single; center: TD2D1_POINT_2F;
  out matrix: TD2D1_MATRIX_3X2_F); stdcall; external D2D1_DLL;
procedure D2D1MakeSkewMatrix(angleX: single; angleY: single; center: TD2D1_POINT_2F;
  out matrix: TD2D1_MATRIX_3X2_F); stdcall; external D2D1_DLL;
function D2D1IsMatrixInvertible(matrix: PD2D1_MATRIX_3X2_F): longbool; stdcall; external D2D1_DLL;
function D2D1InvertMatrix(var matrix: TD2D1_MATRIX_3X2_F): longbool; stdcall; external D2D1_DLL;

function ColorF(rgb: UINT32; a: single): TD2D1_COLOR_F;
begin
  Result.Init(rgb, a);
end;

function ColorF(r, g, b: single; a: single = 1): TD2D1_COLOR_F;
begin
  Result.r := r;
  Result.g := g;
  Result.b := b;
  Result.a := a;
end;

function SizeF(Width: single = 0; Height: single = 0): TD2D1_SIZE_F;
begin
  Result.Width := Width;
  Result.Height := Height;
end;

function Point2F(x: single = 0; y: single = 0): TD2D1_POINT_2F;
begin
  Result.x := x;
  Result.y := y;
end;

function Point2U(x: UINT32 = 0; y: UINT32 = 0): TD2D1_POINT_2U;
begin
  Result.x := x;
  Result.y := y;
end;

{ TD2D_RECT_F }

constructor TD2D_RECT_F.Create(ALeft, ATop, ARight, ABottom: single);
begin
  Init(ALeft, ATop, ARight, ABottom);
end;

procedure TD2D_RECT_F.Init(ALeft: single; ATop: single; ARight: single; ABottom: single);
begin
  Left := ALeft;
  Top := ATop;
  Right := ARight;
  Bottom := ABottom;
end;

{ TD2D_RECT_U }

class operator TD2D_RECT_U.=(a, b: TD2D_RECT_U): longbool;
begin
  Result := (a.left = b.left) and (a.top = b.top) and (a.right = b.right) and (a.bottom = b.bottom);
end;

{ TD2D_SIZE_U }

class operator TD2D_SIZE_U.=(a, b: TD2D_SIZE_U): longbool;
begin
  Result := (a.Width = b.Width) and (a.Height = b.Height);
end;

{ TD2D_MATRIX_3X2_F }

class operator TD2D_MATRIX_3X2_F.*(a: TD2D_MATRIX_3X2_F; b: TD2D_MATRIX_3X2_F): TD2D_MATRIX_3X2_F;
var
  c: TD2D_MATRIX_3X2_F;
begin
  c.SetProduct(a, b);
  Result := c;
end;

class operator TD2D_MATRIX_3X2_F.*(a: TD2D_POINT_2F; b: TD2D_MATRIX_3X2_F): TD2D_POINT_2F;
begin
  Result := b.TransformPoint(a);
end;

procedure TD2D_MATRIX_3X2_F.Identity;
begin
  _11 := 1.0;
  _12 := 0.0;
  _21 := 0.0;
  _22 := 1.0;
  _31 := 0.0;
  _32 := 0.0;
end;

procedure TD2D_MATRIX_3X2_F.Translation(size: TD2D_SIZE_F);
begin
  _11 := 1.0;
  _12 := 0.0;
  _21 := 0.0;
  _22 := 1.0;
  _31 := size.Width;
  _32 := size.Height;
end;

procedure TD2D_MATRIX_3X2_F.Translation(x, y: single);
begin
  _11 := 1.0;
  _12 := 0.0;
  _21 := 0.0;
  _22 := 1.0;
  _31 := x;
  _32 := y;
end;

procedure TD2D_MATRIX_3X2_F.Rotation(angle: single; center: TD2D_POINT_2F);
var
  xrotation: TD2D_MATRIX_3X2_F;
begin
  D2D1MakeRotateMatrix(angle, center, xrotation);
  _11 := xrotation._11;
  _12 := xrotation._12;
  _21 := xrotation._21;
  _22 := xrotation._22;
  _31 := xrotation._31;
  _32 := xrotation._32;
end;

procedure TD2D_MATRIX_3X2_F.Rotation(angle: single; x, y: single);
var
  center: TD2D_POINT_2F;
  xrotation: TD2D_MATRIX_3X2_F;
begin
  center := Point2F(x, y);
  D2D1MakeRotateMatrix(angle, center, xrotation);

  _11 := xrotation._11;
  _12 := xrotation._12;
  _21 := xrotation._21;
  _22 := xrotation._22;
  _31 := xrotation._31;
  _32 := xrotation._32;
end;

procedure TD2D_MATRIX_3X2_F.Rotation(angle: single);
var
  center: TD2D_POINT_2F;
begin
  center := Point2F();
  Rotation(angle, center);
end;

procedure TD2D_MATRIX_3X2_F.Skew(angleX, angleY: single; center: TD2D_POINT_2F);
var
  xskew: TD2D_MATRIX_3X2_F;
begin
  D2D1MakeSkewMatrix(angleX, angleY, center, xskew);
  _11 := xskew._11;
  _12 := xskew._12;
  _21 := xskew._21;
  _22 := xskew._22;
  _31 := xskew._31;
  _32 := xskew._32;
end;

procedure TD2D_MATRIX_3X2_F.Skew(angleX, angleY: single);
var
  center: TD2D_POINT_2F;
begin
  center := Point2F();
  Skew(angleX, angleY, center);
end;

procedure TD2D_MATRIX_3X2_F.Scale(size: TD2D_SIZE_F; center: TD2D_POINT_2F);
begin
  _11 := size.Width;
  _12 := 0.0;
  _21 := 0.0;
  _22 := size.Height;
  _31 := center.x - size.Width * center.x;
  _32 := center.y - size.Height * center.y;
end;

procedure TD2D_MATRIX_3X2_F.Scale(x, y: single; center: TD2D_POINT_2F);
begin
  _11 := x;
  _12 := 0.0;
  _21 := 0.0;
  _22 := y;
  _31 := center.x - x * center.x;
  _32 := center.y - y * center.y;
end;

procedure TD2D_MATRIX_3X2_F.Scale(size: TD2D_SIZE_F);
begin
  _11 := size.Width;
  _12 := 0.0;
  _21 := 0.0;
  _22 := size.Height;
  _31 := 0;
  _32 := 0;
end;

procedure TD2D_MATRIX_3X2_F.Scale(x, y: single);
begin
  _11 := x;
  _12 := 0.0;
  _21 := 0.0;
  _22 := y;
  _31 := 0;
  _32 := 0;
end;

function TD2D_MATRIX_3X2_F.Determinant: single;
begin
  Result := (_11 * _22) - (_12 * _21);
end;

function TD2D_MATRIX_3X2_F.IsInvertible: longbool;
begin
  Result := D2D1IsMatrixInvertible(@self);
end;

function TD2D_MATRIX_3X2_F.Invert: longbool;
begin
  Result := D2D1InvertMatrix(self);
end;

function TD2D_MATRIX_3X2_F.IsIdentity: longbool;
begin
  Result := (_11 = 1.0) and (_12 = 0.0) and (_21 = 0.0) and (_22 = 1.0) and (_31 = 0.0) and (_32 = 0.0);
end;

procedure TD2D_MATRIX_3X2_F.SetProduct(a, b: TD2D_MATRIX_3X2_F);
begin
  _11 := a._11 * b._11 + a._12 * b._21;
  _12 := a._11 * b._12 + a._12 * b._22;
  _21 := a._21 * b._11 + a._22 * b._21;
  _22 := a._21 * b._12 + a._22 * b._22;
  _31 := a._31 * b._11 + a._32 * b._21 + b._31;
  _32 := a._31 * b._12 + a._32 * b._22 + b._32;
end;

function TD2D_MATRIX_3X2_F.TransformPoint(point: TD2D_POINT_2F): TD2D_POINT_2F;
begin
  Result.x := point.x * _11 + point.y * _21 + _31;
  Result.y := point.x * _12 + point.y * _22 + _32;
end;

{ TD2D_MATRIX_4X3_F }

procedure TD2D_MATRIX_4X3_F.Init;
begin
  _11 := 1;
  _12 := 0;
  _13 := 0;

  _21 := 0;
  _22 := 1;
  _23 := 0;

  _31 := 0;
  _32 := 0;
  _33 := 1;

  _41 := 0;
  _42 := 0;
  _43 := 0;
end;

procedure TD2D_MATRIX_4X3_F.Init(m11, m12, m13, m21, m22, m23, m31, m32, m33, m41, m42, m43: single);
begin
  _11 := m11;
  _12 := m12;
  _13 := m13;

  _21 := m21;
  _22 := m22;
  _23 := m23;

  _31 := m31;
  _32 := m32;
  _33 := m33;

  _41 := m41;
  _42 := m42;
  _43 := m43;
end;

{ TD2D_MATRIX_4X4_F }

procedure TD2D_MATRIX_4X4_F.Translation(x, y, z: single);
begin
  _11 := 1.0;
  _12 := 0.0;
  _13 := 0.0;
  _14 := 0.0;
  _21 := 0.0;
  _22 := 1.0;
  _23 := 0.0;
  _24 := 0.0;
  _31 := 0.0;
  _32 := 0.0;
  _33 := 1.0;
  _34 := 0.0;
  _41 := x;
  _42 := y;
  _43 := z;
  _44 := 1.0;
end;

procedure TD2D_MATRIX_4X4_F.Scale(x, y, z: single);
begin
  _11 := x;
  _12 := 0.0;
  _13 := 0.0;
  _14 := 0.0;
  _21 := 0.0;
  _22 := y;
  _23 := 0.0;
  _24 := 0.0;
  _31 := 0.0;
  _32 := 0.0;
  _33 := z;
  _34 := 0.0;
  _41 := 0.0;
  _42 := 0.0;
  _43 := 0.0;
  _44 := 1.0;
end;

procedure TD2D_MATRIX_4X4_F.RotationX(degreeX: single);
var
  angleInRadian: single;
  sinAngle: single;
  cosAngle: single;
begin
  angleInRadian := degreeX * (Pi / 180.0);

  sinAngle := 0.0;
  cosAngle := 0.0;
  D2D1SinCos(angleInRadian, sinAngle, cosAngle);

  Init(
    1, 0, 0, 0,
    0, cosAngle, sinAngle, 0,
    0, -sinAngle, cosAngle, 0,
    0, 0, 0, 1
  );
end;

procedure TD2D_MATRIX_4X4_F.RotationY(degreeY: single);
var
  angleInRadian: single;
  sinAngle: single;
  cosAngle: single;
begin
  angleInRadian := degreeY * (Pi / 180.0);

  sinAngle := 0.0;
  cosAngle := 0.0;
  D2D1SinCos(angleInRadian, sinAngle, cosAngle);

  Init(
      cosAngle, 0, -sinAngle, 0,
      0, 1, 0, 0,
      sinAngle, 0, cosAngle, 0,
      0, 0, 0, 1
      );
end;

procedure TD2D_MATRIX_4X4_F.RotationZ(degreeZ: single);
var
  angleInRadian: single;
  sinAngle: single;
  cosAngle: single;
begin
  angleInRadian := degreeZ * (Pi / 180.0);

  sinAngle := 0.0;
  cosAngle := 0.0;
  D2D1SinCos(angleInRadian, sinAngle, cosAngle);

  Init(
      cosAngle, sinAngle, 0, 0, -sinAngle, cosAngle, 0, 0,
      0, 0, 1, 0,
      0, 0, 0, 1
      );
end;

procedure TD2D_MATRIX_4X4_F.RotationArbitraryAxis(x, y, z, degree: single);
var
  magnitude: single;
  angleInRadian: single;
  sinAngle: single;
  cosAngle: single;
  oneMinusCosAngle: single;
begin
  magnitude := D2D1Vec3Length(x, y, z);
  x := x / magnitude;
  y := y / magnitude;
  z := z / magnitude;

  angleInRadian := degree * (Pi / 180.0);

  sinAngle := 0.0;
  cosAngle := 0.0;
  D2D1SinCos(angleInRadian, sinAngle, cosAngle);

  oneMinusCosAngle := 1 - cosAngle;

  Init(
    1 + oneMinusCosAngle * (x * x - 1),
    z * sinAngle + oneMinusCosAngle * x * y, -y * sinAngle + oneMinusCosAngle * x * z,
    0, -z * sinAngle + oneMinusCosAngle * y * x,
    1 + oneMinusCosAngle * (y * y - 1),
    x * sinAngle + oneMinusCosAngle * y * z,
    0,
    y * sinAngle + oneMinusCosAngle * z * x, -x * sinAngle + oneMinusCosAngle * z * y,
    1 + oneMinusCosAngle * (z * z - 1),
    0,
    0, 0, 0, 1
  );
end;

procedure TD2D_MATRIX_4X4_F.SkewX(degreeX: single);
var
  angleInRadian: single;
  tanAngle: single;
begin
  angleInRadian := degreeX * (Pi / 180.0);

  tanAngle := D2D1Tan(angleInRadian);

  Init(
    1, 0, 0, 0,
    tanAngle, 1, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1
  );
end;

procedure TD2D_MATRIX_4X4_F.SkewY(degreeY: single);
var
  angleInRadian: single;
  tanAngle: single;
begin
  angleInRadian := degreeY * (Pi / 180.0);

  tanAngle := D2D1Tan(angleInRadian);

  Init(
    1, tanAngle, 0, 0,
    0, 1, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1
  );
end;

procedure TD2D_MATRIX_4X4_F.PerspectiveProjection(depth: single);
var
  proj: single = 0;
begin
  if (depth > 0) then
    proj := -1 / depth;

  Init(
    1, 0, 0, 0,
    0, 1, 0, 0,
    0, 0, 1, proj,
    0, 0, 0, 1
  );
end;

procedure TD2D_MATRIX_4X4_F.Init;
begin
  _11 := 1;
  _12 := 0;
  _13 := 0;
  _14 := 0;

  _21 := 0;
  _22 := 1;
  _23 := 0;
  _24 := 0;

  _31 := 0;
  _32 := 0;
  _33 := 1;
  _34 := 0;

  _41 := 0;
  _42 := 0;
  _43 := 0;
  _44 := 1;
end;

procedure TD2D_MATRIX_4X4_F.Init(m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43,
  m44: single);
begin
  _11 := m11;
  _12 := m12;
  _13 := m13;
  _14 := m14;

  _21 := m21;
  _22 := m22;
  _23 := m23;
  _24 := m24;

  _31 := m31;
  _32 := m32;
  _33 := m33;
  _34 := m34;

  _41 := m41;
  _42 := m42;
  _43 := m43;
  _44 := m44;
end;

function TD2D_MATRIX_4X4_F.Determinant: single;
var
  minor1: single;
  minor2: single;
  minor3: single;
  minor4: single;
begin
  minor1 := _41 * (_12 * (_23 * _34 - _33 * _24) - _13 * (_22 * _34 - _24 * _32) +
    _14 * (_22 * _33 - _23 * _32));
  minor2 := _42 * (_11 * (_21 * _34 - _31 * _24) - _13 * (_21 * _34 - _24 * _31) +
    _14 * (_21 * _33 - _23 * _31));
  minor3 := _43 * (_11 * (_22 * _34 - _32 * _24) - _12 * (_21 * _34 - _24 * _31) +
    _14 * (_21 * _32 - _22 * _31));
  minor4 := _44 * (_11 * (_22 * _33 - _32 * _23) - _12 * (_21 * _33 - _23 * _31) +
    _13 * (_21 * _32 - _22 * _31));

  Result := minor1 - minor2 + minor3 - minor4;
end;

function TD2D_MATRIX_4X4_F.IsIdentity: longbool;
begin
  Result := (_11 = 1.0) and (_12 = 0.0) and (_13 = 0.0) and (_14 = 0.0) and (_21 = 0.0) and (_22 = 1.0) and
    (_23 = 0.0) and (_24 = 0.0) and (_31 = 0.0) and (_32 = 0.0) and (_33 = 1.0) and (_34 = 0.0) and
    (_41 = 0.0) and (_42 = 0.0) and (_43 = 0.0) and (_44 = 1.0);
end;

procedure TD2D_MATRIX_4X4_F.SetProduct(a, b: TD2D_MATRIX_4X4_F);
begin
  _11 := a._11 * b._11 + a._12 * b._21 + a._13 * b._31 + a._14 * b._41;
  _12 := a._11 * b._12 + a._12 * b._22 + a._13 * b._32 + a._14 * b._42;
  _13 := a._11 * b._13 + a._12 * b._23 + a._13 * b._33 + a._14 * b._43;
  _14 := a._11 * b._14 + a._12 * b._24 + a._13 * b._34 + a._14 * b._44;

  _21 := a._21 * b._11 + a._22 * b._21 + a._23 * b._31 + a._24 * b._41;
  _22 := a._21 * b._12 + a._22 * b._22 + a._23 * b._32 + a._24 * b._42;
  _23 := a._21 * b._13 + a._22 * b._23 + a._23 * b._33 + a._24 * b._43;
  _24 := a._21 * b._14 + a._22 * b._24 + a._23 * b._34 + a._24 * b._44;

  _31 := a._31 * b._11 + a._32 * b._21 + a._33 * b._31 + a._34 * b._41;
  _32 := a._31 * b._12 + a._32 * b._22 + a._33 * b._32 + a._34 * b._42;
  _33 := a._31 * b._13 + a._32 * b._23 + a._33 * b._33 + a._34 * b._43;
  _34 := a._31 * b._14 + a._32 * b._24 + a._33 * b._34 + a._34 * b._44;

  _41 := a._41 * b._11 + a._42 * b._21 + a._43 * b._31 + a._44 * b._41;
  _42 := a._41 * b._12 + a._42 * b._22 + a._43 * b._32 + a._44 * b._42;
  _43 := a._41 * b._13 + a._42 * b._23 + a._43 * b._33 + a._44 * b._43;
  _44 := a._41 * b._14 + a._42 * b._24 + a._43 * b._34 + a._44 * b._44;
end;

class operator TD2D_MATRIX_4X4_F.*(a: TD2D_MATRIX_4X4_F; b: TD2D_MATRIX_4X4_F): TD2D_MATRIX_4X4_F;
var
  c: TD2D_MATRIX_4X4_F;
begin
  c.SetProduct(a, b);
  Result := c;
end;

class operator TD2D_MATRIX_4X4_F.=(a, b: TD2D_MATRIX_4X4_F): longbool;
begin
  Result := (a._11 = b._11) and (a._12 = b._12) and (a._13 = b._13) and (a._14 = b._14) and
    (a._21 = b._21) and (a._22 = b._22) and (a._23 = b._23) and (a._24 = b._24) and (a._31 = b._31) and
    (a._32 = b._32) and (a._33 = b._33) and (a._34 = b._34) and (a._41 = b._41) and (a._42 = b._42) and
    (a._43 = b._43) and (a._44 = b._44);
end;

class operator TD2D_MATRIX_4X4_F.<>(a, b: TD2D_MATRIX_4X4_F): longbool;
begin
  Result := (a._11 <> b._11) or (a._12 <> b._12) or (a._13 <> b._13) or (a._14 <> b._14) or
    (a._21 <> b._21) or (a._22 <> b._22) or (a._23 <> b._23) or (a._24 <> b._24) or (a._31 <> b._31) or
    (a._32 <> b._32) or (a._33 <> b._33) or (a._34 <> b._34) or (a._41 <> b._41) or (a._42 <> b._42) or
    (a._43 <> b._43) or (a._44 <> b._44);
end;

{ TD2D_MATRIX_5X4_F }

procedure TD2D_MATRIX_5X4_F.Init;
begin
  _11 := 1;
  _12 := 0;
  _13 := 0;
  _14 := 0;

  _21 := 0;
  _22 := 1;
  _23 := 0;
  _24 := 0;

  _31 := 0;
  _32 := 0;
  _33 := 1;
  _34 := 0;

  _41 := 0;
  _42 := 0;
  _43 := 0;
  _44 := 1;

  _51 := 0;
  _52 := 0;
  _53 := 0;
  _54 := 0;
end;

procedure TD2D_MATRIX_5X4_F.Init(m11, m12, m13, m14, m21, m22, m23, m24, m31,
  m32, m33, m34, m41, m42, m43, m44, m51, m52, m53, m54: single);
begin
  _11 := m11;
  _12 := m12;
  _13 := m13;
  _14 := m14;

  _21 := m21;
  _22 := m22;
  _23 := m23;
  _24 := m24;

  _31 := m31;
  _32 := m32;
  _33 := m33;
  _34 := m34;

  _41 := m41;
  _42 := m42;
  _43 := m43;
  _44 := m44;

  _51 := m51;
  _52 := m52;
  _53 := m53;
  _54 := m54;
end;

type
  Unsigned_Bits1 = 0..(1 shl 1) - 1;
  Unsigned_Bits2 = 0..(1 shl 2) - 1;
  Unsigned_Bits4 = 0..(1 shl 4) - 1;
  Unsigned_Bits8 = 0..(1 shl 8) - 1;
  Unsigned_Bits9 = 0..(1 shl 9) - 1;
  Unsigned_Bits11 = 0..(1 shl 11) - 1;
  Unsigned_Bits12 = 0..(1 shl 12) - 1;
  Unsigned_Bits15 = 0..(1 shl 15) - 1;
  Unsigned_Bits25 = 0..(1 shl 25) - 1;
  Unsigned_Bits26 = 0..(1 shl 26) - 1;
  Unsigned_Bits30 = 0..(1 shl 30) - 1;

type

  TDWRITE_FONT_FILE_TYPE = (
    DWRITE_FONT_FILE_TYPE_UNKNOWN,
    DWRITE_FONT_FILE_TYPE_CFF,
    DWRITE_FONT_FILE_TYPE_TRUETYPE,
    DWRITE_FONT_FILE_TYPE_OPENTYPE_COLLECTION,
    DWRITE_FONT_FILE_TYPE_TYPE1_PFM,
    DWRITE_FONT_FILE_TYPE_TYPE1_PFB,
    DWRITE_FONT_FILE_TYPE_VECTOR,
    DWRITE_FONT_FILE_TYPE_BITMAP,
    DWRITE_FONT_FILE_TYPE_TRUETYPE_COLLECTION = DWRITE_FONT_FILE_TYPE_OPENTYPE_COLLECTION
  {%H-});

  TDWRITE_FONT_FACE_TYPE = (
    DWRITE_FONT_FACE_TYPE_CFF,
    DWRITE_FONT_FACE_TYPE_TRUETYPE,
    DWRITE_FONT_FACE_TYPE_OPENTYPE_COLLECTION,
    DWRITE_FONT_FACE_TYPE_TYPE1,
    DWRITE_FONT_FACE_TYPE_VECTOR,
    DWRITE_FONT_FACE_TYPE_BITMAP,
    DWRITE_FONT_FACE_TYPE_UNKNOWN,
    DWRITE_FONT_FACE_TYPE_RAW_CFF,
    DWRITE_FONT_FACE_TYPE_TRUETYPE_COLLECTION = DWRITE_FONT_FACE_TYPE_OPENTYPE_COLLECTION
  {%H-});

  TDWRITE_FONT_SIMULATIONS = (
    DWRITE_FONT_SIMULATIONS_NONE = $0000,
    DWRITE_FONT_SIMULATIONS_BOLD = $0001,
    DWRITE_FONT_SIMULATIONS_OBLIQUE = $0002
  );

  TDWRITE_FONT_WEIGHT = (
    DWRITE_FONT_WEIGHT_THIN = 100,
    DWRITE_FONT_WEIGHT_EXTRA_LIGHT = 200,
    DWRITE_FONT_WEIGHT_ULTRA_LIGHT = 200{%H-},
    DWRITE_FONT_WEIGHT_LIGHT = 300,
    DWRITE_FONT_WEIGHT_SEMI_LIGHT = 350,
    DWRITE_FONT_WEIGHT_NORMAL = 400,
    DWRITE_FONT_WEIGHT_REGULAR = 400,
    DWRITE_FONT_WEIGHT_MEDIUM = 500,
    DWRITE_FONT_WEIGHT_DEMI_BOLD = 600,
    DWRITE_FONT_WEIGHT_SEMI_BOLD = 600,
    DWRITE_FONT_WEIGHT_BOLD = 700,
    DWRITE_FONT_WEIGHT_EXTRA_BOLD = 800,
    DWRITE_FONT_WEIGHT_ULTRA_BOLD = 800,
    DWRITE_FONT_WEIGHT_BLACK = 900,
    DWRITE_FONT_WEIGHT_HEAVY = 900,
    DWRITE_FONT_WEIGHT_EXTRA_BLACK = 950,
    DWRITE_FONT_WEIGHT_ULTRA_BLACK = 950
  );

  TDWRITE_FONT_STRETCH = (
    DWRITE_FONT_STRETCH_UNDEFINED = 0,
    DWRITE_FONT_STRETCH_ULTRA_CONDENSED = 1,
    DWRITE_FONT_STRETCH_EXTRA_CONDENSED = 2,
    DWRITE_FONT_STRETCH_CONDENSED = 3,
    DWRITE_FONT_STRETCH_SEMI_CONDENSED = 4,
    DWRITE_FONT_STRETCH_NORMAL = 5,
    DWRITE_FONT_STRETCH_MEDIUM = 5{%H-},
    DWRITE_FONT_STRETCH_SEMI_EXPANDED = 6,
    DWRITE_FONT_STRETCH_EXPANDED = 7,
    DWRITE_FONT_STRETCH_EXTRA_EXPANDED = 8,
    DWRITE_FONT_STRETCH_ULTRA_EXPANDED = 9
  );

  TDWRITE_FONT_STYLE = (
    DWRITE_FONT_STYLE_NORMAL,
    DWRITE_FONT_STYLE_OBLIQUE,
    DWRITE_FONT_STYLE_ITALIC
  );

  TDWRITE_INFORMATIONAL_STRING_ID = (
    DWRITE_INFORMATIONAL_STRING_NONE,
    DWRITE_INFORMATIONAL_STRING_COPYRIGHT_NOTICE,
    DWRITE_INFORMATIONAL_STRING_VERSION_STRINGS,
    DWRITE_INFORMATIONAL_STRING_TRADEMARK,
    DWRITE_INFORMATIONAL_STRING_MANUFACTURER,
    DWRITE_INFORMATIONAL_STRING_DESIGNER,
    DWRITE_INFORMATIONAL_STRING_DESIGNER_URL,
    DWRITE_INFORMATIONAL_STRING_DESCRIPTION,
    DWRITE_INFORMATIONAL_STRING_FONT_VENDOR_URL,
    DWRITE_INFORMATIONAL_STRING_LICENSE_DESCRIPTION,
    DWRITE_INFORMATIONAL_STRING_LICENSE_INFO_URL,
    DWRITE_INFORMATIONAL_STRING_WIN32_FAMILY_NAMES,
    DWRITE_INFORMATIONAL_STRING_WIN32_SUBFAMILY_NAMES,
    DWRITE_INFORMATIONAL_STRING_TYPOGRAPHIC_FAMILY_NAMES,
    DWRITE_INFORMATIONAL_STRING_TYPOGRAPHIC_SUBFAMILY_NAMES,
    DWRITE_INFORMATIONAL_STRING_SAMPLE_TEXT,
    DWRITE_INFORMATIONAL_STRING_FULL_NAME,
    DWRITE_INFORMATIONAL_STRING_POSTSCRIPT_NAME,
    DWRITE_INFORMATIONAL_STRING_POSTSCRIPT_CID_NAME,
    DWRITE_INFORMATIONAL_STRING_WEIGHT_STRETCH_STYLE_FAMILY_NAME,
    DWRITE_INFORMATIONAL_STRING_DESIGN_SCRIPT_LANGUAGE_TAG,
    DWRITE_INFORMATIONAL_STRING_SUPPORTED_SCRIPT_LANGUAGE_TAG,

    DWRITE_INFORMATIONAL_STRING_PREFERRED_FAMILY_NAMES = DWRITE_INFORMATIONAL_STRING_TYPOGRAPHIC_FAMILY_NAMES{%H-},
    DWRITE_INFORMATIONAL_STRING_PREFERRED_SUBFAMILY_NAMES = DWRITE_INFORMATIONAL_STRING_TYPOGRAPHIC_SUBFAMILY_NAMES, DWRITE_INFORMATIONAL_STRING_WWS_FAMILY_NAME = DWRITE_INFORMATIONAL_STRING_WEIGHT_STRETCH_STYLE_FAMILY_NAME
  );

  { TDWRITE_FONT_METRICS }

  TDWRITE_FONT_METRICS = record
    designUnitsPerEm: UINT16;
    ascent: UINT16;
    descent: UINT16;
    lineGap: INT16;
    capHeight: UINT16;
    xHeight: UINT16;
    underlinePosition: INT16;
    underlineThickness: UINT16;
    strikethroughPosition: INT16;
    strikethroughThickness: UINT16;
  end;

  { TDWRITE_GLYPH_METRICS }

  TDWRITE_GLYPH_METRICS = record
    leftSideBearing: INT32;
    advanceWidth: UINT32;
    rightSideBearing: INT32;
    topSideBearing: INT32;
    advanceHeight: UINT32;
    bottomSideBearing: INT32;
    verticalOriginY: INT32;
  end;

  PDWRITE_GLYPH_METRICS = ^TDWRITE_GLYPH_METRICS;

  { TDWRITE_GLYPH_OFFSET }

  TDWRITE_GLYPH_OFFSET = record
    advanceOffset: single;
    ascenderOffset: single;
  end;

  PDWRITE_GLYPH_OFFSET = ^TDWRITE_GLYPH_OFFSET;

  TDWRITE_FACTORY_TYPE = (
    DWRITE_FACTORY_TYPE_SHARED,
    DWRITE_FACTORY_TYPE_ISOLATED
  );

  TDWRITE_PIXEL_GEOMETRY = (
    DWRITE_PIXEL_GEOMETRY_FLAT,
    DWRITE_PIXEL_GEOMETRY_RGB,
    DWRITE_PIXEL_GEOMETRY_BGR
  );

  TDWRITE_RENDERING_MODE = (
    DWRITE_RENDERING_MODE_DEFAULT,
    DWRITE_RENDERING_MODE_ALIASED,
    DWRITE_RENDERING_MODE_GDI_CLASSIC,
    DWRITE_RENDERING_MODE_GDI_NATURAL,
    DWRITE_RENDERING_MODE_NATURAL,
    DWRITE_RENDERING_MODE_NATURAL_SYMMETRIC,
    DWRITE_RENDERING_MODE_OUTLINE,
    DWRITE_RENDERING_MODE_CLEARTYPE_GDI_CLASSIC = DWRITE_RENDERING_MODE_GDI_CLASSIC{%H-},
    DWRITE_RENDERING_MODE_CLEARTYPE_GDI_NATURAL = DWRITE_RENDERING_MODE_GDI_NATURAL,
    DWRITE_RENDERING_MODE_CLEARTYPE_NATURAL = DWRITE_RENDERING_MODE_NATURAL,
    DWRITE_RENDERING_MODE_CLEARTYPE_NATURAL_SYMMETRIC = DWRITE_RENDERING_MODE_NATURAL_SYMMETRIC
  );

  { TDWRITE_MATRIX }

  TDWRITE_MATRIX = record
      m11: single;
      m12: single;
      m21: single;
      m22: single;
      dx: single;
      dy: single;
  end;

  PDWRITE_MATRIX = ^TDWRITE_MATRIX;

  TDWRITE_READING_DIRECTION = (
    DWRITE_READING_DIRECTION_LEFT_TO_RIGHT = 0,
    DWRITE_READING_DIRECTION_RIGHT_TO_LEFT = 1,
    DWRITE_READING_DIRECTION_TOP_TO_BOTTOM = 2,
    DWRITE_READING_DIRECTION_BOTTOM_TO_TOP = 3
  );

  TDWRITE_FLOW_DIRECTION = (
    DWRITE_FLOW_DIRECTION_TOP_TO_BOTTOM = 0,
    DWRITE_FLOW_DIRECTION_BOTTOM_TO_TOP = 1,
    DWRITE_FLOW_DIRECTION_LEFT_TO_RIGHT = 2,
    DWRITE_FLOW_DIRECTION_RIGHT_TO_LEFT = 3
  );

  TDWRITE_TEXT_ALIGNMENT = (
    DWRITE_TEXT_ALIGNMENT_LEADING,
    DWRITE_TEXT_ALIGNMENT_TRAILING,
    DWRITE_TEXT_ALIGNMENT_CENTER,
    DWRITE_TEXT_ALIGNMENT_JUSTIFIED
  );

  TDWRITE_PARAGRAPH_ALIGNMENT = (
    DWRITE_PARAGRAPH_ALIGNMENT_NEAR,
    DWRITE_PARAGRAPH_ALIGNMENT_FAR,
    DWRITE_PARAGRAPH_ALIGNMENT_CENTER
  );

  TDWRITE_WORD_WRAPPING = (
    DWRITE_WORD_WRAPPING_WRAP = 0,
    DWRITE_WORD_WRAPPING_NO_WRAP = 1,
    DWRITE_WORD_WRAPPING_EMERGENCY_BREAK = 2,
    DWRITE_WORD_WRAPPING_WHOLE_WORD = 3,
    DWRITE_WORD_WRAPPING_CHARACTER = 4
  );

  TDWRITE_LINE_SPACING_METHOD = (
    DWRITE_LINE_SPACING_METHOD_DEFAULT,
    DWRITE_LINE_SPACING_METHOD_UNIFORM
  );

  TDWRITE_TRIMMING_GRANULARITY = (
    DWRITE_TRIMMING_GRANULARITY_NONE,
    DWRITE_TRIMMING_GRANULARITY_CHARACTER,
    DWRITE_TRIMMING_GRANULARITY_WORD
  );

  TDWRITE_FONT_FEATURE_TAG = (
    DWRITE_FONT_FEATURE_TAG_ALTERNATIVE_FRACTIONS = $63726661,
    DWRITE_FONT_FEATURE_TAG_PETITE_CAPITALS_FROM_CAPITALS = $63703263{%H-},
    DWRITE_FONT_FEATURE_TAG_SMALL_CAPITALS_FROM_CAPITALS = $63733263,
    DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_ALTERNATES = $746c6163,
    DWRITE_FONT_FEATURE_TAG_CASE_SENSITIVE_FORMS = $65736163,
    DWRITE_FONT_FEATURE_TAG_GLYPH_COMPOSITION_DECOMPOSITION = $706d6363,
    DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_LIGATURES = $67696c63,
    DWRITE_FONT_FEATURE_TAG_CAPITAL_SPACING = $70737063,
    DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_SWASH = $68777363,
    DWRITE_FONT_FEATURE_TAG_CURSIVE_POSITIONING = $73727563,
    DWRITE_FONT_FEATURE_TAG_DEFAULT = $746c6664,
    DWRITE_FONT_FEATURE_TAG_DISCRETIONARY_LIGATURES = $67696c64,
    DWRITE_FONT_FEATURE_TAG_EXPERT_FORMS = $74707865,
    DWRITE_FONT_FEATURE_TAG_FRACTIONS = $63617266,
    DWRITE_FONT_FEATURE_TAG_FULL_WIDTH = $64697766,
    DWRITE_FONT_FEATURE_TAG_HALF_FORMS = $666c6168,
    DWRITE_FONT_FEATURE_TAG_HALANT_FORMS = $6e6c6168,
    DWRITE_FONT_FEATURE_TAG_ALTERNATE_HALF_WIDTH = $746c6168,
    DWRITE_FONT_FEATURE_TAG_HISTORICAL_FORMS = $74736968,
    DWRITE_FONT_FEATURE_TAG_HORIZONTAL_KANA_ALTERNATES = $616e6b68,
    DWRITE_FONT_FEATURE_TAG_HISTORICAL_LIGATURES = $67696c68,
    DWRITE_FONT_FEATURE_TAG_HALF_WIDTH = $64697768,
    DWRITE_FONT_FEATURE_TAG_HOJO_KANJI_FORMS = $6f6a6f68,
    DWRITE_FONT_FEATURE_TAG_JIS04_FORMS = $3430706a,
    DWRITE_FONT_FEATURE_TAG_JIS78_FORMS = $3837706a,
    DWRITE_FONT_FEATURE_TAG_JIS83_FORMS = $3338706a,
    DWRITE_FONT_FEATURE_TAG_JIS90_FORMS = $3039706a,
    DWRITE_FONT_FEATURE_TAG_KERNING = $6e72656b,
    DWRITE_FONT_FEATURE_TAG_STANDARD_LIGATURES = $6167696c,
    DWRITE_FONT_FEATURE_TAG_LINING_FIGURES = $6d756e6c,
    DWRITE_FONT_FEATURE_TAG_LOCALIZED_FORMS = $6c636f6c,
    DWRITE_FONT_FEATURE_TAG_MARK_POSITIONING = $6b72616d,
    DWRITE_FONT_FEATURE_TAG_MATHEMATICAL_GREEK = $6b72676d,
    DWRITE_FONT_FEATURE_TAG_MARK_TO_MARK_POSITIONING = $6b6d6b6d,
    DWRITE_FONT_FEATURE_TAG_ALTERNATE_ANNOTATION_FORMS = $746c616e,
    DWRITE_FONT_FEATURE_TAG_NLC_KANJI_FORMS = $6b636c6e,
    DWRITE_FONT_FEATURE_TAG_OLD_STYLE_FIGURES = $6d756e6f,
    DWRITE_FONT_FEATURE_TAG_ORDINALS = $6e64726f,
    DWRITE_FONT_FEATURE_TAG_PROPORTIONAL_ALTERNATE_WIDTH = $746c6170,
    DWRITE_FONT_FEATURE_TAG_PETITE_CAPITALS = $70616370,
    DWRITE_FONT_FEATURE_TAG_PROPORTIONAL_FIGURES = $6d756e70,
    DWRITE_FONT_FEATURE_TAG_PROPORTIONAL_WIDTHS = $64697770,
    DWRITE_FONT_FEATURE_TAG_QUARTER_WIDTHS = $64697771,
    DWRITE_FONT_FEATURE_TAG_REQUIRED_LIGATURES = $67696c72,
    DWRITE_FONT_FEATURE_TAG_RUBY_NOTATION_FORMS = $79627572,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_ALTERNATES = $746c6173,
    DWRITE_FONT_FEATURE_TAG_SCIENTIFIC_INFERIORS = $666e6973,
    DWRITE_FONT_FEATURE_TAG_SMALL_CAPITALS = $70636d73,
    DWRITE_FONT_FEATURE_TAG_SIMPLIFIED_FORMS = $6c706d73,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_1 = $31307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_2 = $32307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_3 = $33307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_4 = $34307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_5 = $35307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_6 = $36307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_7 = $37307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_8 = $38307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_9 = $39307373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_10 = $30317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_11 = $31317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_12 = $32317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_13 = $33317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_14 = $34317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_15 = $35317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_16 = $36317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_17 = $37317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_18 = $38317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_19 = $39317373,
    DWRITE_FONT_FEATURE_TAG_STYLISTIC_SET_20 = $30327373,
    DWRITE_FONT_FEATURE_TAG_SUBSCRIPT = $73627573,
    DWRITE_FONT_FEATURE_TAG_SUPERSCRIPT = $73707573,
    DWRITE_FONT_FEATURE_TAG_SWASH = $68737773,
    DWRITE_FONT_FEATURE_TAG_TITLING = $6c746974,
    DWRITE_FONT_FEATURE_TAG_TRADITIONAL_NAME_FORMS = $6d616e74,
    DWRITE_FONT_FEATURE_TAG_TABULAR_FIGURES = $6d756e74,
    DWRITE_FONT_FEATURE_TAG_TRADITIONAL_FORMS = $64617274,
    DWRITE_FONT_FEATURE_TAG_THIRD_WIDTHS = $64697774,
    DWRITE_FONT_FEATURE_TAG_UNICASE = $63696e75,
    DWRITE_FONT_FEATURE_TAG_VERTICAL_WRITING = $74726576,
    DWRITE_FONT_FEATURE_TAG_VERTICAL_ALTERNATES_AND_ROTATION = $32747276,
    DWRITE_FONT_FEATURE_TAG_SLASHED_ZERO = $6f72657a
  );

  PDWRITE_FONT_FEATURE_TAG = ^TDWRITE_FONT_FEATURE_TAG;

  { TDWRITE_TEXT_RANGE }

  TDWRITE_TEXT_RANGE = record
    startPosition: UINT32;
    length: UINT32;
  end;

  PDWRITE_TEXT_RANGE = ^TDWRITE_TEXT_RANGE;

  { TDWRITE_FONT_FEATURE }

  TDWRITE_FONT_FEATURE = record
    nameTag: TDWRITE_FONT_FEATURE_TAG;
    parameter: UINT32;
  end;

  PDWRITE_FONT_FEATURE = TDWRITE_FONT_FEATURE;

  { TDWRITE_TYPOGRAPHIC_FEATURES }

  TDWRITE_TYPOGRAPHIC_FEATURES = record
    features: PDWRITE_FONT_FEATURE;
    featureCount: UINT32;
  end;

  PDWRITE_TYPOGRAPHIC_FEATURES = ^TDWRITE_TYPOGRAPHIC_FEATURES;

  { TDWRITE_TRIMMING }

  TDWRITE_TRIMMING = record
    granularity: TDWRITE_TRIMMING_GRANULARITY;
    delimiter: UINT32;
    delimiterCount: UINT32;
  end;

  PDWRITE_TRIMMING = ^TDWRITE_TRIMMING;

  TDWRITE_SCRIPT_SHAPES = (
    DWRITE_SCRIPT_SHAPES_DEFAULT = 0,
    DWRITE_SCRIPT_SHAPES_NO_VISUAL = 1
  );

  { TDWRITE_SCRIPT_ANALYSIS }

  TDWRITE_SCRIPT_ANALYSIS = record
    script: UINT16;
    shapes: TDWRITE_SCRIPT_SHAPES;
  end;

  PDWRITE_SCRIPT_ANALYSIS = ^TDWRITE_SCRIPT_ANALYSIS;

  TDWRITE_BREAK_CONDITION = (
    DWRITE_BREAK_CONDITION_NEUTRAL,
    DWRITE_BREAK_CONDITION_CAN_BREAK,
    DWRITE_BREAK_CONDITION_MAY_NOT_BREAK,
    DWRITE_BREAK_CONDITION_MUST_BREAK
  );

  TDWRITE_NUMBER_SUBSTITUTION_METHOD = (
    DWRITE_NUMBER_SUBSTITUTION_METHOD_FROM_CULTURE,
    DWRITE_NUMBER_SUBSTITUTION_METHOD_CONTEXTUAL,
    DWRITE_NUMBER_SUBSTITUTION_METHOD_NONE,
    DWRITE_NUMBER_SUBSTITUTION_METHOD_NATIONAL,
    DWRITE_NUMBER_SUBSTITUTION_METHOD_TRADITIONAL
  );

  { IDWriteFontFileStream }

  IDWriteFontFileStream = interface(IUnknown)
    ['{6d4865fe-0ab8-4d91-8f62-5dd6be34a3e0}']
    function ReadFileFragment(out fragmentStart: Pointer; fileOffset: UINT64; fragmentSize: UINT64;
        out fragmentContext: Pointer): HResult; stdcall;
    procedure ReleaseFileFragment(fragmentContext: Pointer); stdcall;
    function GetFileSize(out fileSize: UINT64): HResult; stdcall;
    function GetLastWriteTime(out lastWriteTime: UINT64): HResult; stdcall;
  end;

  { IDWriteFontFileLoader }

  IDWriteFontFileLoader = interface(IUnknown)
    ['{727cad4e-d6af-4c9e-8a08-d695b11caa49}']
    function CreateStreamFromKey(fontFileReferenceKey: Pointer; fontFileReferenceKeySize: UINT32;
        out fontFileStream: IDWriteFontFileStream): HResult; stdcall;
  end;

  { IDWriteLocalFontFileLoader }

  IDWriteLocalFontFileLoader = interface(IDWriteFontFileLoader)
    ['{b2d9f3ec-c9fe-4a11-a2ec-d86208f7c0a2}']
    function GetFilePathLengthFromKey(fontFileReferenceKey: Pointer; fontFileReferenceKeySize: UINT32;
        out filePathLength: UINT32): HResult; stdcall;
    function GetFilePathFromKey(fontFileReferenceKey: Pointer; fontFileReferenceKeySize: UINT32;
        filePath: PWideChar; filePathSize: UINT32): HResult; stdcall;
    function GetLastWriteTimeFromKey(fontFileReferenceKey: Pointer; fontFileReferenceKeySize: UINT32;
        out lastWriteTime: TFILETIME): HResult; stdcall;
  end;

  { IDWriteFontFile }

  IDWriteFontFile = interface(IUnknown)
    ['{739d886a-cef5-47dc-8769-1a8b41bebbb0}']
    function GetReferenceKey(out fontFileReferenceKey: pointer; out fontFileReferenceKeySize: UINT32):
      HResult; stdcall;
    function GetLoader(out fontFileLoader: IDWriteFontFileLoader): HResult; stdcall;
    function Analyze(out isSupportedFontType: longbool; out fontFileType: TDWRITE_FONT_FILE_TYPE;
        out fontFaceType: TDWRITE_FONT_FACE_TYPE; out numberOfFaces: UINT32): HResult; stdcall;
  end;

  PIDWriteFontFile = ^IDWriteFontFile;

  { IDWriteRenderingParams }

  IDWriteRenderingParams = interface(IUnknown)
    ['{2F0DA53A-2ADD-47CD-82EE-D9EC34688E75}']
    function GetGamma(): single; stdcall;
    function GetEnhancedContrast(): single; stdcall;
    function GetClearTypeLevel(): single; stdcall;
    function GetPixelGeometry(): TDWRITE_PIXEL_GEOMETRY; stdcall;
    function GetRenderingMode(): TDWRITE_RENDERING_MODE; stdcall;
  end;

  { IDWriteFontFace }

  IDWriteFontFace = interface(IUnknown)
    ['{5F49804D-7024-4D43-BFA9-D25984F53849}']
    function GetType(): TDWRITE_FONT_FACE_TYPE; stdcall;
    function GetFiles(var numberOfFiles: UINT32; out fontFiles: PIDWriteFontFile): HResult; stdcall;
    function GetIndex(): UINT32; stdcall;
    function GetSimulations(): TDWRITE_FONT_SIMULATIONS; stdcall;
    function IsSymbolFont(): longbool; stdcall;
    procedure GetMetrics(out fontFaceMetrics: TDWRITE_FONT_METRICS); stdcall;
    function GetGlyphCount(): UINT16; stdcall;
    function GetDesignGlyphMetrics(glyphIndices: PUINT16; glyphCount: UINT32;
      glyphMetrics: PDWRITE_GLYPH_METRICS;
        isSideways: longbool = False): HResult; stdcall;
    function GetGlyphIndices(codePoints: PUINT32; codePointCount: UINT32; out glyphIndices: PUINT16):
      HResult; stdcall;
    function TryGetFontTable(openTypeTableTag: UINT32; out tableData: Pointer; out tableSize: UINT32;
        out tableContext: pointer; out exists: longbool): HResult; stdcall;
    procedure ReleaseFontTable(tableContext: pointer); stdcall;
    function GetGlyphRunOutline(emSize: single; glyphIndices: pUINT16; glyphAdvances: PSingle;
        glyphOffsets: PDWRITE_GLYPH_OFFSET; glyphCount: UINT32; isSideways: longbool; isRightToLeft: longbool;
        geometrySink: {IDWriteGeometrySink} IUnknown): HResult; stdcall;
    function GetRecommendedRenderingMode(emSize: single; pixelsPerDip: single;
      measuringMode: TDWRITE_MEASURING_MODE;
        renderingParams: IDWriteRenderingParams; out renderingMode: TDWRITE_RENDERING_MODE): HResult; stdcall;
    function GetGdiCompatibleMetrics(emSize: single; pixelsPerDip: single; transform: PDWRITE_MATRIX;
        out fontFaceMetrics: TDWRITE_FONT_METRICS): HResult; stdcall;
    function GetGdiCompatibleGlyphMetrics(emSize: single; pixelsPerDip: single; transform: PDWRITE_MATRIX;
        useGdiNatural: longbool; glyphIndices: PUINT16; glyphCount: UINT32; out glyphMetrics: PDWRITE_GLYPH_METRICS;
        isSideways: longbool = False): HResult; stdcall;
  end;

  { TDWRITE_GLYPH_RUN }

  TDWRITE_GLYPH_RUN = record
    fontFace: IDWriteFontFace;
    fontEmSize: single;
    glyphCount: UINT32;
    glyphIndices: PUINT16;
    glyphAdvances: PSingle;
    glyphOffsets: PDWRITE_GLYPH_OFFSET;
    isSideways: longbool;
    bidiLevel: UINT32;
  end;

  PDWRITE_GLYPH_RUN = ^TDWRITE_GLYPH_RUN;

  { TDWRITE_GLYPH_RUN_DESCRIPTION }

  TDWRITE_GLYPH_RUN_DESCRIPTION = record
    localeName: PWideChar;
    _string: PWideChar;
    stringLength: UINT32;
    clusterMap: PUINT16;
    textPosition: UINT32;
  end;

  PDWRITE_GLYPH_RUN_DESCRIPTION = ^TDWRITE_GLYPH_RUN_DESCRIPTION;

  { TDWRITE_UNDERLINE }

  TDWRITE_UNDERLINE = record
    Width: single;
    thickness: single;
    offset: single;
    runHeight: single;
    readingDirection: TDWRITE_READING_DIRECTION;
    flowDirection: TDWRITE_FLOW_DIRECTION;
    localeName: PWideChar;
    measuringMode: TDWRITE_MEASURING_MODE;
  end;

  PDWRITE_UNDERLINE = ^TDWRITE_UNDERLINE;

  { TDWRITE_STRIKETHROUGH }

  TDWRITE_STRIKETHROUGH = record
    Width: single;
    thickness: single;
    offset: single;
    readingDirection: TDWRITE_READING_DIRECTION;
    flowDirection: TDWRITE_FLOW_DIRECTION;
    localeName: PWideChar;
    measuringMode: TDWRITE_MEASURING_MODE;
  end;

  PDWRITE_STRIKETHROUGH = ^TDWRITE_STRIKETHROUGH;

  { TDWRITE_LINE_METRICS }

  TDWRITE_LINE_METRICS = record
    length: UINT32;
    trailingWhitespaceLength: UINT32;
    newlineLength: UINT32;
    Height: single;
    baseline: single;
    isTrimmed: longbool;
  end;

  PDWRITE_LINE_METRICS = ^TDWRITE_LINE_METRICS;

  { IDWriteFontFileEnumerator }

  IDWriteFontFileEnumerator = interface(IUnknown)
    ['{72755049-5ff7-435d-8348-4be97cfa6c7c}']
    function MoveNext(out hasCurrentFile: longbool): HResult; stdcall;
    function GetCurrentFontFile(out fontFile: IDWriteFontFile): HResult; stdcall;
  end;

  IDWriteFactory = interface;

  { IDWriteFontCollectionLoader }

  IDWriteFontCollectionLoader = interface(IUnknown)
    ['{cca920e4-52f0-492b-bfa8-29c72ee0a468}']
    function CreateEnumeratorFromKey(factory: IDWriteFactory; collectionKey: pointer;
      collectionKeySize: UINT32;
        out fontFileEnumerator: IDWriteFontFileEnumerator): HResult; stdcall;
  end;

  { IDWriteLocalizedStrings }

  IDWriteLocalizedStrings = interface(IUnknown)
    ['{08256209-099a-4b34-b86d-c22b110e7771}']
    function GetCount(): UINT32; stdcall;
    function FindLocaleName(localeName: PWideChar; out index: UINT32; out exists: longbool): HResult; stdcall;
    function GetLocaleNameLength(index: UINT32; out length: UINT32): HResult; stdcall;
    function GetLocaleName(index: UINT32; out localeName: PWideChar; size: UINT32): HResult; stdcall;
    function GetStringLength(index: UINT32; out length: UINT32): HResult; stdcall;
    function GetString(index: UINT32; out stringBuffer: PWideChar; size: UINT32): HResult; stdcall;
  end;

  IDWriteFontFamily = interface;
  IDWriteFont = interface;

  { IDWriteFontCollection }

  IDWriteFontCollection = interface(IUnknown)
    ['{a84cee02-3eea-4eee-a827-87c1a02a0fcc}']
    function GetFontFamilyCount(): UINT32; stdcall;
    function GetFontFamily(index: UINT32; out fontFamily: IDWriteFontFamily): HResult; stdcall;
    function FindFamilyName(familyName: PWideChar; out index: UINT32; out exists: longbool): HResult; stdcall;
    function GetFontFromFontFace(fontFace: IDWriteFontFace; out font: IDWriteFont): HResult; stdcall;
  end;

  { IDWriteFontList }

  IDWriteFontList = interface(IUnknown)
    ['{1a0d8438-1d97-4ec1-aef9-a2fb86ed6acb}']
    function GetFontCollection(out fontCollection: IDWriteFontCollection): HResult; stdcall;
    function GetFontCount(): UINT32; stdcall;
    function GetFont(index: UINT32; out font: IDWriteFont): HResult; stdcall;
  end;

  IDWriteFontFamily = interface(IDWriteFontList)
    ['{da20d8ef-812a-4c43-9802-62ec4abd7add}']
    function GetFamilyNames(out names: IDWriteLocalizedStrings): HResult; stdcall;
    function GetFirstMatchingFont(weight: TDWRITE_FONT_WEIGHT; stretch: TDWRITE_FONT_STRETCH;
      style: TDWRITE_FONT_STYLE;
        out matchingFont: IDWriteFont): HResult; stdcall;
    function GetMatchingFonts(weight: TDWRITE_FONT_WEIGHT; stretch: TDWRITE_FONT_STRETCH;
      style: TDWRITE_FONT_STYLE;
        out matchingFonts: IDWriteFontList): HResult; stdcall;
  end;

  { IDWriteFont }

  IDWriteFont = interface(IUnknown)
    ['{acd16696-8c14-4f5d-877e-fe3fc1d32737}']
    function GetFontFamily(out fontFamily: IDWriteFontFamily): HResult; stdcall;
    function GetWeight(): TDWRITE_FONT_WEIGHT; stdcall;
    function GetStretch(): TDWRITE_FONT_STRETCH; stdcall;
    function GetStyle(): TDWRITE_FONT_STYLE; stdcall;
    function IsSymbolFont(): longbool; stdcall;
    function GetFaceNames(out names: IDWriteLocalizedStrings): HResult; stdcall;
    function GetInformationalStrings(informationalStringID: TDWRITE_INFORMATIONAL_STRING_ID;
        out informationalStrings: IDWriteLocalizedStrings; out exists: longbool): HResult; stdcall;
    function GetSimulations(): TDWRITE_FONT_SIMULATIONS; stdcall;
    procedure GetMetrics(out fontMetrics: TDWRITE_FONT_METRICS); stdcall;
    function HasCharacter(unicodeValue: UINT32; out exists: longbool): HResult; stdcall;
    function CreateFontFace(out fontFace: IDWriteFontFace): HResult; stdcall;
  end;

  IDWriteInlineObject = interface;

  { IDWriteTextFormat }

  IDWriteTextFormat = interface(IUnknown)
    ['{9c906818-31d7-4fd3-a151-7c5e225db55a}']
    function SetTextAlignment(textAlignment: TDWRITE_TEXT_ALIGNMENT): HResult; stdcall;
    function SetParagraphAlignment(paragraphAlignment: TDWRITE_PARAGRAPH_ALIGNMENT): HResult; stdcall;
    function SetWordWrapping(wordWrapping: TDWRITE_WORD_WRAPPING): HResult; stdcall;
    function SetReadingDirection(readingDirection: TDWRITE_READING_DIRECTION): HResult; stdcall;
    function SetFlowDirection(flowDirection: TDWRITE_FLOW_DIRECTION): HResult; stdcall;
    function SetIncrementalTabStop(incrementalTabStop: single): HResult; stdcall;
    function SetTrimming(trimmingOptions: PDWRITE_TRIMMING; trimmingSign: IDWriteInlineObject):
      HResult; stdcall;
    function SetLineSpacing(lineSpacingMethod: TDWRITE_LINE_SPACING_METHOD; lineSpacing: single;
      baseline: single): HResult; stdcall;
    function GetTextAlignment(): TDWRITE_TEXT_ALIGNMENT; stdcall;
    function GetParagraphAlignment(): TDWRITE_PARAGRAPH_ALIGNMENT; stdcall;
    function GetWordWrapping(): TDWRITE_WORD_WRAPPING; stdcall;
    function GetReadingDirection(): TDWRITE_READING_DIRECTION; stdcall;
    function GetFlowDirection(): TDWRITE_FLOW_DIRECTION; stdcall;
    function GetIncrementalTabStop(): single; stdcall;
    function GetTrimming(out trimmingOptions: TDWRITE_TRIMMING; out trimmingSign: IDWriteInlineObject):
      HResult; stdcall;
    function GetLineSpacing(out lineSpacingMethod: TDWRITE_LINE_SPACING_METHOD; out lineSpacing: single;
        out baseline: single): HResult; stdcall;
    function GetFontCollection(out fontCollection: IDWriteFontCollection): HResult; stdcall;
    function GetFontFamilyNameLength(): HResult; stdcall;
    function GetFontFamilyName(out fontFamilyName: PWideChar; nameSize: UINT32): UINT32; stdcall;
    function GetFontWeight(): TDWRITE_FONT_WEIGHT; stdcall;
    function GetFontStyle(): TDWRITE_FONT_STYLE; stdcall;
    function GetFontStretch(): TDWRITE_FONT_STRETCH; stdcall;
    function GetFontSize(): single; stdcall;
    function GetLocaleNameLength(): HResult; stdcall;
    function GetLocaleName(out localeName: PWideChar; nameSize: UINT32): UINT32; stdcall;
  end;

  { IDWriteTypography }

  IDWriteTypography = interface(IUnknown)
    ['{55f1112b-1dc2-4b3c-9541-f46894ed85b6}']
    function AddFontFeature(fontFeature: TDWRITE_FONT_FEATURE): HResult; stdcall;
    function GetFontFeatureCount(): UINT32; stdcall;
    function GetFontFeature(fontFeatureIndex: UINT32; out fontFeature: TDWRITE_FONT_FEATURE):
      HResult; stdcall;
  end;

  { TDWRITE_CLUSTER_METRICS }

  TDWRITE_CLUSTER_METRICS = record
    Width: single;
    length: UINT16;
    canWrapLineAfter: Unsigned_Bits1;
    isWhitespace: Unsigned_Bits1;
    isNewline: Unsigned_Bits1;
    isSoftHyphen: Unsigned_Bits1;
    isRightToLeft: Unsigned_Bits1;
    padding: Unsigned_Bits11;
  end;

  PDWRITE_CLUSTER_METRICS = ^TDWRITE_CLUSTER_METRICS;

  { TDWRITE_TEXT_METRICS }

  TDWRITE_TEXT_METRICS = record
    left: single;
    top: single;
    Width: single;
    widthIncludingTrailingWhitespace: single;
    Height: single;
    layoutWidth: single;
    layoutHeight: single;
    maxBidiReorderingDepth: UINT32;
    lineCount: UINT32;
  end;

  PDWRITE_TEXT_METRICS = ^TDWRITE_TEXT_METRICS;

  { TDWRITE_INLINE_OBJECT_METRICS }

  TDWRITE_INLINE_OBJECT_METRICS = record
    Width: single;
    Height: single;
    baseline: single;
    supportsSideways: longbool;
  end;

  PDWRITE_INLINE_OBJECT_METRICS = ^TDWRITE_INLINE_OBJECT_METRICS;

  { TDWRITE_OVERHANG_METRICS }

  TDWRITE_OVERHANG_METRICS = record
    left: single;
    top: single;
    right: single;
    bottom: single;
  end;

  PDWRITE_OVERHANG_METRICS = ^TDWRITE_OVERHANG_METRICS;

  { TDWRITE_HIT_TEST_METRICS }

  TDWRITE_HIT_TEST_METRICS = record
    textPosition: UINT32;
    length: UINT32;
    left: single;
    top: single;
    Width: single;
    Height: single;
    bidiLevel: UINT32;
    isText: longbool;
    isTrimmed: longbool;
  end;

  PDWRITE_HIT_TEST_METRICS = ^TDWRITE_HIT_TEST_METRICS;

  IDWriteTextRenderer = interface;
  IDWriteFontFallback = interface;

  IDWriteTextLayout = interface(IDWriteTextFormat)
    ['{53737037-6d14-410b-9bfe-0b182bb70961}']
    function SetMaxWidth(maxWidth: single): HResult; stdcall;
    function SetMaxHeight(maxHeight: single): HResult; stdcall;
    function SetFontCollection(fontCollection: IDWriteFontCollection; textRange: TDWRITE_TEXT_RANGE):
      HResult; stdcall;
    function SetFontFamilyName(fontFamilyName: PWideChar; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetFontWeight(fontWeight: TDWRITE_FONT_WEIGHT; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetFontStyle(fontStyle: TDWRITE_FONT_STYLE; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetFontStretch(fontStretch: TDWRITE_FONT_STRETCH; textRange: TDWRITE_TEXT_RANGE):
      HResult; stdcall;
    function SetFontSize(fontSize: single; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetUnderline(hasUnderline: longbool; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetStrikethrough(hasStrikethrough: longbool; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetDrawingEffect(const drawingEffect: IUnknown; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetInlineObject(inlineObject: IDWriteInlineObject; textRange: TDWRITE_TEXT_RANGE):
      HResult; stdcall;
    function SetTypography(typography: IDWriteTypography; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetLocaleName(localeName: PWideChar; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetMaxWidth(): single; stdcall;
    function GetMaxHeight(): single; stdcall;
    function GetFontCollection(currentPosition: UINT32; out fontCollection: IDWriteFontCollection;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontFamilyNameLength(currentPosition: UINT32; out nameLength: UINT32;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontFamilyName(currentPosition: UINT32; out fontFamilyName: PWideChar; nameSize: UINT32;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontWeight(currentPosition: UINT32; out fontWeight: TDWRITE_FONT_WEIGHT;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontStyle(currentPosition: UINT32; out fontStyle: TDWRITE_FONT_STYLE;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontStretch(currentPosition: UINT32; out fontStretch: TDWRITE_FONT_STRETCH;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetFontSize(currentPosition: UINT32; out fontSize: single; out textRange: TDWRITE_TEXT_RANGE):
      HResult; stdcall; overload;
    function GetUnderline(currentPosition: UINT32; out hasUnderline: longbool;
      out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetStrikethrough(currentPosition: UINT32; out hasStrikethrough: longbool;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetDrawingEffect(currentPosition: UINT32; out drawingEffect: IUnknown;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetInlineObject(currentPosition: UINT32; out inlineObject: IDWriteInlineObject;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetTypography(currentPosition: UINT32; out typography: IDWriteTypography;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetLocaleNameLength(currentPosition: UINT32; out nameLength: UINT32;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function GetLocaleName(currentPosition: UINT32; out localeName: PWideChar; nameSize: UINT32;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall; overload;
    function Draw(clientDrawingContext: Pointer; renderer: IDWriteTextRenderer; originX: single;
      originY: single): HResult; stdcall;
    function GetLineMetrics(lineMetrics: PDWRITE_LINE_METRICS; maxLineCount: UINT32;
        out actualLineCount: UINT32): HResult; stdcall;
    function GetMetrics(out textMetrics: TDWRITE_TEXT_METRICS): HResult; stdcall; overload;
    function GetOverhangMetrics(out overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
    function GetClusterMetrics(out clusterMetrics: PDWRITE_CLUSTER_METRICS; maxClusterCount: UINT32;
        out actualClusterCount: UINT32): HResult; stdcall;
    function DetermineMinWidth(out minWidth: single): HResult; stdcall;
    function HitTestPoint(pointX: single; pointY: single; out isTrailingHit: longbool; out isInside: longbool;
        out hitTestMetrics: TDWRITE_HIT_TEST_METRICS): HResult; stdcall;
    function HitTestTextPosition(textPosition: UINT32; isTrailingHit: longbool; out pointX: single;
        out pointY: single; out hitTestMetrics: TDWRITE_HIT_TEST_METRICS): HResult; stdcall;
    function HitTestTextRange(textPosition: UINT32; textLength: UINT32; originX: single; originY: single;
        hitTestMetrics: PDWRITE_HIT_TEST_METRICS; maxHitTestMetricsCount: UINT32; out actualHitTestMetricsCount: UINT32): HResult; stdcall;
  end;

  TDWRITE_VERTICAL_GLYPH_ORIENTATION = (
    DWRITE_VERTICAL_GLYPH_ORIENTATION_DEFAULT,
    DWRITE_VERTICAL_GLYPH_ORIENTATION_STACKED
  );

  TDWRITE_OPTICAL_ALIGNMENT = (
    DWRITE_OPTICAL_ALIGNMENT_NONE,
    DWRITE_OPTICAL_ALIGNMENT_NO_SIDE_BEARINGS
    );

  TDWRITE_GRID_FIT_MODE = (
    DWRITE_GRID_FIT_MODE_DEFAULT,
    DWRITE_GRID_FIT_MODE_DISABLED,
    DWRITE_GRID_FIT_MODE_ENABLED
    );

  { TDWRITE_TEXT_METRICS1 }

  TDWRITE_TEXT_METRICS1 = record
    left: single;
    top: single;
    Width: single;
    widthIncludingTrailingWhitespace: single;
    Height: single;
    layoutWidth: single;
    layoutHeight: single;
    maxBidiReorderingDepth: UINT32;
    lineCount: UINT32;
    heightIncludingTrailingWhitespace: single;
  end;

  PDWRITE_TEXT_METRICS1 = ^TDWRITE_TEXT_METRICS1;

  { IDWriteTextLayout1 }

  IDWriteTextLayout1 = interface(IDWriteTextLayout)
    ['{9064D822-80A7-465C-A986-DF65F78B8FEB}']
    function SetPairKerning(isPairKerningEnabled: longbool; textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetPairKerning(currentPosition: UINT32; out isPairKerningEnabled: longbool;
        out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function SetCharacterSpacing(leadingSpacing: single; trailingSpacing: single; minimumAdvanceWidth: single;
        textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
    function GetCharacterSpacing(currentPosition: UINT32; out leadingSpacing: single;
      out trailingSpacing: single;
        out minimumAdvanceWidth: single; out textRange: TDWRITE_TEXT_RANGE): HResult; stdcall;
  end;

  { TDWRITE_LINE_METRICS1 }

  TDWRITE_LINE_METRICS1 = record
    leadingBefore: single;
    leadingAfter: single;
  end;

  PDWRITE_LINE_METRICS1 = ^TDWRITE_LINE_METRICS1;

  TDWRITE_FONT_LINE_GAP_USAGE = (
    DWRITE_FONT_LINE_GAP_USAGE_DEFAULT,
    DWRITE_FONT_LINE_GAP_USAGE_DISABLED,
    DWRITE_FONT_LINE_GAP_USAGE_ENABLED
  );

  PDWRITE_FONT_LINE_GAP_USAGE = ^TDWRITE_FONT_LINE_GAP_USAGE;

  { TDWRITE_LINE_SPACING }

  TDWRITE_LINE_SPACING = record
    method: TDWRITE_LINE_SPACING_METHOD;
    Height: single;
    baseline: single;
    leadingBefore: single;
    fontLineGapUsage: TDWRITE_FONT_LINE_GAP_USAGE;
  end;

  PDWRITE_LINE_SPACING = ^TDWRITE_LINE_SPACING;

  { IDWriteTextLayout2 }

  IDWriteTextLayout2 = interface(IDWriteTextLayout1)
    ['{1093C18F-8D5E-43F0-B064-0917311B525E}']
    function GetMetrics(textMetrics: PDWRITE_TEXT_METRICS1): HRESULT; stdcall;
    function SetVerticalGlyphOrientation(glyphOrientation: TDWRITE_VERTICAL_GLYPH_ORIENTATION):
      HRESULT; stdcall;
    function GetVerticalGlyphOrientation(): TDWRITE_VERTICAL_GLYPH_ORIENTATION; stdcall;
    function SetLastLineWrapping(isLastLineWrappingEnabled: boolean): HRESULT; stdcall;
    function GetLastLineWrapping(): boolean; stdcall;
    function SetOpticalAlignment(opticalAlignment: TDWRITE_OPTICAL_ALIGNMENT): HRESULT; stdcall;
    function GetOpticalAlignment(): TDWRITE_OPTICAL_ALIGNMENT; stdcall;
    function SetFontFallback(fontFallback: IDWriteFontFallback): HRESULT; stdcall;
    function GetFontFallback(out fontFallback: IDWriteFontFallback): HRESULT; stdcall;
  end;

  { IDWriteTextLayout3 }

  IDWriteTextLayout3 = interface(IDWriteTextLayout2)
    ['{07DDCD52-020E-4DE8-AC33-6C953D83F92D}']
    function InvalidateLayout(): HRESULT; stdcall;
    function SetLineSpacing(lineSpacingOptions: PDWRITE_LINE_SPACING): HRESULT; overload; stdcall;
    function GetLineSpacing(lineSpacingOptions: PDWRITE_LINE_SPACING): HRESULT; overload; stdcall;
    function GetLineMetrics(
      lineMetrics: PDWRITE_LINE_METRICS1; maxLineCount: uint32;
      actualLineCount: PUINT32): HRESULT; overload; stdcall;
  end;

  TDWRITE_FONT_AXIS_TAG = (
    DWRITE_FONT_AXIS_TAG_WEIGHT = ((Ord('t') shl 24) or (Ord('h') shl 16) or (Ord('g') shl 8) or Ord('w')),
    DWRITE_FONT_AXIS_TAG_WIDTH = ((Ord('h') shl 24) or (Ord('t') shl 16) or (Ord('d') shl 8) or Ord('w')){%H-},
    DWRITE_FONT_AXIS_TAG_SLANT = ((Ord('t') shl 24) or (Ord('n') shl 16) or (Ord('l') shl 8) or Ord('s')),
    DWRITE_FONT_AXIS_TAG_OPTICAL_SIZE = ((Ord('z') shl 24) or (Ord('s') shl 16) or (Ord('p') shl 8) or
    Ord('o')), DWRITE_FONT_AXIS_TAG_ITALIC = ((Ord('l') shl 24) or (Ord('a') shl 16) or (Ord('t') shl 8) or
    Ord('i'))
  );

  PDWRITE_FONT_AXIS_TAG = ^TDWRITE_FONT_AXIS_TAG;

  { TDWRITE_FONT_AXIS_VALUE }

  TDWRITE_FONT_AXIS_VALUE = record
    axisTag: TDWRITE_FONT_AXIS_TAG;
    Value: single;
  end;

  PDWRITE_FONT_AXIS_VALUE = ^TDWRITE_FONT_AXIS_VALUE;

  TDWRITE_AUTOMATIC_FONT_AXES = (
    DWRITE_AUTOMATIC_FONT_AXES_NONE = $0000,
    DWRITE_AUTOMATIC_FONT_AXES_OPTICAL_SIZE = $0001
  );

  PDWRITE_AUTOMATIC_FONT_AXES = ^TDWRITE_AUTOMATIC_FONT_AXES;

  { IDWriteTextLayout4 }

  IDWriteTextLayout4 = interface(IDWriteTextLayout3)
    ['{05A9BF42-223F-4441-B5FB-8263685F55E9}']
    function SetFontAxisValues(fontAxisValues: PDWRITE_FONT_AXIS_VALUE; fontAxisValueCount: uint32;
      textRange: TDWRITE_TEXT_RANGE): HRESULT; stdcall;
    function GetFontAxisValueCount(currentPosition: uint32): uint32; stdcall;
    function GetFontAxisValues(currentPosition: uint32;
      fontAxisValues: PDWRITE_FONT_AXIS_VALUE; fontAxisValueCount: uint32;
      textRange: PDWRITE_TEXT_RANGE = nil): HRESULT; stdcall;
    function GetAutomaticFontAxes(): TDWRITE_AUTOMATIC_FONT_AXES; stdcall;
    function SetAutomaticFontAxes(automaticFontAxes: TDWRITE_AUTOMATIC_FONT_AXES): HRESULT; stdcall;
  end;

  { IDWriteNumberSubstitution }

  IDWriteNumberSubstitution = interface(IUnknown)
    ['{14885CC9-BAB0-4f90-B6ED-5C366A2CD03D}']
  end;

  { IDWriteTextAnalysisSource }

  IDWriteTextAnalysisSource = interface(IUnknown)
    ['{688E1A58-5094-47C8-ADC8-FBCEA60AE92B}']
    function GetTextAtPosition(textPosition: UINT32; out textString: PWideChar; out textLength: UINT32):
      HResult; stdcall;
    function GetTextBeforePosition(textPosition: UINT32; out textString: PWideChar; out textLength: UINT32):
      HResult; stdcall;
    function GetParagraphReadingDirection(): TDWRITE_READING_DIRECTION; stdcall;
    function GetLocaleName(textPosition: UINT32; out textLength: UINT32; out localeName: PWideChar):
      HResult; stdcall;
    function GetNumberSubstitution(textPosition: UINT32; out textLength: UINT32;
        out numberSubstitution: IDWriteNumberSubstitution): HResult; stdcall;
  end;

  { IDWriteFontFallback }

  IDWriteFontFallback = interface(IUnknown)
    ['{EFA008F9-F7A1-48BF-B05C-F224713CC0FF}']
    function MapCharacters(analysisSource: IDWriteTextAnalysisSource; textPosition: UINT32;
      textLength: UINT32;
        baseFontCollection: IDWriteFontCollection; baseFamilyName: PWideChar; baseWeight: TDWRITE_FONT_WEIGHT;
        baseStyle: TDWRITE_FONT_STYLE; baseStretch: TDWRITE_FONT_STRETCH; out mappedLength: UINT32;
        out mappedFont: IDWriteFont; out scale: single): HResult; stdcall;
  end;

  { TDWRITE_UNICODE_RANGE }

  TDWRITE_UNICODE_RANGE = record
    first: UINT32;
    last: UINT32;
  end;

  PDWRITE_UNICODE_RANGE = ^TDWRITE_UNICODE_RANGE;

  { IDWriteFontFallbackBuilder }

  IDWriteFontFallbackBuilder = interface(IUnknown)
    ['{FD882D06-8ABA-4FB8-B849-8BE8B73E14DE}']
    function AddMapping(ranges: PDWRITE_UNICODE_RANGE; rangesCount: UINT32; targetFamilyNames: PWideChar;
        targetFamilyNamesCount: UINT32; fontCollection: IDWriteFontCollection = nil; localeName: PWideChar = nil;
        baseFamilyName: PWideChar = nil; scale: single = 1.0): HResult; stdcall;
    function AddMappings(fontFallback: IDWriteFontFallback): HResult; stdcall;
    function CreateFontFallback(out fontFallback: IDWriteFontFallback): HResult; stdcall;
  end;

  { TDWRITE_LINE_BREAKPOINT }

  TDWRITE_LINE_BREAKPOINT = record
    breakConditionBefore: Unsigned_Bits2;
    breakConditionAfter: Unsigned_Bits2;
    isWhitespace: Unsigned_Bits1;
    isSoftHyphen: Unsigned_Bits1;
    padding: Unsigned_Bits2;
  end;

  { TDWRITE_SHAPING_TEXT_PROPERTIES }

  TDWRITE_SHAPING_TEXT_PROPERTIES = record
    isShapedAlone: Unsigned_Bits1;
    reserved: Unsigned_Bits15;
  end;

  { TDWRITE_SHAPING_GLYPH_PROPERTIES }

  TDWRITE_SHAPING_GLYPH_PROPERTIES = record
    justification: Unsigned_Bits4;
    isClusterStart: Unsigned_Bits1;
    isDiacritic: Unsigned_Bits1;
    isZeroWidthSpace: Unsigned_Bits1;
    reserved: Unsigned_Bits9;
  end;

  PDWRITE_LINE_BREAKPOINT = ^TDWRITE_LINE_BREAKPOINT;
  PDWRITE_SHAPING_TEXT_PROPERTIES = ^TDWRITE_SHAPING_TEXT_PROPERTIES;
  PDWRITE_SHAPING_GLYPH_PROPERTIES = ^TDWRITE_SHAPING_GLYPH_PROPERTIES;

  { IDWriteTextAnalysisSink }

  IDWriteTextAnalysisSink = interface(IUnknown)
    ['{5810cd44-0ca0-4701-b3fa-bec5182ae4f6}']
    function SetScriptAnalysis(textPosition: UINT32; textLength: UINT32;
      scriptAnalysis: PDWRITE_SCRIPT_ANALYSIS): HResult; stdcall;
    function SetLineBreakpoints(textPosition: UINT32; textLength: UINT32;
      lineBreakpoints: PDWRITE_LINE_BREAKPOINT): HResult; stdcall;
    function SetBidiLevel(textPosition: UINT32; textLength: UINT32; explicitLevel: UINT8;
      resolvedLevel: UINT8): HResult; stdcall;
    function SetNumberSubstitution(textPosition: UINT32; textLength: UINT32;
        numberSubstitution: IDWriteNumberSubstitution): HResult; stdcall;
  end;

  { IDWriteTextAnalyzer }

  IDWriteTextAnalyzer = interface(IUnknown)
    ['{b7e6163e-7f46-43b4-84b3-e4e6249c365d}']
    function AnalyzeScript(analysisSource: IDWriteTextAnalysisSource; textPosition: UINT32;
      textLength: UINT32;
        analysisSink: IDWriteTextAnalysisSink): HResult; stdcall;
    function AnalyzeBidi(analysisSource: IDWriteTextAnalysisSource; textPosition: UINT32; textLength: UINT32;
        analysisSink: IDWriteTextAnalysisSink): HResult; stdcall;
    function AnalyzeNumberSubstitution(analysisSource: IDWriteTextAnalysisSource; textPosition: UINT32;
        textLength: UINT32; analysisSink: IDWriteTextAnalysisSink): HResult; stdcall;
    function AnalyzeLineBreakpoints(analysisSource: IDWriteTextAnalysisSource; textPosition: UINT32;
        textLength: UINT32; analysisSink: IDWriteTextAnalysisSink): HResult; stdcall;
    function GetGlyphs(textString: PWideChar; textLength: UINT32; fontFace: IDWriteFontFace;
      isSideways: longbool;
        isRightToLeft: longbool; scriptAnalysis: PDWRITE_SCRIPT_ANALYSIS; localeName: PWideChar;
        numberSubstitution: IDWriteNumberSubstitution; features: PDWRITE_TYPOGRAPHIC_FEATURES; featureRangeLengths: PUINT32;
        featureRanges: UINT32; maxGlyphCount: UINT32; out clusterMap: PUINT16; out textProps: PDWRITE_SHAPING_TEXT_PROPERTIES;
        out glyphIndices: PUINT16; out glyphProps: PDWRITE_SHAPING_GLYPH_PROPERTIES; out actualGlyphCount: UINT32): HResult; stdcall;
    function GetGlyphPlacements(textString: PWideChar; clusterMap: PUINT16;
      textProps: PDWRITE_SHAPING_TEXT_PROPERTIES;
        textLength: UINT32; glyphIndices: UINT16; glyphProps: PDWRITE_SHAPING_GLYPH_PROPERTIES; glyphCount: UINT32;
        fontFace: IDWriteFontFace; fontEmSize: single; isSideways: longbool; isRightToLeft: longbool;
        scriptAnalysis: PDWRITE_SCRIPT_ANALYSIS; localeName: PWideChar; features: PDWRITE_TYPOGRAPHIC_FEATURES;
        featureRangeLengths: PUINT32; featureRanges: UINT32; out glyphAdvances: PSingle;
        out glyphOffsets: PDWRITE_GLYPH_OFFSET): HResult; stdcall;
    function GetGdiCompatibleGlyphPlacements(textString: PWideChar; clusterMap: PUINT16;
        textProps: PDWRITE_SHAPING_TEXT_PROPERTIES; textLength: UINT32; glyphIndices: PUINT16;
        glyphProps: PDWRITE_SHAPING_GLYPH_PROPERTIES; glyphCount: UINT32; fontFace: IDWriteFontFace;
        fontEmSize: single; pixelsPerDip: single; transform: PDWRITE_MATRIX; useGdiNatural: longbool;
        isSideways: longbool; isRightToLeft: longbool; scriptAnalysis: PDWRITE_SCRIPT_ANALYSIS; localeName: PWideChar;
        features: PDWRITE_TYPOGRAPHIC_FEATURES; featureRangeLengths: PUINT32; featureRanges: UINT32;
        out glyphAdvances: PSingle; out glyphOffsets: PDWRITE_GLYPH_OFFSET): HResult; stdcall;
  end;

  { IDWriteBitmapRenderTarget }

  IDWriteBitmapRenderTarget = interface(IUnknown)
    ['{5e5a32a3-8dff-4773-9ff6-0696eab77267}']
    function DrawGlyphRun(baselineOriginX: single; baselineOriginY: single;
      measuringMode: TDWRITE_MEASURING_MODE;
        glyphRun: PDWRITE_GLYPH_RUN; renderingParams: IDWriteRenderingParams; textColor: TCOLORREF;
        out blackBoxRect: TRECT): HResult; stdcall;
    function GetMemoryDC(): HDC; stdcall;
    function GetPixelsPerDip(): single; stdcall;
    function SetPixelsPerDip(pixelsPerDip: single): HResult; stdcall;
    function GetCurrentTransform(out transform: TDWRITE_MATRIX): HResult; stdcall;
    function SetCurrentTransform(transform: PDWRITE_MATRIX): HResult; stdcall;
    function GetSize(out size: TSIZE): HResult; stdcall;
    function Resize(Width: UINT32; Height: UINT32): HResult; stdcall;
  end;

  { IDWriteGdiInterop }

  IDWriteGdiInterop = interface(IUnknown)
    ['{1edd9491-9853-4299-898f-6432983b6f3a}']
    function CreateFontFromLOGFONT(logFont: PLOGFONTW; out font: IDWriteFont): HResult; stdcall;
    function ConvertFontToLOGFONT(font: IDWriteFont; out logFont: TLOGFONTW; out isSystemFont: longbool):
      HResult; stdcall;
    function ConvertFontFaceToLOGFONT(font: IDWriteFontFace; out logFont: LOGFONTW): HResult; stdcall;
    function CreateFontFaceFromHdc(hdc: HDC; out fontFace: IDWriteFontFace): HResult; stdcall;
    function CreateBitmapRenderTarget(hdc: HDC; Width: UINT32; Height: UINT32;
        out renderTarget: IDWriteBitmapRenderTarget): HResult; stdcall;
  end;

  TDWRITE_TEXTURE_TYPE = (
    DWRITE_TEXTURE_ALIASED_1x1,
    DWRITE_TEXTURE_CLEARTYPE_3x1
  );

  { IDWriteGlyphRunAnalysis }

  IDWriteGlyphRunAnalysis = interface(IUnknown)
    ['{7d97dbf7-e085-42d4-81e3-6a883bded118}']
    function GetAlphaTextureBounds(textureType: TDWRITE_TEXTURE_TYPE; out textureBounds: TRECT):
      HResult; stdcall;
    function CreateAlphaTexture(textureType: TDWRITE_TEXTURE_TYPE; textureBounds: PRECT;
      out alphaValues: PBYTE;
        bufferSize: UINT32): HResult; stdcall;
    function GetAlphaBlendParams(renderingParams: IDWriteRenderingParams; out blendGamma: single;
        out blendEnhancedContrast: single; out blendClearTypeLevel: single): HResult; stdcall;
  end;

  { IDWriteFactory }

  IDWriteFactory = interface(IUnknown)
    ['{b859ee5a-d838-4b5b-a2e8-1adc7d93db48}']
    function GetSystemFontCollection(out fontCollection: IDWriteFontCollection;
      checkForUpdates: longbool = False): HResult; stdcall;
    function CreateCustomFontCollection(collectionLoader: IDWriteFontCollectionLoader; collectionKey: pointer;
        collectionKeySize: UINT32; out fontCollection: IDWriteFontCollection): HResult; stdcall;
    function RegisterFontCollectionLoader(fontCollectionLoader: IDWriteFontCollectionLoader):
      HResult; stdcall;
    function UnregisterFontCollectionLoader(fontCollectionLoader: IDWriteFontCollectionLoader):
      HResult; stdcall;
    function CreateFontFileReference(filePath: PWideChar; lastWriteTime: PFILETIME;
      out fontFile: IDWriteFontFile): HResult; stdcall;
    function CreateCustomFontFileReference(fontFileReferenceKey: Pointer; fontFileReferenceKeySize: UINT32;
        fontFileLoader: IDWriteFontFileLoader; out fontFile: IDWriteFontFile): HResult; stdcall;
    function CreateFontFace(fontFaceType: TDWRITE_FONT_FACE_TYPE; numberOfFiles: UINT32;
      fontFiles: PIDWriteFontFile;
        faceIndex: UINT32; fontFaceSimulationFlags: TDWRITE_FONT_SIMULATIONS; out fontFace: IDWriteFontFace): HResult; stdcall;
    function CreateRenderingParams(out renderingParams: IDWriteRenderingParams): HResult; stdcall;
    function CreateMonitorRenderingParams(monitor: HMONITOR; out renderingParams: IDWriteRenderingParams):
      HResult; stdcall;
    function CreateCustomRenderingParams(gamma: single; enhancedContrast: single; clearTypeLevel: single;
        pixelGeometry: TDWRITE_PIXEL_GEOMETRY; renderingMode: TDWRITE_RENDERING_MODE; out renderingParams: IDWriteRenderingParams): HResult;
        stdcall;
    function RegisterFontFileLoader(fontFileLoader: IDWriteFontFileLoader): HResult; stdcall;
    function UnregisterFontFileLoader(fontFileLoader: IDWriteFontFileLoader): HResult; stdcall;
    function CreateTextFormat(fontFamilyName: PWideChar; fontCollection: IDWriteFontCollection;
        fontWeight: TDWRITE_FONT_WEIGHT; fontStyle: TDWRITE_FONT_STYLE; fontStretch: TDWRITE_FONT_STRETCH;
        fontSize: single; localeName: PWideChar; out textFormat: IDWriteTextFormat): HResult; stdcall;
    function CreateTypography(out typography: IDWriteTypography): HResult; stdcall;
    function GetGdiInterop(out gdiInterop: IDWriteGdiInterop): HResult; stdcall;
    function CreateTextLayout(_string: PWideChar; stringLength: UINT32; textFormat: IDWriteTextFormat;
        maxWidth: single; maxHeight: single; out textLayout: IDWriteTextLayout): HResult; stdcall;
    function CreateGdiCompatibleTextLayout(_string: PWideChar; stringLength: UINT32;
      textFormat: IDWriteTextFormat;
        layoutWidth: single; layoutHeight: single; pixelsPerDip: single; transform: PDWRITE_MATRIX; useGdiNatural: longbool;
        out textLayout: IDWriteTextLayout): HResult; stdcall;
    function CreateEllipsisTrimmingSign(textFormat: IDWriteTextFormat; out trimmingSign: IDWriteInlineObject):
      HResult; stdcall;
    function CreateTextAnalyzer(out textAnalyzer: IDWriteTextAnalyzer): HResult; stdcall;
    function CreateNumberSubstitution(substitutionMethod: TDWRITE_NUMBER_SUBSTITUTION_METHOD;
      localeName: PWideChar;
        ignoreUserOverride: longbool; out numberSubstitution: IDWriteNumberSubstitution): HResult;
        stdcall;
    function CreateGlyphRunAnalysis(glyphRun: PDWRITE_GLYPH_RUN; pixelsPerDip: single;
      transform: PDWRITE_MATRIX;
        renderingMode: TDWRITE_RENDERING_MODE; measuringMode: TDWRITE_MEASURING_MODE; baselineOriginX: single;
        baselineOriginY: single; out glyphRunAnalysis: IDWriteGlyphRunAnalysis): HResult;
        stdcall;
  end;

  { IDWriteRenderingParams1 }

  IDWriteRenderingParams1 = interface(IDWriteRenderingParams)
    ['{94413CF4-A6FC-4248-8B50-6674348FCAD3}']
    function GetGrayscaleEnhancedContrast(): single; stdcall;
  end;

  { IDWriteFactory1 }

  IDWriteFactory1 = interface(IDWriteFactory)
    ['{30572F99-DAC6-41DB-A16E-0486307E606A}']
    function GetEudcFontCollection(out fontCollection: IDWriteFontCollection;
        checkForUpdates: boolean = False): HRESULT; stdcall;
    function CreateCustomRenderingParams(gamma: single; enhancedContrast: single;
        enhancedContrastGrayscale: single; clearTypeLevel: single;
        pixelGeometry: TDWRITE_PIXEL_GEOMETRY; renderingMode: TDWRITE_RENDERING_MODE;
        out renderingParams: IDWriteRenderingParams1): HRESULT; overload; stdcall;
  end;

  { TDWRITE_COLOR_GLYPH_RUN }

  TDWRITE_COLOR_GLYPH_RUN = record
    glyphRun: TDWRITE_GLYPH_RUN;
    glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION;
    baselineOriginX: single;
    baselineOriginY: single;
    runColor: TDWRITE_COLOR_F;
    paletteIndex: uint16;
  end;

  PDWRITE_COLOR_GLYPH_RUN = ^TDWRITE_COLOR_GLYPH_RUN;

  { IDWriteColorGlyphRunEnumerator }

  IDWriteColorGlyphRunEnumerator = interface(IUnknown)
    ['{D31FBE17-F157-41A2-8D24-CB779E0560E8}']
    function MoveNext(hasRun: Pboolean): HRESULT; stdcall;
    function GetCurrentRun(out colorGlyphRun: PDWRITE_COLOR_GLYPH_RUN): HRESULT; stdcall;
  end;

  { IDWriteRenderingParams2 }

  IDWriteRenderingParams2 = interface(IDWriteRenderingParams1)
    ['{F9D711C3-9777-40AE-87E8-3E5AF9BF0948}']
    function GetGridFitMode(): TDWRITE_GRID_FIT_MODE; stdcall;
  end;

  TDWRITE_TEXT_ANTIALIAS_MODE = (
    DWRITE_TEXT_ANTIALIAS_MODE_CLEARTYPE,
    DWRITE_TEXT_ANTIALIAS_MODE_GRAYSCALE
  );

  PDWRITE_TEXT_ANTIALIAS_MODE = ^TDWRITE_TEXT_ANTIALIAS_MODE;

  { IDWriteFactory2 }

  IDWriteFactory2 = interface(IDWriteFactory1)
    ['{0439FC60-CA44-4994-8DEE-3A9AF7B732EC}']
    function GetSystemFontFallback(out fontFallback: IDWriteFontFallback): HRESULT; stdcall;
    function CreateFontFallbackBuilder(out fontFallbackBuilder: IDWriteFontFallbackBuilder): HRESULT; stdcall;
    function TranslateColorGlyphRun(baselineOriginX: single; baselineOriginY: single;
        glyphRun: PDWRITE_GLYPH_RUN;
        glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION; measuringMode: TDWRITE_MEASURING_MODE;
        worldToDeviceTransform: PDWRITE_MATRIX; colorPaletteIndex: uint32;
        out colorLayers: IDWriteColorGlyphRunEnumerator): HRESULT; stdcall;
    function CreateCustomRenderingParams(gamma: single; enhancedContrast: single;
      grayscaleEnhancedContrast: single; clearTypeLevel: single;
        pixelGeometry: TDWRITE_PIXEL_GEOMETRY; renderingMode: TDWRITE_RENDERING_MODE; gridFitMode: TDWRITE_GRID_FIT_MODE;
        out renderingParams: IDWriteRenderingParams2): HRESULT; overload; stdcall;
    function CreateGlyphRunAnalysis(glyphRun: PDWRITE_GLYPH_RUN;
        transform: PDWRITE_MATRIX; renderingMode: TDWRITE_RENDERING_MODE; measuringMode: TDWRITE_MEASURING_MODE; gridFitMode: TDWRITE_GRID_FIT_MODE;
        antialiasMode: TDWRITE_TEXT_ANTIALIAS_MODE; baselineOriginX: single; baselineOriginY: single;
        out glyphRunAnalysis: IDWriteGlyphRunAnalysis): HRESULT; overload; stdcall;
  end;

  { IDWriteInlineObject }

  IDWriteInlineObject = interface(IUnknown)
    ['{8339FDE3-106F-47ab-8373-1C6295EB10B3}']
    function Draw(clientDrawingContext: Pointer; renderer: IDWriteTextRenderer; originX: single;
      originY: single;
        isSideways: longbool; isRightToLeft: longbool; clientDrawingEffect: IUnknown): HResult; stdcall;
    function GetMetrics(out metrics: TDWRITE_INLINE_OBJECT_METRICS): HResult; stdcall;
    function GetOverhangMetrics(out overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
    function GetBreakConditions(out breakConditionBefore: TDWRITE_BREAK_CONDITION;
        out breakConditionAfter: TDWRITE_BREAK_CONDITION): HResult; stdcall;
  end;

  { IDWritePixelSnapping }

  IDWritePixelSnapping = interface(IUnknown)
    ['{EAF3A2DA-ECF4-4D24-B644-B34F6842024B}']
    function IsPixelSnappingDisabled(clientDrawingContext: Pointer; out isDisabled: longbool):
      HResult; stdcall;
    function GetCurrentTransform(clientDrawingContext: Pointer; out transform: TDWRITE_MATRIX):
      HResult; stdcall;
    function GetPixelsPerDip(clientDrawingContext: Pointer; out pixelsPerDip: single): HResult; stdcall;
  end;

  { IDWriteTextRenderer }

  IDWriteTextRenderer = interface(IDWritePixelSnapping)
    ['{EF8A8135-5CC6-45FE-8825-C5A0724EB819}']
    function DrawGlyphRun(clientDrawingContext: Pointer; baselineOriginX: single; baselineOriginY: single;
        measuringMode: TDWRITE_MEASURING_MODE; glyphRun: PDWRITE_GLYPH_RUN; glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION;
        clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawUnderline(clientDrawingContext: Pointer; baselineOriginX: single; baselineOriginY: single;
        underline: PDWRITE_UNDERLINE; clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawStrikethrough(clientDrawingContext: Pointer; baselineOriginX: single;
      baselineOriginY: single;
        strikethrough: PDWRITE_STRIKETHROUGH; clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawInlineObject(clientDrawingContext: Pointer; originX: single; originY: single;
        inlineObject: IDWriteInlineObject; isSideways: longbool; isRightToLeft: longbool;
        clientDrawingEffect: IUnknown): HResult; stdcall;
  end;

  IWICBitmapSource = interface;

  WICInProcPointer = PByte;
  PWICInProcPointer = Pointer;

  TREFWICPixelFormatGUID = TGUID;
  PREFWICPixelFormatGUID = ^TREFWICPixelFormatGUID;

  TWICPixelFormatGUID = TGUID;
  PWICPixelFormatGUID = ^TWICPixelFormatGUID;

  TWICColor = UINT32;
  PWICColor = ^TWICColor;

  TWICColorArray = array of TWICColor;
  PWICColorArray = ^TWICColorArray;

  { TWICRect }

  TWICRect = record
    X: INT32;
    Y: INT32;
    Width: INT32;
    Height: INT32;
  end;

  PWICRect = ^TWICRect;

  { TWICBitmapPattern }

  TWICBitmapPattern = record
    Position: ULARGE_INTEGER;
    Length: ULONG;
    Pattern: PBYTE;
    Mask: PBYTE;
    EndOfStream: longbool;
  end;

  PWICBitmapPattern = ^TWICBitmapPattern;

  TWICBitmapInterpolationMode = (
    WICBitmapInterpolationModeNearestNeighbor = 0,
    WICBitmapInterpolationModeLinear = $1,
    WICBitmapInterpolationModeCubic = $2,
    WICBitmapInterpolationModeFant = $3,
    WICBITMAPINTERPOLATIONMODE_FORCE_DWORD = $7fffffff
  );

  TWICBitmapPaletteType = (
    WICBitmapPaletteTypeCustom = 0,
    WICBitmapPaletteTypeMedianCut = $1,
    WICBitmapPaletteTypeFixedBW = $2,
    WICBitmapPaletteTypeFixedHalftone8 = $3,
    WICBitmapPaletteTypeFixedHalftone27 = $4,
    WICBitmapPaletteTypeFixedHalftone64 = $5,
    WICBitmapPaletteTypeFixedHalftone125 = $6,
    WICBitmapPaletteTypeFixedHalftone216 = $7,
    WICBitmapPaletteTypeFixedWebPalette = WICBitmapPaletteTypeFixedHalftone216{%H-},
    WICBitmapPaletteTypeFixedHalftone252 = $8,
    WICBitmapPaletteTypeFixedHalftone256 = $9,
    WICBitmapPaletteTypeFixedGray4 = $a,
    WICBitmapPaletteTypeFixedGray16 = $b,
    WICBitmapPaletteTypeFixedGray256 = $c,
    WICBITMAPPALETTETYPE_FORCE_DWORD = $7fffffff
  );

  TWICBitmapDitherType = (
    WICBitmapDitherTypeNone = 0,
    WICBitmapDitherTypeSolid = 0{%H-},
    WICBitmapDitherTypeOrdered4x4 = $1,
    WICBitmapDitherTypeOrdered8x8 = $2,
    WICBitmapDitherTypeOrdered16x16 = $3,
    WICBitmapDitherTypeSpiral4x4 = $4,
    WICBitmapDitherTypeSpiral8x8 = $5,
    WICBitmapDitherTypeDualSpiral4x4 = $6,
    WICBitmapDitherTypeDualSpiral8x8 = $7,
    WICBitmapDitherTypeErrorDiffusion = $8,
    WICBITMAPDITHERTYPE_FORCE_DWORD = $7fffffff
  );

  TWICBitmapAlphaChannelOption = (
    WICBitmapUseAlpha = 0,
    WICBitmapUsePremultipliedAlpha = $1,
    WICBitmapIgnoreAlpha = $2,
    WICBITMAPALPHACHANNELOPTIONS_FORCE_DWORD = $7fffffff
  );

  TWICBitmapTransformOptions = (
    WICBitmapTransformRotate0 = 0,
    WICBitmapTransformRotate90 = $1,
    WICBitmapTransformRotate180 = $2,
    WICBitmapTransformRotate270 = $3,
    WICBitmapTransformFlipHorizontal = $8,
    WICBitmapTransformFlipVertical = $10,
    WICBITMAPTRANSFORMOPTIONS_FORCE_DWORD = $7fffffff
  );

  TWICBitmapLockFlags = (
    WICBitmapLockRead = $1,
    WICBitmapLockWrite = $2,
    WICBITMAPLOCKFLAGS_FORCE_DWORD = $7fffffff
  );

  TWICBitmapDecoderCapabilities = (
    WICBitmapDecoderCapabilitySameEncoder = $1,
    WICBitmapDecoderCapabilityCanDecodeAllImages = $2,
    WICBitmapDecoderCapabilityCanDecodeSomeImages = $4,
    WICBitmapDecoderCapabilityCanEnumerateMetadata = $8,
    WICBitmapDecoderCapabilityCanDecodeThumbnail = $10,
    WICBITMAPDECODERCAPABILITIES_FORCE_DWORD = $7fffffff
  );

  { TWICImageParameters }

  TWICImageParameters = record
    PixelFormat: TD2D1_PIXEL_FORMAT;
    DpiX: single;
    DpiY: single;
    Top: single;
    Left: single;
    PixelWidth: UINT32;
    PixelHeight: UINT32;
  end;

  PWICImageParameters = ^TWICImageParameters;

  { TWICBitmapPlaneDescription }

  TWICBitmapPlaneDescription = record
    Format: TWICPixelFormatGUID;
    Width: UINT;
    Height: UINT;
  end;

  PWICBitmapPlaneDescription = ^TWICBitmapPlaneDescription;

  { TWICBitmapPlane }

  TWICBitmapPlane = record
    Format: TWICPixelFormatGUID;
    pbBuffer: PBYTE;
    cbStride: UINT;
    cbBufferSize: UINT;
  end;

  PWICBitmapPlane = ^TWICBitmapPlane;

  TWICBitmapCreateCacheOption = (
    WICBitmapNoCache = 0,
    WICBitmapCacheOnDemand = $1,
    WICBitmapCacheOnLoad = $2,
    WICBITMAPCREATECACHEOPTION_FORCE_DWORD = $7fffffff
  );

  { IWICPalette }

  IWICPalette = interface(IUnknown)
    ['{00000040-a8f2-4877-ba0a-fd2b6645fb94}']
    function InitializePredefined(ePaletteType: TWICBitmapPaletteType; fAddTransparentColor: longbool):
      HResult; stdcall;
    function InitializeCustom(pColors: PWICColor; cCount: UINT): HResult; stdcall;
    function InitializeFromBitmap(pISurface: IWICBitmapSource; cCount: UINT; fAddTransparentColor: longbool):
      HResult; stdcall;
    function InitializeFromPalette(pIPalette: IWICPalette): HResult; stdcall;
    function GetType(out pePaletteType: TWICBitmapPaletteType): HResult; stdcall;
    function GetColorCount(out pcCount: UINT): HResult; stdcall;
    function GetColors(cCount: UINT; var pColors: PWICColor; out pcActualColors: UINT): HResult; stdcall;
    function IsBlackWhite(out pfIsBlackWhite: longbool): HResult; stdcall;
    function IsGrayscale(out pfIsGrayscale: longbool): HResult; stdcall;
    function HasAlpha(out pfHasAlpha: longbool): HResult; stdcall;
  end;

  { IWICBitmapSource }

  IWICBitmapSource = interface(IUnknown)
    ['{00000120-a8f2-4877-ba0a-fd2b6645fb94}']
    function GetSize(out puiWidth: UINT; out puiHeight: UINT): HResult; stdcall;
    function GetPixelFormat(out pPixelFormat: TWICPixelFormatGUID): HResult; stdcall;
    function GetResolution(out pDpiX: double; out pDpiY: double): HResult; stdcall;
    function CopyPalette(pIPalette: IWICPalette): HResult; stdcall;
    function CopyPixels(prc: PWICRect; cbStride: UINT; cbBufferSize: UINT; pbBuffer: PBYTE): HResult; stdcall;
  end;

  PIWICBitmapSource = ^IWICBitmapSource;

  { IWICBitmapScaler }

  IWICBitmapScaler = interface(IWICBitmapSource)
    ['{00000302-a8f2-4877-ba0a-fd2b6645fb94}']
    function Initialize(pISource: IWICBitmapSource; uiWidth: UINT; uiHeight: UINT;
        mode: TWICBitmapInterpolationMode): HResult; stdcall;
  end;

  { IWICBitmapClipper }

  IWICBitmapClipper = interface(IWICBitmapSource)
    ['{E4FBCF03-223D-4e81-9333-D635556DD1B5}']
    function Initialize(pISource: IWICBitmapSource; prc: PWICRect): HResult; stdcall;
  end;

  { IWICBitmapFlipRotator }

  IWICBitmapFlipRotator = interface(IWICBitmapSource)
    ['{5009834F-2D6A-41ce-9E1B-17C5AFF7A782}']
    function Initialize(pISource: IWICBitmapSource; options: TWICBitmapTransformOptions): HResult; stdcall;
  end;

  { IWICBitmapLock }

  IWICBitmapLock = interface(IUnknown)
    ['{00000123-a8f2-4877-ba0a-fd2b6645fb94}']
    function GetSize(out puiWidth: UINT; out puiHeight: UINT): HResult; stdcall;
    function GetStride(out pcbStride: UINT): HResult; stdcall;
    function GetDataPointer(out pcbBufferSize: UINT; out ppbData: PWICInProcPointer): HResult; stdcall;
    function GetPixelFormat(out pPixelFormat: TWICPixelFormatGUID): HResult; stdcall;
  end;

  { IWICBitmap }

  IWICBitmap = interface(IWICBitmapSource)
    ['{00000121-a8f2-4877-ba0a-fd2b6645fb94}']
    function Lock(prcLock: PWICRect; flags: DWORD; out ppILock: IWICBitmapLock): HResult; stdcall;
    function SetPalette(pIPalette: IWICPalette): HResult; stdcall;
    function SetResolution(dpiX: double; dpiY: double): HResult; stdcall;
  end;

  PIWICBitmap = ^IWICBitmap;

  TWICColorContextType = (
    WICColorContextUninitialized = 0,
    WICColorContextProfile = $1,
    WICColorContextExifColorSpace = $2
  );

  { IWICColorContext }

  IWICColorContext = interface(IUnknown)
    ['{3C613A02-34B2-44ea-9A7C-45AEA9C6FD6D}']
    function InitializeFromFilename(wzFilename: PWideChar): HResult; stdcall;
    function InitializeFromMemory(pbBuffer: PBYTE; cbBufferSize: UINT): HResult; stdcall;
    function InitializeFromExifColorSpace(Value: UINT): HResult; stdcall;
    function GetType(out pType: TWICColorContextType): HResult; stdcall;
    function GetProfileBytes(cbBuffer: UINT; var pbBuffer: PBYTE; out pcbActual: UINT): HResult; stdcall;
    function GetExifColorSpace(out pValue: UINT): HResult; stdcall;
  end;

  PIWICColorContext = ^IWICColorContext;

  { IWICMetadataQueryReader }

  IWICMetadataQueryReader = interface(IUnknown)
    ['{30989668-e1c9-4597-b395-458eedb808df}']
    function GetContainerFormat(out pguidContainerFormat: TGUID): HResult; stdcall;
    function GetLocation(cchMaxLength: UINT; var wzNamespace: PWideChar; out pcchActualLength: UINT):
      HResult; stdcall;
    function GetMetadataByName(wzName: PWideChar; var pvarValue: TPROPVARIANT): HResult; stdcall;
    function GetEnumerator(out ppIEnumString: IEnumString): HResult; stdcall;
  end;

  { IWICMetadataQueryWriter }

  IWICMetadataQueryWriter = interface(IWICMetadataQueryReader)
    ['{a721791a-0def-4d06-bd91-2118bf1db10b}']
    function SetMetadataByName(wzName: PWideChar; pvarValue: PPROPVARIANT): HResult; stdcall;
    function RemoveMetadataByName(wzName: PWideChar): HResult; stdcall;
  end;

  TWICDecodeOptions = (
    WICDecodeMetadataCacheOnDemand = 0,
    WICDecodeMetadataCacheOnLoad = $1,
    WICMETADATACACHEOPTION_FORCE_DWORD = $7fffffff
    );

  TWICBitmapEncoderCacheOption = (
    WICBitmapEncoderCacheInMemory = 0,
    WICBitmapEncoderCacheTempFile = $1,
    WICBitmapEncoderNoCache = $2,
    WICBITMAPENCODERCACHEOPTION_FORCE_DWORD = $7fffffff
  );

  TWICComponentType = (
    WICDecoder = $1,
    WICEncoder = $2,
    WICPixelFormatConverter = $4,
    WICMetadataReader = $8,
    WICMetadataWriter = $10,
    WICPixelFormat = $20,
    WICAllComponents = $3f,
    WICCOMPONENTTYPE_FORCE_DWORD = $7fffffff
  );

  { IWICStream }

  IWICStream = interface(IStream)
    ['{135ff860-22b7-4ddf-b0f6-218f4f299a43}']
    function InitializeFromIStream(pIStream: IStream): HResult; stdcall;
    function InitializeFromFilename(wzFileName: PWideChar; dwDesiredAccess: DWORD): HResult; stdcall;
    function InitializeFromMemory(pbBuffer: PWICInProcPointer; cbBufferSize: DWORD): HResult; stdcall;
    function InitializeFromIStreamRegion(pIStream: IStream; ulOffset: ULARGE_INTEGER;
      ulMaxSize: ULARGE_INTEGER): HResult; stdcall;
  end;

  IWICBitmapFrameEncode = interface;
  IWICBitmapEncoderInfo = interface;

  { IWICBitmapEncoder }

  IWICBitmapEncoder = interface(IUnknown)
    ['{00000103-a8f2-4877-ba0a-fd2b6645fb94}']
    function Initialize(pIStream: IStream; cacheOption: TWICBitmapEncoderCacheOption): HResult; stdcall;
    function GetContainerFormat(out pguidContainerFormat: TGUID): HResult; stdcall;
    function GetEncoderInfo(out ppIEncoderInfo: IWICBitmapEncoderInfo): HResult; stdcall;
    function SetColorContexts(cCount: UINT; ppIColorContext: PIWICColorContext): HResult; stdcall;
    function SetPalette(pIPalette: IWICPalette): HResult; stdcall;
    function SetThumbnail(pIThumbnail: IWICBitmapSource): HResult; stdcall;
    function SetPreview(pIPreview: IWICBitmapSource): HResult; stdcall;
    function CreateNewFrame(out ppIFrameEncode: IWICBitmapFrameEncode; var ppIEncoderOptions: IPropertyBag2):
      HResult; stdcall;
    function Commit(): HResult; stdcall;
    function GetMetadataQueryWriter(out ppIMetadataQueryWriter: IWICMetadataQueryWriter): HResult; stdcall;
  end;

  IWICBitmapFrameDecode = interface;
  IWICBitmapDecoderInfo = interface;

  { IWICBitmapDecoder }

  IWICBitmapDecoder = interface(IUnknown)
    ['{9edde9e7-8dee-47ea-99df-e6faf2ed44bf}']
    function QueryCapability(pIStream: IStream; out pdwCapability: DWORD): HResult; stdcall;
    function Initialize(pIStream: IStream; cacheOptions: TWICDecodeOptions): HResult; stdcall;
    function GetContainerFormat(out pguidContainerFormat: TGUID): HResult; stdcall;
    function GetDecoderInfo(out pIDecoderInfo: IWICBitmapDecoderInfo): HResult; stdcall;
    function CopyPalette(pIPalette: IWICPalette): HResult; stdcall;
    function GetMetadataQueryReader(out ppIMetadataQueryReader: IWICMetadataQueryReader): HResult; stdcall;
    function GetPreview(out ppIBitmapSource: IWICBitmapSource): HResult; stdcall;
    function GetColorContexts(cCount: UINT; var ppIColorContexts: PIWICColorContext; out pcActualCount: UINT):
      HResult; stdcall;
    function GetThumbnail(out ppIThumbnail: IWICBitmapSource): HResult; stdcall;
    function GetFrameCount(out pCount: UINT): HResult; stdcall;
    function GetFrame(index: UINT; out ppIBitmapFrame: IWICBitmapFrameDecode): HResult; stdcall;
  end;

  { IWICComponentInfo }

  IWICComponentInfo = interface(IUnknown)
    ['{23bc3f0a-698b-4357-886b-f24d50671334}']
    function GetComponentType(out pType: TWICComponentType): HResult; stdcall;
    function GetCLSID(out pclsid: TGUID): HResult; stdcall;
    function GetSigningStatus(out pStatus: DWORD): HResult; stdcall;
    function GetAuthor(cchAuthor: UINT; var wzAuthor: PWideChar; out pcchActual: UINT): HResult; stdcall;
    function GetVendorGUID(out pguidVendor: TGUID): HResult; stdcall;
    function GetVersion(cchVersion: UINT; var wzVersion: PWideChar; out pcchActual: UINT): HResult; stdcall;
    function GetSpecVersion(cchSpecVersion: UINT; var wzSpecVersion: PWideChar; out pcchActual: UINT):
      HResult; stdcall;
    function GetFriendlyName(cchFriendlyName: UINT; var wzFriendlyName: PWideChar; out pcchActual: UINT):
      HResult; stdcall;
  end;

  { IWICBitmapCodecInfo }

  IWICBitmapCodecInfo = interface(IWICComponentInfo)
    ['{e87a44c4-b76e-4c47-8b09-298eb12a2714}']
    function GetContainerFormat(out pguidContainerFormat: TGUID): HResult; stdcall;
    function GetPixelFormats(cFormats: UINT; var pguidPixelFormats: PGUID; out pcActual: UINT):
      HResult; stdcall;
    function GetColorManagementVersion(cchColorManagementVersion: UINT;
      var wzColorManagementVersion: PWideChar;
        out pcchActual: UINT): HResult; stdcall;
    function GetDeviceManufacturer(cchDeviceManufacturer: UINT; var wzDeviceManufacturer: PWideChar;
        out pcchActual: UINT): HResult; stdcall;
    function GetDeviceModels(cchDeviceModels: UINT; var wzDeviceModels: PWideChar; out pcchActual: UINT):
      HResult; stdcall;
    function GetMimeTypes(cchMimeTypes: UINT; var wzMimeTypes: PWideChar; out pcchActual: UINT):
      HResult; stdcall;
    function GetFileExtensions(cchFileExtensions: UINT; var wzFileExtensions: PWideChar;
      out pcchActual: UINT): HResult; stdcall;
    function DoesSupportAnimation(out pfSupportAnimation: longbool): HResult; stdcall;
    function DoesSupportChromakey(out pfSupportChromakey: longbool): HResult; stdcall;
    function DoesSupportLossless(out pfSupportLossless: longbool): HResult; stdcall;
    function DoesSupportMultiframe(out pfSupportMultiframe: longbool): HResult; stdcall;
    function MatchesMimeType(wzMimeType: PWideChar; out pfMatches: longbool): HResult; stdcall;
  end;

  { IWICBitmapEncoderInfo }

  IWICBitmapEncoderInfo = interface(IWICBitmapCodecInfo)
    ['{94c9b4ee-a09f-4f92-8a1e-4a9bce7e76fb}']
    function CreateInstance(out ppIBitmapEncoder: IWICBitmapEncoder): HResult; stdcall;
  end;

  { IWICBitmapDecoderInfo }

  IWICBitmapDecoderInfo = interface(IWICBitmapCodecInfo)
    ['{d8cd007f-d08f-4191-9bfc-236ea7f0e4b5}']
    function GetPatterns(cbSizePatterns: UINT; out pPatterns: PWICBitmapPattern; var pcPatterns: UINT;
        var pcbPatternsActual: UINT): HResult; stdcall;
    function MatchesPattern(pIStream: IStream; out pfMatches: longbool): HResult; stdcall;
    function CreateInstance(out ppIBitmapDecoder: IWICBitmapDecoder): HResult; stdcall;
  end;

  { IWICBitmapFrameEncode }

  IWICBitmapFrameEncode = interface(IUnknown)
    ['{00000105-a8f2-4877-ba0a-fd2b6645fb94}']
    function Initialize(pIEncoderOptions: IPropertyBag2): HResult; stdcall;
    function SetSize(uiWidth: UINT; uiHeight: UINT): HResult; stdcall;
    function SetResolution(dpiX: double; dpiY: double): HResult; stdcall;
    function SetPixelFormat(var pPixelFormat: TWICPixelFormatGUID): HResult; stdcall;
    function SetColorContexts(cCount: UINT; ppIColorContext: PIWICColorContext): HResult; stdcall;
    function SetPalette(pIPalette: IWICPalette): HResult; stdcall;
    function SetThumbnail(pIThumbnail: IWICBitmapSource): HResult; stdcall;
    function WritePixels(lineCount: UINT; cbStride: UINT; cbBufferSize: UINT; pbPixels: PBYTE):
      HResult; stdcall;
    function WriteSource(pIBitmapSource: IWICBitmapSource; prc: PWICRect): HResult; stdcall;
    function Commit(): HResult; stdcall;
    function GetMetadataQueryWriter(out ppIMetadataQueryWriter: IWICMetadataQueryWriter): HResult; stdcall;
    end;

  { IWICPlanarBitmapFrameEncode }

  IWICPlanarBitmapFrameEncode = interface(IUnknown)
    ['{f928b7b8-2221-40c1-b72e-7e82f1974d1a}']
    function WritePixels(lineCount: UINT; pPlanes: PWICBitmapPlane; cPlanes: UINT): HResult; stdcall;
    function WriteSource(ppPlanes: PIWICBitmapSource; cPlanes: UINT; prcSource: PWICRect): HResult; stdcall;
  end;

  { IWICBitmapFrameDecode }

  IWICBitmapFrameDecode = interface(IWICBitmapSource)
    ['{3b16811b-6a43-4ec9-a813-3d930c13b940}']
    function GetMetadataQueryReader(out ppIMetadataQueryReader: IWICMetadataQueryReader): HResult; stdcall;
    function GetColorContexts(cCount: UINT; var ppIColorContexts: PIWICColorContext; out pcActualCount: UINT):
      HResult; stdcall;
    function GetThumbnail(out ppIThumbnail: IWICBitmapSource): HResult; stdcall;
  end;

  IWICFormatConverter = interface;

  { IWICFormatConverterInfo }

  IWICFormatConverterInfo = interface(IWICComponentInfo)
    ['{9f34fb65-13f4-4f15-bc57-3726b5e53d9f}']
    function GetPixelFormats(cFormats: UINT; var pPixelFormatGUIDs: PWICPixelFormatGUID; out pcActual: UINT):
      HResult; stdcall;
    function CreateInstance(out ppIConverter: IWICFormatConverter): HResult; stdcall;
  end;

  { IWICFormatConverter }

  IWICFormatConverter = interface(IWICBitmapSource)
    ['{00000301-a8f2-4877-ba0a-fd2b6645fb94}']
    function Initialize(pISource: IWICBitmapSource; const dstFormat: TREFWICPixelFormatGUID;
      dither: TWICBitmapDitherType;
        pIPalette: IWICPalette; alphaThresholdPercent: double; paletteTranslate: TWICBitmapPaletteType): HResult; stdcall;
    function CanConvert(const srcPixelFormat: TREFWICPixelFormatGUID;
      const dstPixelFormat: TREFWICPixelFormatGUID;
        out pfCanConvert: longbool): HResult; stdcall;
  end;

  { IWICFastMetadataEncoder }

  IWICFastMetadataEncoder = interface(IUnknown)
    ['{b84e2c09-78c9-4ac4-8bd3-524ae1663a2f}']
    function Commit(): HResult; stdcall;
    function GetMetadataQueryWriter(out ppIMetadataQueryWriter: IWICMetadataQueryWriter): HResult; stdcall;
  end;

  { IWICColorTransform }

  IWICColorTransform = interface(IWICBitmapSource)
    ['{B66F034F-D0E2-40ab-B436-6DE39E321A94}']
    function Initialize(pIBitmapSource: IWICBitmapSource; pIContextSource: IWICColorContext;
        pIContextDest: IWICColorContext; const pixelFmtDest: TREFWICPixelFormatGUID): HResult; stdcall;
  end;

  { IWICImagingFactory }

  IWICImagingFactory = interface(IUnknown)
    ['{ec5ec8a9-c395-4314-9c77-54d7a935ff70}']
    function CreateDecoderFromFilename(wzFilename: PWideChar; pguidVendor: PGUID;
        dwDesiredAccess: DWORD; metadataOptions: TWICDecodeOptions; out ppIDecoder: IWICBitmapDecoder): HResult; stdcall;
    function CreateDecoderFromStream(pIStream: IStream; pguidVendor: PGUID;
      metadataOptions: TWICDecodeOptions;
        out ppIDecoder: IWICBitmapDecoder): HResult; stdcall;
    function CreateDecoderFromFileHandle(hFile: Pointer; pguidVendor: PGUID;
      metadataOptions: TWICDecodeOptions;
        out ppIDecoder: IWICBitmapDecoder): HResult; stdcall;
    function CreateComponentInfo(clsidComponent: TGUID; out ppIInfo: IWICComponentInfo): HResult; stdcall;
    function CreateDecoder(const guidContainerFormat: TGUID; pguidVendor: PGUID;
      out ppIDecoder: IWICBitmapDecoder): HResult; stdcall;
    function CreateEncoder(const guidContainerFormat: TGUID; pguidVendor: PGUID;
      out ppIEncoder: IWICBitmapEncoder): HResult; stdcall;
    function CreatePalette(out ppIPalette: IWICPalette): HResult; stdcall;
    function CreateFormatConverter(out ppIFormatConverter: IWICFormatConverter): HResult; stdcall;
    function CreateBitmapScaler(out ppIBitmapScaler: IWICBitmapScaler): HResult; stdcall;
    function CreateBitmapClipper(out ppIBitmapClipper: IWICBitmapClipper): HResult; stdcall;
    function CreateBitmapFlipRotator(out ppIBitmapFlipRotator: IWICBitmapFlipRotator): HResult; stdcall;
    function CreateStream(out ppIWICStream: IWICStream): HResult; stdcall;
    function CreateColorContext(out ppIWICColorContext: IWICColorContext): HResult; stdcall;
    function CreateColorTransformer(out ppIWICColorTransform: IWICColorTransform): HResult; stdcall;
    function CreateBitmap(uiWidth: UINT; uiHeight: UINT;
        const pixelFormat: TREFWICPixelFormatGUID; option: TWICBitmapCreateCacheOption; out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateBitmapFromSource(pIBitmapSource: IWICBitmapSource; option: TWICBitmapCreateCacheOption;
        out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateBitmapFromSourceRect(pIBitmapSource: IWICBitmapSource; x: UINT; y: UINT; Width: UINT;
        Height: UINT; out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateBitmapFromMemory(uiWidth: UINT; uiHeight: UINT; const pixelFormat: TREFWICPixelFormatGUID;
        cbStride: UINT; cbBufferSize: UINT; pbBuffer: PBYTE; out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateBitmapFromHBITMAP(hBitmap: HBITMAP; hPalette: HPALETTE;
      options: TWICBitmapAlphaChannelOption;
        out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateBitmapFromHICON(hIcon: HICON; out ppIBitmap: IWICBitmap): HResult; stdcall;
    function CreateComponentEnumerator(componentTypes: DWORD; options: DWORD;
      out ppIEnumUnknown: IEnumUnknown): HResult; stdcall;
    function CreateFastMetadataEncoderFromDecoder(pIDecoder: IWICBitmapDecoder;
        out ppIFastEncoder: IWICFastMetadataEncoder): HResult; stdcall;
    function CreateFastMetadataEncoderFromFrameDecode(pIFrameDecoder: IWICBitmapFrameDecode;
        out ppIFastEncoder: IWICFastMetadataEncoder): HResult; stdcall;
    function CreateQueryWriter(guidMetadataFormat: TGUID; pguidVendor: PGUID;
        out ppIQueryWriter: IWICMetadataQueryWriter): HResult; stdcall;
    function CreateQueryWriterFromReader(pIQueryReader: IWICMetadataQueryReader; pguidVendor: PGUID;
        out ppIQueryWriter: IWICMetadataQueryWriter): HResult; stdcall;
  end;

  TD2D1_TAG = UINT64;
  PD2D1_TAG = ^TD2D1_TAG;

  TD2D1_GAMMA = (
    D2D1_GAMMA_2_2 = 0,
    D2D1_GAMMA_1_0 = 1,
    D2D1_GAMMA_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_OPACITY_MASK_CONTENT = (
    D2D1_OPACITY_MASK_CONTENT_GRAPHICS = 0,
    D2D1_OPACITY_MASK_CONTENT_TEXT_NATURAL = 1,
    D2D1_OPACITY_MASK_CONTENT_TEXT_GDI_COMPATIBLE = 2,
    D2D1_OPACITY_MASK_CONTENT_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_EXTEND_MODE = (
    D2D1_EXTEND_MODE_CLAMP = 0,
    D2D1_EXTEND_MODE_WRAP = 1,
    D2D1_EXTEND_MODE_MIRROR = 2,
    D2D1_EXTEND_MODE_FORCE_DWORD = $FFFFFFFF
  );

  PD2D1_EXTEND_MODE = ^TD2D1_EXTEND_MODE;

  TD2D1_ANTIALIAS_MODE = (
    D2D1_ANTIALIAS_MODE_PER_PRIMITIVE = 0,
    D2D1_ANTIALIAS_MODE_ALIASED = 1,
    D2D1_ANTIALIAS_MODE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_TEXT_ANTIALIAS_MODE = (
    D2D1_TEXT_ANTIALIAS_MODE_DEFAULT = 0,
    D2D1_TEXT_ANTIALIAS_MODE_CLEARTYPE = 1,
    D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE = 2,
    D2D1_TEXT_ANTIALIAS_MODE_ALIASED = 3,
    D2D1_TEXT_ANTIALIAS_MODE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_BITMAP_INTERPOLATION_MODE = (
    D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR = D2D1_INTERPOLATION_MODE_DEFINITION_NEAREST_NEIGHBOR,
    D2D1_BITMAP_INTERPOLATION_MODE_LINEAR = D2D1_INTERPOLATION_MODE_DEFINITION_LINEAR,
    D2D1_BITMAP_INTERPOLATION_MODE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_DRAW_TEXT_OPTIONS = (
    D2D1_DRAW_TEXT_OPTIONS_NONE = $00000000,
    D2D1_DRAW_TEXT_OPTIONS_NO_SNAP = $00000001,
    D2D1_DRAW_TEXT_OPTIONS_CLIP = $00000002,
    D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT = $00000004,
    D2D1_DRAW_TEXT_OPTIONS_DISABLE_COLOR_BITMAP_SNAPPING = $00000008,
    D2D1_DRAW_TEXT_OPTIONS_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_PRIMITIVE_BLEND = (
    D2D1_PRIMITIVE_BLEND_SOURCE_OVER = 0,
    D2D1_PRIMITIVE_BLEND_COPY = 1,
    D2D1_PRIMITIVE_BLEND_MIN = 2,
    D2D1_PRIMITIVE_BLEND_ADD = 3,
    D2D1_PRIMITIVE_BLEND_MAX = 4,
    D2D1_PRIMITIVE_BLEND_FORCE_DWORD = $ffffffff
  );

  TD2D1_UNIT_MODE = (
    D2D1_UNIT_MODE_DIPS = 0,
    D2D1_UNIT_MODE_PIXELS = 1,
    D2D1_UNIT_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_COMPOSITE_MODE = (
    D2D1_COMPOSITE_MODE_SOURCE_OVER = 0,
    D2D1_COMPOSITE_MODE_DESTINATION_OVER = 1,
    D2D1_COMPOSITE_MODE_SOURCE_IN = 2,
    D2D1_COMPOSITE_MODE_DESTINATION_IN = 3,
    D2D1_COMPOSITE_MODE_SOURCE_OUT = 4,
    D2D1_COMPOSITE_MODE_DESTINATION_OUT = 5,
    D2D1_COMPOSITE_MODE_SOURCE_ATOP = 6,
    D2D1_COMPOSITE_MODE_DESTINATION_ATOP = 7,
    D2D1_COMPOSITE_MODE_XOR = 8,
    D2D1_COMPOSITE_MODE_PLUS = 9,
    D2D1_COMPOSITE_MODE_SOURCE_COPY = 10,
    D2D1_COMPOSITE_MODE_BOUNDED_SOURCE_COPY = 11,
    D2D1_COMPOSITE_MODE_MASK_INVERT = 12,
    D2D1_COMPOSITE_MODE_FORCE_DWORD = $ffffffff
  );

  { TD2D1_BITMAP_PROPERTIES }

  TD2D1_BITMAP_PROPERTIES = record
    pixelFormat: TD2D1_PIXEL_FORMAT;
    dpiX: single;
    dpiY: single;
  end;

  PD2D1_BITMAP_PROPERTIES = ^TD2D1_BITMAP_PROPERTIES;

  { TD2D1_GRADIENT_STOP }

  TD2D1_GRADIENT_STOP = record
    position: single;
    color: TD2D1_COLOR_F;
  end;

  PD2D1_GRADIENT_STOP = ^TD2D1_GRADIENT_STOP;

  { TD2D1_BRUSH_PROPERTIES }

  TD2D1_BRUSH_PROPERTIES = record
    opacity: single;
    transform: TD2D1_MATRIX_3X2_F;
  end;

  PD2D1_BRUSH_PROPERTIES = ^TD2D1_BRUSH_PROPERTIES;

  { TD2D1_BITMAP_BRUSH_PROPERTIES }

  TD2D1_BITMAP_BRUSH_PROPERTIES = record
    extendModeX: TD2D1_EXTEND_MODE;
    extendModeY: TD2D1_EXTEND_MODE;
    interpolationMode: TD2D1_BITMAP_INTERPOLATION_MODE;
  end;

  PD2D1_BITMAP_BRUSH_PROPERTIES = ^TD2D1_BITMAP_BRUSH_PROPERTIES;

  { TD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES }

  TD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES = record
    startPoint: TD2D1_POINT_2F;
    endPoint: TD2D1_POINT_2F;
  end;

  PD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES = ^TD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES;

  { TD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES }

  TD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES = record
    center: TD2D1_POINT_2F;
    gradientOriginOffset: TD2D1_POINT_2F;
    radiusX: single;
    radiusY: single;
  end;

  PD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES = ^TD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES;

  TD2D1_ARC_SIZE = (
    D2D1_ARC_SIZE_SMALL = 0,
    D2D1_ARC_SIZE_LARGE = 1,
    D2D1_ARC_SIZE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_CAP_STYLE = (
    D2D1_CAP_STYLE_FLAT = 0,
    D2D1_CAP_STYLE_SQUARE = 1,
    D2D1_CAP_STYLE_ROUND = 2,
    D2D1_CAP_STYLE_TRIANGLE = 3,
    D2D1_CAP_STYLE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_DASH_STYLE = (
    D2D1_DASH_STYLE_SOLID = 0,
    D2D1_DASH_STYLE_DASH = 1,
    D2D1_DASH_STYLE_DOT = 2,
    D2D1_DASH_STYLE_DASH_DOT = 3,
    D2D1_DASH_STYLE_DASH_DOT_DOT = 4,
    D2D1_DASH_STYLE_CUSTOM = 5,
    D2D1_DASH_STYLE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_LINE_JOIN = (
    D2D1_LINE_JOIN_MITER = 0,
    D2D1_LINE_JOIN_BEVEL = 1,
    D2D1_LINE_JOIN_ROUND = 2,
    D2D1_LINE_JOIN_MITER_OR_BEVEL = 3,
    D2D1_LINE_JOIN_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_COMBINE_MODE = (
    D2D1_COMBINE_MODE_UNION = 0,
    D2D1_COMBINE_MODE_INTERSECT = 1,
    D2D1_COMBINE_MODE_XOR = 2,
    D2D1_COMBINE_MODE_EXCLUDE = 3,
    D2D1_COMBINE_MODE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_GEOMETRY_RELATION = (
    D2D1_GEOMETRY_RELATION_UNKNOWN = 0,
    D2D1_GEOMETRY_RELATION_DISJOINT = 1,
    D2D1_GEOMETRY_RELATION_IS_CONTAINED = 2,
    D2D1_GEOMETRY_RELATION_CONTAINS = 3,
    D2D1_GEOMETRY_RELATION_OVERLAP = 4,
    D2D1_GEOMETRY_RELATION_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_GEOMETRY_SIMPLIFICATION_OPTION = (
    D2D1_GEOMETRY_SIMPLIFICATION_OPTION_CUBICS_AND_LINES = 0,
    D2D1_GEOMETRY_SIMPLIFICATION_OPTION_LINES = 1,
    D2D1_GEOMETRY_SIMPLIFICATION_OPTION_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_FIGURE_BEGIN = (
    D2D1_FIGURE_BEGIN_FILLED = 0,
    D2D1_FIGURE_BEGIN_HOLLOW = 1,
    D2D1_FIGURE_BEGIN_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_FIGURE_END = (
    D2D1_FIGURE_END_OPEN = 0,
    D2D1_FIGURE_END_CLOSED = 1,
    D2D1_FIGURE_END_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_BEZIER_SEGMENT }

  TD2D1_BEZIER_SEGMENT = record
    point1: TD2D1_POINT_2F;
    point2: TD2D1_POINT_2F;
    point3: TD2D1_POINT_2F;
  end;

  PD2D1_BEZIER_SEGMENT = ^TD2D1_BEZIER_SEGMENT;

  { TD2D1_TRIANGLE }

  TD2D1_TRIANGLE = record
    point1: TD2D1_POINT_2F;
    point2: TD2D1_POINT_2F;
    point3: TD2D1_POINT_2F;
  end;

  PD2D1_TRIANGLE = ^TD2D1_TRIANGLE;

  TD2D1_PATH_SEGMENT = (
    D2D1_PATH_SEGMENT_NONE = $00000000,
    D2D1_PATH_SEGMENT_FORCE_UNSTROKED = $00000001,
    D2D1_PATH_SEGMENT_FORCE_ROUND_LINE_JOIN = $00000002,
    D2D1_PATH_SEGMENT_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_SWEEP_DIRECTION = (
    D2D1_SWEEP_DIRECTION_COUNTER_CLOCKWISE = 0,
    D2D1_SWEEP_DIRECTION_CLOCKWISE = 1,
    D2D1_SWEEP_DIRECTION_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_FILL_MODE = (
    D2D1_FILL_MODE_ALTERNATE = 0,
    D2D1_FILL_MODE_WINDING = 1,
    D2D1_FILL_MODE_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_ARC_SEGMENT }

  TD2D1_ARC_SEGMENT = record
    point: TD2D1_POINT_2F;
    size: TD2D1_SIZE_F;
    rotationAngle: single;
    sweepDirection: TD2D1_SWEEP_DIRECTION;
    arcSize: TD2D1_ARC_SIZE;
  end;

  PD2D1_ARC_SEGMENT = ^TD2D1_ARC_SEGMENT;

  { TD2D1_QUADRATIC_BEZIER_SEGMENT }

  TD2D1_QUADRATIC_BEZIER_SEGMENT = record
    point1: TD2D1_POINT_2F;
    point2: TD2D1_POINT_2F;
  end;

  PD2D1_QUADRATIC_BEZIER_SEGMENT = ^TD2D1_QUADRATIC_BEZIER_SEGMENT;

  { TD2D1_ELLIPSE }

  TD2D1_ELLIPSE = record
    point: TD2D1_POINT_2F;
    radiusX: single;
    radiusY: single;
  end;

  PD2D1_ELLIPSE = ^TD2D1_ELLIPSE;

  { TD2D1_ROUNDED_RECT }

  TD2D1_ROUNDED_RECT = record
    rect: TD2D1_RECT_F;
    radiusX: single;
    radiusY: single;
  end;

  PD2D1_ROUNDED_RECT = ^TD2D1_ROUNDED_RECT;

  { TD2D1_STROKE_STYLE_PROPERTIES }

  TD2D1_STROKE_STYLE_PROPERTIES = record
    startCap: TD2D1_CAP_STYLE;
    endCap: TD2D1_CAP_STYLE;
    dashCap: TD2D1_CAP_STYLE;
    lineJoin: TD2D1_LINE_JOIN;
    miterLimit: single;
    dashStyle: TD2D1_DASH_STYLE;
    dashOffset: single;
  end;

  TD2D1_BORDER_MODE = (
    D2D1_BORDER_MODE_SOFT = 0,
    D2D1_BORDER_MODE_HARD = 1,
    D2D1_BORDER_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_CHANNEL_SELECTOR = (
    D2D1_CHANNEL_SELECTOR_R = 0,
    D2D1_CHANNEL_SELECTOR_G = 1,
    D2D1_CHANNEL_SELECTOR_B = 2,
    D2D1_CHANNEL_SELECTOR_A = 3,
    D2D1_CHANNEL_SELECTOR_FORCE_DWORD = $ffffffff
  );

  TD2D1_BITMAPSOURCE_ORIENTATION = (
    D2D1_BITMAPSOURCE_ORIENTATION_DEFAULT = 1,
    D2D1_BITMAPSOURCE_ORIENTATION_FLIP_HORIZONTAL = 2,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE180 = 3,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE180_FLIP_HORIZONTAL = 4,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE270_FLIP_HORIZONTAL = 5,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE90 = 6,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE90_FLIP_HORIZONTAL = 7,
    D2D1_BITMAPSOURCE_ORIENTATION_ROTATE_CLOCKWISE270 = 8,
    D2D1_BITMAPSOURCE_ORIENTATION_FORCE_DWORD = $ffffffff
  );

  TD2D1_GAUSSIANBLUR_PROP = (
    D2D1_GAUSSIANBLUR_PROP_STANDARD_DEVIATION = 0,
    D2D1_GAUSSIANBLUR_PROP_OPTIMIZATION = 1,
    D2D1_GAUSSIANBLUR_PROP_BORDER_MODE = 2,
    D2D1_GAUSSIANBLUR_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_GAUSSIANBLUR_OPTIMIZATION = (
    D2D1_GAUSSIANBLUR_OPTIMIZATION_SPEED = 0,
    D2D1_GAUSSIANBLUR_OPTIMIZATION_BALANCED = 1,
    D2D1_GAUSSIANBLUR_OPTIMIZATION_QUALITY = 2,
    D2D1_GAUSSIANBLUR_OPTIMIZATION_FORCE_DWORD = $ffffffff
  );

  TD2D1_DIRECTIONALBLUR_PROP = (
    D2D1_DIRECTIONALBLUR_PROP_STANDARD_DEVIATION = 0,
    D2D1_DIRECTIONALBLUR_PROP_ANGLE = 1,
    D2D1_DIRECTIONALBLUR_PROP_OPTIMIZATION = 2,
    D2D1_DIRECTIONALBLUR_PROP_BORDER_MODE = 3,
    D2D1_DIRECTIONALBLUR_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DIRECTIONALBLUR_OPTIMIZATION = (
    D2D1_DIRECTIONALBLUR_OPTIMIZATION_SPEED = 0,
    D2D1_DIRECTIONALBLUR_OPTIMIZATION_BALANCED = 1,
    D2D1_DIRECTIONALBLUR_OPTIMIZATION_QUALITY = 2,
    D2D1_DIRECTIONALBLUR_OPTIMIZATION_FORCE_DWORD = $ffffffff
  );

  TD2D1_SHADOW_PROP = (
    D2D1_SHADOW_PROP_BLUR_STANDARD_DEVIATION = 0,
    D2D1_SHADOW_PROP_COLOR = 1,
    D2D1_SHADOW_PROP_OPTIMIZATION = 2,
    D2D1_SHADOW_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_SHADOW_OPTIMIZATION = (
    D2D1_SHADOW_OPTIMIZATION_SPEED = 0,
    D2D1_SHADOW_OPTIMIZATION_BALANCED = 1,
    D2D1_SHADOW_OPTIMIZATION_QUALITY = 2,
    D2D1_SHADOW_OPTIMIZATION_FORCE_DWORD = $ffffffff
  );

  TD2D1_BLEND_PROP = (
    D2D1_BLEND_PROP_MODE = 0,
    D2D1_BLEND_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_BLEND_MODE = (
    D2D1_BLEND_MODE_MULTIPLY = 0,
    D2D1_BLEND_MODE_SCREEN = 1,
    D2D1_BLEND_MODE_DARKEN = 2,
    D2D1_BLEND_MODE_LIGHTEN = 3,
    D2D1_BLEND_MODE_DISSOLVE = 4,
    D2D1_BLEND_MODE_COLOR_BURN = 5,
    D2D1_BLEND_MODE_LINEAR_BURN = 6,
    D2D1_BLEND_MODE_DARKER_COLOR = 7,
    D2D1_BLEND_MODE_LIGHTER_COLOR = 8,
    D2D1_BLEND_MODE_COLOR_DODGE = 9,
    D2D1_BLEND_MODE_LINEAR_DODGE = 10,
    D2D1_BLEND_MODE_OVERLAY = 11,
    D2D1_BLEND_MODE_SOFT_LIGHT = 12,
    D2D1_BLEND_MODE_HARD_LIGHT = 13,
    D2D1_BLEND_MODE_VIVID_LIGHT = 14,
    D2D1_BLEND_MODE_LINEAR_LIGHT = 15,
    D2D1_BLEND_MODE_PIN_LIGHT = 16,
    D2D1_BLEND_MODE_HARD_MIX = 17,
    D2D1_BLEND_MODE_DIFFERENCE = 18,
    D2D1_BLEND_MODE_EXCLUSION = 19,
    D2D1_BLEND_MODE_HUE = 20,
    D2D1_BLEND_MODE_SATURATION = 21,
    D2D1_BLEND_MODE_COLOR = 22,
    D2D1_BLEND_MODE_LUMINOSITY = 23,
    D2D1_BLEND_MODE_SUBTRACT = 24,
    D2D1_BLEND_MODE_DIVISION = 25,
    D2D1_BLEND_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_SATURATION_PROP = (
    D2D1_SATURATION_PROP_SATURATION = 0,
    D2D1_SATURATION_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_HUEROTATION_PROP = (
    D2D1_HUEROTATION_PROP_ANGLE = 0,
    D2D1_HUEROTATION_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMATRIX_PROP = (
    D2D1_COLORMATRIX_PROP_COLOR_MATRIX = 0,
    D2D1_COLORMATRIX_PROP_ALPHA_MODE = 1,
    D2D1_COLORMATRIX_PROP_CLAMP_OUTPUT = 2,
    D2D1_COLORMATRIX_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMATRIX_ALPHA_MODE = (
    D2D1_COLORMATRIX_ALPHA_MODE_PREMULTIPLIED = 1,
    D2D1_COLORMATRIX_ALPHA_MODE_STRAIGHT = 2,
    D2D1_COLORMATRIX_ALPHA_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_BITMAPSOURCE_PROP = (
    D2D1_BITMAPSOURCE_PROP_WIC_BITMAP_SOURCE = 0,
    D2D1_BITMAPSOURCE_PROP_SCALE = 1,
    D2D1_BITMAPSOURCE_PROP_INTERPOLATION_MODE = 2,
    D2D1_BITMAPSOURCE_PROP_ENABLE_DPI_CORRECTION = 3,
    D2D1_BITMAPSOURCE_PROP_ALPHA_MODE = 4,
    D2D1_BITMAPSOURCE_PROP_ORIENTATION = 5,
    D2D1_BITMAPSOURCE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_BITMAPSOURCE_INTERPOLATION_MODE = (
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_LINEAR = 1,
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_CUBIC = 2,
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_FANT = 6,
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_MIPMAP_LINEAR = 7,
    D2D1_BITMAPSOURCE_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_BITMAPSOURCE_ALPHA_MODE = (
    D2D1_BITMAPSOURCE_ALPHA_MODE_PREMULTIPLIED = 1,
    D2D1_BITMAPSOURCE_ALPHA_MODE_STRAIGHT = 2,
    D2D1_BITMAPSOURCE_ALPHA_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_COMPOSITE_PROP = (
    D2D1_COMPOSITE_PROP_MODE = 0,
    D2D1_COMPOSITE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_3DTRANSFORM_PROP = (
    D2D1_3DTRANSFORM_PROP_INTERPOLATION_MODE = 0,
    D2D1_3DTRANSFORM_PROP_BORDER_MODE = 1,
    D2D1_3DTRANSFORM_PROP_TRANSFORM_MATRIX = 2,
    D2D1_3DTRANSFORM_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_3DTRANSFORM_INTERPOLATION_MODE = (
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_LINEAR = 1,
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_CUBIC = 2,
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = 3,
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_ANISOTROPIC = 4,
      D2D1_3DTRANSFORM_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_3DPERSPECTIVETRANSFORM_PROP = (
    D2D1_3DPERSPECTIVETRANSFORM_PROP_INTERPOLATION_MODE = 0,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_BORDER_MODE = 1,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_DEPTH = 2,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_PERSPECTIVE_ORIGIN = 3,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_LOCAL_OFFSET = 4,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_GLOBAL_OFFSET = 5,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_ROTATION_ORIGIN = 6,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_ROTATION = 7,
    D2D1_3DPERSPECTIVETRANSFORM_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE = (
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_LINEAR = 1,
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_CUBIC = 2,
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_ANISOTROPIC = 4,
    D2D1_3DPERSPECTIVETRANSFORM_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_2DAFFINETRANSFORM_PROP = (
    D2D1_2DAFFINETRANSFORM_PROP_INTERPOLATION_MODE = 0,
    D2D1_2DAFFINETRANSFORM_PROP_BORDER_MODE = 1,
    D2D1_2DAFFINETRANSFORM_PROP_TRANSFORM_MATRIX = 2,
    D2D1_2DAFFINETRANSFORM_PROP_SHARPNESS = 3,
    D2D1_2DAFFINETRANSFORM_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE = (
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_LINEAR = 1,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_CUBIC = 2,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_ANISOTROPIC = 4,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_DPICOMPENSATION_PROP = (
    D2D1_DPICOMPENSATION_PROP_INTERPOLATION_MODE = 0,
    D2D1_DPICOMPENSATION_PROP_BORDER_MODE = 1,
    D2D1_DPICOMPENSATION_PROP_INPUT_DPI = 2,
    D2D1_DPICOMPENSATION_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DPICOMPENSATION_INTERPOLATION_MODE = (
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_LINEAR = 1,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_CUBIC = 2,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_ANISOTROPIC = 4,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_DPICOMPENSATION_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_SCALE_PROP = (
    D2D1_SCALE_PROP_SCALE = 0,
    D2D1_SCALE_PROP_CENTER_POINT = 1,
    D2D1_SCALE_PROP_INTERPOLATION_MODE = 2,
    D2D1_SCALE_PROP_BORDER_MODE = 3,
    D2D1_SCALE_PROP_SHARPNESS = 4,
    D2D1_SCALE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_SCALE_INTERPOLATION_MODE = (
    D2D1_SCALE_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_SCALE_INTERPOLATION_MODE_LINEAR = 1,
    D2D1_SCALE_INTERPOLATION_MODE_CUBIC = 2,
    D2D1_SCALE_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_SCALE_INTERPOLATION_MODE_ANISOTROPIC = 4,
    D2D1_SCALE_INTERPOLATION_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_SCALE_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_TURBULENCE_PROP = (
    D2D1_TURBULENCE_PROP_OFFSET = 0,
    D2D1_TURBULENCE_PROP_SIZE = 1,
    D2D1_TURBULENCE_PROP_BASE_FREQUENCY = 2,
    D2D1_TURBULENCE_PROP_NUM_OCTAVES = 3,
    D2D1_TURBULENCE_PROP_SEED = 4,
    D2D1_TURBULENCE_PROP_NOISE = 5,
    D2D1_TURBULENCE_PROP_STITCHABLE = 6,
    D2D1_TURBULENCE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_TURBULENCE_NOISE = (
    D2D1_TURBULENCE_NOISE_FRACTAL_SUM = 0,
    D2D1_TURBULENCE_NOISE_TURBULENCE = 1,
    D2D1_TURBULENCE_NOISE_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISPLACEMENTMAP_PROP = (
    D2D1_DISPLACEMENTMAP_PROP_SCALE = 0,
    D2D1_DISPLACEMENTMAP_PROP_X_CHANNEL_SELECT = 1,
    D2D1_DISPLACEMENTMAP_PROP_Y_CHANNEL_SELECT = 2,
    D2D1_DISPLACEMENTMAP_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMANAGEMENT_PROP = (
    D2D1_COLORMANAGEMENT_PROP_SOURCE_COLOR_CONTEXT = 0,
    D2D1_COLORMANAGEMENT_PROP_SOURCE_RENDERING_INTENT = 1,
    D2D1_COLORMANAGEMENT_PROP_DESTINATION_COLOR_CONTEXT = 2,
    D2D1_COLORMANAGEMENT_PROP_DESTINATION_RENDERING_INTENT = 3,
    D2D1_COLORMANAGEMENT_PROP_ALPHA_MODE = 4,
    D2D1_COLORMANAGEMENT_PROP_QUALITY = 5,
    D2D1_COLORMANAGEMENT_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMANAGEMENT_ALPHA_MODE = (
    D2D1_COLORMANAGEMENT_ALPHA_MODE_PREMULTIPLIED = 1,
    D2D1_COLORMANAGEMENT_ALPHA_MODE_STRAIGHT = 2,
    D2D1_COLORMANAGEMENT_ALPHA_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMANAGEMENT_QUALITY = (
    D2D1_COLORMANAGEMENT_QUALITY_PROOF = 0,
    D2D1_COLORMANAGEMENT_QUALITY_NORMAL = 1,
    D2D1_COLORMANAGEMENT_QUALITY_BEST = 2,
    D2D1_COLORMANAGEMENT_QUALITY_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLORMANAGEMENT_RENDERING_INTENT = (
    D2D1_COLORMANAGEMENT_RENDERING_INTENT_PERCEPTUAL = 0,
    D2D1_COLORMANAGEMENT_RENDERING_INTENT_RELATIVE_COLORIMETRIC = 1,
    D2D1_COLORMANAGEMENT_RENDERING_INTENT_SATURATION = 2,
    D2D1_COLORMANAGEMENT_RENDERING_INTENT_ABSOLUTE_COLORIMETRIC = 3,
    D2D1_COLORMANAGEMENT_RENDERING_INTENT_FORCE_DWORD = $ffffffff
  );

  TD2D1_HISTOGRAM_PROP = (
    D2D1_HISTOGRAM_PROP_NUM_BINS = 0,
    D2D1_HISTOGRAM_PROP_CHANNEL_SELECT = 1,
    D2D1_HISTOGRAM_PROP_HISTOGRAM_OUTPUT = 2,
    D2D1_HISTOGRAM_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_POINTSPECULAR_PROP = (
    D2D1_POINTSPECULAR_PROP_LIGHT_POSITION = 0,
    D2D1_POINTSPECULAR_PROP_SPECULAR_EXPONENT = 1,
    D2D1_POINTSPECULAR_PROP_SPECULAR_CONSTANT = 2,
    D2D1_POINTSPECULAR_PROP_SURFACE_SCALE = 3,
    D2D1_POINTSPECULAR_PROP_COLOR = 4,
    D2D1_POINTSPECULAR_PROP_KERNEL_UNIT_LENGTH = 5,
    D2D1_POINTSPECULAR_PROP_SCALE_MODE = 6,
    D2D1_POINTSPECULAR_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_POINTSPECULAR_SCALE_MODE = (
    D2D1_POINTSPECULAR_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_POINTSPECULAR_SCALE_MODE_LINEAR = 1,
    D2D1_POINTSPECULAR_SCALE_MODE_CUBIC = 2,
    D2D1_POINTSPECULAR_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_POINTSPECULAR_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_POINTSPECULAR_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_POINTSPECULAR_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_SPOTSPECULAR_PROP = (
    D2D1_SPOTSPECULAR_PROP_LIGHT_POSITION = 0,
    D2D1_SPOTSPECULAR_PROP_POINTS_AT = 1,
    D2D1_SPOTSPECULAR_PROP_FOCUS = 2,
    D2D1_SPOTSPECULAR_PROP_LIMITING_CONE_ANGLE = 3,
    D2D1_SPOTSPECULAR_PROP_SPECULAR_EXPONENT = 4,
    D2D1_SPOTSPECULAR_PROP_SPECULAR_CONSTANT = 5,
    D2D1_SPOTSPECULAR_PROP_SURFACE_SCALE = 6,
    D2D1_SPOTSPECULAR_PROP_COLOR = 7,
    D2D1_SPOTSPECULAR_PROP_KERNEL_UNIT_LENGTH = 8,
    D2D1_SPOTSPECULAR_PROP_SCALE_MODE = 9,
    D2D1_SPOTSPECULAR_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_SPOTSPECULAR_SCALE_MODE = (
    D2D1_SPOTSPECULAR_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_SPOTSPECULAR_SCALE_MODE_LINEAR = 1,
    D2D1_SPOTSPECULAR_SCALE_MODE_CUBIC = 2,
    D2D1_SPOTSPECULAR_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_SPOTSPECULAR_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_SPOTSPECULAR_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_SPOTSPECULAR_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISTANTSPECULAR_PROP = (
    D2D1_DISTANTSPECULAR_PROP_AZIMUTH = 0,
    D2D1_DISTANTSPECULAR_PROP_ELEVATION = 1,
    D2D1_DISTANTSPECULAR_PROP_SPECULAR_EXPONENT = 2,
    D2D1_DISTANTSPECULAR_PROP_SPECULAR_CONSTANT = 3,
    D2D1_DISTANTSPECULAR_PROP_SURFACE_SCALE = 4,
    D2D1_DISTANTSPECULAR_PROP_COLOR = 5,
    D2D1_DISTANTSPECULAR_PROP_KERNEL_UNIT_LENGTH = 6,
    D2D1_DISTANTSPECULAR_PROP_SCALE_MODE = 7,
    D2D1_DISTANTSPECULAR_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISTANTSPECULAR_SCALE_MODE = (
    D2D1_DISTANTSPECULAR_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_DISTANTSPECULAR_SCALE_MODE_LINEAR = 1,
    D2D1_DISTANTSPECULAR_SCALE_MODE_CUBIC = 2,
    D2D1_DISTANTSPECULAR_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_DISTANTSPECULAR_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_DISTANTSPECULAR_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_DISTANTSPECULAR_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_POINTDIFFUSE_PROP = (
    D2D1_POINTDIFFUSE_PROP_LIGHT_POSITION = 0,
    D2D1_POINTDIFFUSE_PROP_DIFFUSE_CONSTANT = 1,
    D2D1_POINTDIFFUSE_PROP_SURFACE_SCALE = 2,
    D2D1_POINTDIFFUSE_PROP_COLOR = 3,
    D2D1_POINTDIFFUSE_PROP_KERNEL_UNIT_LENGTH = 4,
    D2D1_POINTDIFFUSE_PROP_SCALE_MODE = 5,
    D2D1_POINTDIFFUSE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_POINTDIFFUSE_SCALE_MODE = (
    D2D1_POINTDIFFUSE_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_POINTDIFFUSE_SCALE_MODE_LINEAR = 1,
    D2D1_POINTDIFFUSE_SCALE_MODE_CUBIC = 2,
    D2D1_POINTDIFFUSE_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_POINTDIFFUSE_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_POINTDIFFUSE_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_POINTDIFFUSE_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_SPOTDIFFUSE_PROP = (
    D2D1_SPOTDIFFUSE_PROP_LIGHT_POSITION = 0,
    D2D1_SPOTDIFFUSE_PROP_POINTS_AT = 1,
    D2D1_SPOTDIFFUSE_PROP_FOCUS = 2,
    D2D1_SPOTDIFFUSE_PROP_LIMITING_CONE_ANGLE = 3,
    D2D1_SPOTDIFFUSE_PROP_DIFFUSE_CONSTANT = 4,
    D2D1_SPOTDIFFUSE_PROP_SURFACE_SCALE = 5,
    D2D1_SPOTDIFFUSE_PROP_COLOR = 6,
    D2D1_SPOTDIFFUSE_PROP_KERNEL_UNIT_LENGTH = 7,
    D2D1_SPOTDIFFUSE_PROP_SCALE_MODE = 8,
    D2D1_SPOTDIFFUSE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_SPOTDIFFUSE_SCALE_MODE = (
    D2D1_SPOTDIFFUSE_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_SPOTDIFFUSE_SCALE_MODE_LINEAR = 1,
    D2D1_SPOTDIFFUSE_SCALE_MODE_CUBIC = 2,
    D2D1_SPOTDIFFUSE_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_SPOTDIFFUSE_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_SPOTDIFFUSE_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_SPOTDIFFUSE_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISTANTDIFFUSE_PROP = (
    D2D1_DISTANTDIFFUSE_PROP_AZIMUTH = 0,
    D2D1_DISTANTDIFFUSE_PROP_ELEVATION = 1,
    D2D1_DISTANTDIFFUSE_PROP_DIFFUSE_CONSTANT = 2,
    D2D1_DISTANTDIFFUSE_PROP_SURFACE_SCALE = 3,
    D2D1_DISTANTDIFFUSE_PROP_COLOR = 4,
    D2D1_DISTANTDIFFUSE_PROP_KERNEL_UNIT_LENGTH = 5,
    D2D1_DISTANTDIFFUSE_PROP_SCALE_MODE = 6,
    D2D1_DISTANTDIFFUSE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISTANTDIFFUSE_SCALE_MODE = (
    D2D1_DISTANTDIFFUSE_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_LINEAR = 1,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_CUBIC = 2,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_DISTANTDIFFUSE_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_FLOOD_PROP = (
    D2D1_FLOOD_PROP_COLOR = 0,
    D2D1_FLOOD_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_LINEARTRANSFER_PROP = (
    D2D1_LINEARTRANSFER_PROP_RED_Y_INTERCEPT = 0,
    D2D1_LINEARTRANSFER_PROP_RED_SLOPE = 1,
    D2D1_LINEARTRANSFER_PROP_RED_DISABLE = 2,
    D2D1_LINEARTRANSFER_PROP_GREEN_Y_INTERCEPT = 3,
    D2D1_LINEARTRANSFER_PROP_GREEN_SLOPE = 4,
    D2D1_LINEARTRANSFER_PROP_GREEN_DISABLE = 5,
    D2D1_LINEARTRANSFER_PROP_BLUE_Y_INTERCEPT = 6,
    D2D1_LINEARTRANSFER_PROP_BLUE_SLOPE = 7,
    D2D1_LINEARTRANSFER_PROP_BLUE_DISABLE = 8,
    D2D1_LINEARTRANSFER_PROP_ALPHA_Y_INTERCEPT = 9,
    D2D1_LINEARTRANSFER_PROP_ALPHA_SLOPE = 10,
    D2D1_LINEARTRANSFER_PROP_ALPHA_DISABLE = 11,
    D2D1_LINEARTRANSFER_PROP_CLAMP_OUTPUT = 12,
    D2D1_LINEARTRANSFER_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_GAMMATRANSFER_PROP = (
    D2D1_GAMMATRANSFER_PROP_RED_AMPLITUDE = 0,
    D2D1_GAMMATRANSFER_PROP_RED_EXPONENT = 1,
    D2D1_GAMMATRANSFER_PROP_RED_OFFSET = 2,
    D2D1_GAMMATRANSFER_PROP_RED_DISABLE = 3,
    D2D1_GAMMATRANSFER_PROP_GREEN_AMPLITUDE = 4,
    D2D1_GAMMATRANSFER_PROP_GREEN_EXPONENT = 5,
    D2D1_GAMMATRANSFER_PROP_GREEN_OFFSET = 6,
    D2D1_GAMMATRANSFER_PROP_GREEN_DISABLE = 7,
    D2D1_GAMMATRANSFER_PROP_BLUE_AMPLITUDE = 8,
    D2D1_GAMMATRANSFER_PROP_BLUE_EXPONENT = 9,
    D2D1_GAMMATRANSFER_PROP_BLUE_OFFSET = 10,
    D2D1_GAMMATRANSFER_PROP_BLUE_DISABLE = 11,
    D2D1_GAMMATRANSFER_PROP_ALPHA_AMPLITUDE = 12,
    D2D1_GAMMATRANSFER_PROP_ALPHA_EXPONENT = 13,
    D2D1_GAMMATRANSFER_PROP_ALPHA_OFFSET = 14,
    D2D1_GAMMATRANSFER_PROP_ALPHA_DISABLE = 15,
    D2D1_GAMMATRANSFER_PROP_CLAMP_OUTPUT = 16,
    D2D1_GAMMATRANSFER_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_TABLETRANSFER_PROP = (
    D2D1_TABLETRANSFER_PROP_RED_TABLE = 0,
    D2D1_TABLETRANSFER_PROP_RED_DISABLE = 1,
    D2D1_TABLETRANSFER_PROP_GREEN_TABLE = 2,
    D2D1_TABLETRANSFER_PROP_GREEN_DISABLE = 3,
    D2D1_TABLETRANSFER_PROP_BLUE_TABLE = 4,
    D2D1_TABLETRANSFER_PROP_BLUE_DISABLE = 5,
    D2D1_TABLETRANSFER_PROP_ALPHA_TABLE = 6,
    D2D1_TABLETRANSFER_PROP_ALPHA_DISABLE = 7,
    D2D1_TABLETRANSFER_PROP_CLAMP_OUTPUT = 8,
    D2D1_TABLETRANSFER_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DISCRETETRANSFER_PROP = (
    D2D1_DISCRETETRANSFER_PROP_RED_TABLE = 0,
    D2D1_DISCRETETRANSFER_PROP_RED_DISABLE = 1,
    D2D1_DISCRETETRANSFER_PROP_GREEN_TABLE = 2,
    D2D1_DISCRETETRANSFER_PROP_GREEN_DISABLE = 3,
    D2D1_DISCRETETRANSFER_PROP_BLUE_TABLE = 4,
    D2D1_DISCRETETRANSFER_PROP_BLUE_DISABLE = 5,
    D2D1_DISCRETETRANSFER_PROP_ALPHA_TABLE = 6,
    D2D1_DISCRETETRANSFER_PROP_ALPHA_DISABLE = 7,
    D2D1_DISCRETETRANSFER_PROP_CLAMP_OUTPUT = 8,
    D2D1_DISCRETETRANSFER_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_CONVOLVEMATRIX_PROP = (
    D2D1_CONVOLVEMATRIX_PROP_KERNEL_UNIT_LENGTH = 0,
    D2D1_CONVOLVEMATRIX_PROP_SCALE_MODE = 1,
    D2D1_CONVOLVEMATRIX_PROP_KERNEL_SIZE_X = 2,
    D2D1_CONVOLVEMATRIX_PROP_KERNEL_SIZE_Y = 3,
    D2D1_CONVOLVEMATRIX_PROP_KERNEL_MATRIX = 4,
    D2D1_CONVOLVEMATRIX_PROP_DIVISOR = 5,
    D2D1_CONVOLVEMATRIX_PROP_BIAS = 6,
    D2D1_CONVOLVEMATRIX_PROP_KERNEL_OFFSET = 7,
    D2D1_CONVOLVEMATRIX_PROP_PRESERVE_ALPHA = 8,
    D2D1_CONVOLVEMATRIX_PROP_BORDER_MODE = 9,
    D2D1_CONVOLVEMATRIX_PROP_CLAMP_OUTPUT = 10,
    D2D1_CONVOLVEMATRIX_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_CONVOLVEMATRIX_SCALE_MODE = (
    D2D1_CONVOLVEMATRIX_SCALE_MODE_NEAREST_NEIGHBOR = 0,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_LINEAR = 1,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_CUBIC = 2,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_MULTI_SAMPLE_LINEAR = 3,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_ANISOTROPIC = 4,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_HIGH_QUALITY_CUBIC = 5,
    D2D1_CONVOLVEMATRIX_SCALE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_BRIGHTNESS_PROP = (
    D2D1_BRIGHTNESS_PROP_WHITE_POINT = 0,
    D2D1_BRIGHTNESS_PROP_BLACK_POINT = 1,
    D2D1_BRIGHTNESS_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_ARITHMETICCOMPOSITE_PROP = (
    D2D1_ARITHMETICCOMPOSITE_PROP_COEFFICIENTS = 0,
    D2D1_ARITHMETICCOMPOSITE_PROP_CLAMP_OUTPUT = 1,
    D2D1_ARITHMETICCOMPOSITE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_CROP_PROP = (
    D2D1_CROP_PROP_RECT = 0,
    D2D1_CROP_PROP_BORDER_MODE = 1,
    D2D1_CROP_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_BORDER_PROP = (
    D2D1_BORDER_PROP_EDGE_MODE_X = 0,
    D2D1_BORDER_PROP_EDGE_MODE_Y = 1,
    D2D1_BORDER_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_BORDER_EDGE_MODE = (
    D2D1_BORDER_EDGE_MODE_CLAMP = 0,
    D2D1_BORDER_EDGE_MODE_WRAP = 1,
    D2D1_BORDER_EDGE_MODE_MIRROR = 2,
    D2D1_BORDER_EDGE_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_MORPHOLOGY_PROP = (
    D2D1_MORPHOLOGY_PROP_MODE = 0,
    D2D1_MORPHOLOGY_PROP_WIDTH = 1,
    D2D1_MORPHOLOGY_PROP_HEIGHT = 2,
    D2D1_MORPHOLOGY_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_MORPHOLOGY_MODE = (
    D2D1_MORPHOLOGY_MODE_ERODE = 0,
    D2D1_MORPHOLOGY_MODE_DILATE = 1,
    D2D1_MORPHOLOGY_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_TILE_PROP = (
    D2D1_TILE_PROP_RECT = 0,
    D2D1_TILE_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_ATLAS_PROP = (
    D2D1_ATLAS_PROP_INPUT_RECT = 0,
    D2D1_ATLAS_PROP_INPUT_PADDING_RECT = 1,
    D2D1_ATLAS_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_OPACITYMETADATA_PROP = (
    D2D1_OPACITYMETADATA_PROP_INPUT_OPAQUE_RECT = 0,
    D2D1_OPACITYMETADATA_PROP_FORCE_DWORD = $ffffffff
  );

  TD2D1_DC_INITIALIZE_MODE = (
    D2D1_DC_INITIALIZE_MODE_COPY = 0,
    D2D1_DC_INITIALIZE_MODE_CLEAR = 1,
    D2D1_DC_INITIALIZE_MODE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_DEBUG_LEVEL = (
    D2D1_DEBUG_LEVEL_NONE = 0,
    D2D1_DEBUG_LEVEL_ERROR = 1,
    D2D1_DEBUG_LEVEL_WARNING = 2,
    D2D1_DEBUG_LEVEL_INFORMATION = 3,
    D2D1_DEBUG_LEVEL_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_FACTORY_TYPE = (
    D2D1_FACTORY_TYPE_SINGLE_THREADED = 0,
    D2D1_FACTORY_TYPE_MULTI_THREADED = 1,
    D2D1_FACTORY_TYPE_FORCE_DWORD = $FFFFFFFF
  );

  PD2D1_STROKE_STYLE_PROPERTIES = ^TD2D1_STROKE_STYLE_PROPERTIES;

  TD2D1_LAYER_OPTIONS = (
    D2D1_LAYER_OPTIONS_NONE = $00000000,
    D2D1_LAYER_OPTIONS_INITIALIZE_FOR_CLEARTYPE = $00000001,
    D2D1_LAYER_OPTIONS_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_MAPPED_RECT }

  TD2D1_MAPPED_RECT = record
    pitch: UINT32;
    bits: PBYTE;
  end;

  PD2D1_MAPPED_RECT = ^TD2D1_MAPPED_RECT;

  TD2D1_INTERPOLATION_MODE = (
    D2D1_INTERPOLATION_MODE_NEAREST_NEIGHBOR = D2D1_INTERPOLATION_MODE_DEFINITION_NEAREST_NEIGHBOR,
    D2D1_INTERPOLATION_MODE_LINEAR = D2D1_INTERPOLATION_MODE_DEFINITION_LINEAR,
    D2D1_INTERPOLATION_MODE_CUBIC = D2D1_INTERPOLATION_MODE_DEFINITION_CUBIC,
    D2D1_INTERPOLATION_MODE_MULTI_SAMPLE_LINEAR = D2D1_INTERPOLATION_MODE_DEFINITION_MULTI_SAMPLE_LINEAR,
    D2D1_INTERPOLATION_MODE_ANISOTROPIC = D2D1_INTERPOLATION_MODE_DEFINITION_ANISOTROPIC,
    D2D1_INTERPOLATION_MODE_HIGH_QUALITY_CUBIC = D2D1_INTERPOLATION_MODE_DEFINITION_HIGH_QUALITY_CUBIC,
    D2D1_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  TD2D1_STROKE_TRANSFORM_TYPE = (
    D2D1_STROKE_TRANSFORM_TYPE_NORMAL = 0,
    D2D1_STROKE_TRANSFORM_TYPE_FIXED = 1,
    D2D1_STROKE_TRANSFORM_TYPE_HAIRLINE = 2,
    D2D1_STROKE_TRANSFORM_TYPE_FORCE_DWORD = $ffffffff
  );

  { TD2D1_IMAGE_BRUSH_PROPERTIES }

  TD2D1_IMAGE_BRUSH_PROPERTIES = record
    sourceRectangle: TD2D1_RECT_F;
    extendModeX: TD2D1_EXTEND_MODE;
    extendModeY: TD2D1_EXTEND_MODE;
    interpolationMode: TD2D1_INTERPOLATION_MODE;
  end;

  PD2D1_IMAGE_BRUSH_PROPERTIES = ^TD2D1_IMAGE_BRUSH_PROPERTIES;

  { TD2D1_BITMAP_BRUSH_PROPERTIES1 }

  TD2D1_BITMAP_BRUSH_PROPERTIES1 = record
    extendModeX: TD2D1_EXTEND_MODE;
    extendModeY: TD2D1_EXTEND_MODE;
    interpolationMode: TD2D1_INTERPOLATION_MODE;
  end;

  PD2D1_BITMAP_BRUSH_PROPERTIES1 = ^TD2D1_BITMAP_BRUSH_PROPERTIES1;

  { TD2D1_STROKE_STYLE_PROPERTIES1 }

  TD2D1_STROKE_STYLE_PROPERTIES1 = record
    startCap: TD2D1_CAP_STYLE;
    endCap: TD2D1_CAP_STYLE;
    dashCap: TD2D1_CAP_STYLE;
    lineJoin: TD2D1_LINE_JOIN;
    miterLimit: single;
    dashStyle: TD2D1_DASH_STYLE;
    dashOffset: single;
    transformType: TD2D1_STROKE_TRANSFORM_TYPE;
  end;

  PD2D1_STROKE_STYLE_PROPERTIES1 = ^TD2D1_STROKE_STYLE_PROPERTIES1;

  ID2D1Geometry = interface;
  ID2D1Brush = interface;

  { TD2D1_LAYER_PARAMETERS }

  TD2D1_LAYER_PARAMETERS = record
    contentBounds: TD2D1_RECT_F;
    geometricMask: ID2D1Geometry;
    maskAntialiasMode: TD2D1_ANTIALIAS_MODE;
    maskTransform: TD2D1_MATRIX_3X2_F;
    opacity: single;
    opacityBrush: ID2D1Brush;
    layerOptions: TD2D1_LAYER_OPTIONS;
  end;

  PD2D1_LAYER_PARAMETERS = ^TD2D1_LAYER_PARAMETERS;

  TD2D1_WINDOW_STATE = (
    D2D1_WINDOW_STATE_NONE = $0000000,
    D2D1_WINDOW_STATE_OCCLUDED = $0000001,
    D2D1_WINDOW_STATE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_RENDER_TARGET_TYPE = (
    D2D1_RENDER_TARGET_TYPE_DEFAULT = 0,
    D2D1_RENDER_TARGET_TYPE_SOFTWARE = 1,
    D2D1_RENDER_TARGET_TYPE_HARDWARE = 2,
    D2D1_RENDER_TARGET_TYPE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_FEATURE_LEVEL = (
    D2D1_FEATURE_LEVEL_DEFAULT = 0,
    D2D1_FEATURE_LEVEL_9 = Ord(D3D_FEATURE_LEVEL_9_1),
    D2D1_FEATURE_LEVEL_10 = Ord(D3D_FEATURE_LEVEL_10_0),
    D2D1_FEATURE_LEVEL_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_RENDER_TARGET_USAGE = (
    D2D1_RENDER_TARGET_USAGE_NONE = $00000000,
    D2D1_RENDER_TARGET_USAGE_FORCE_BITMAP_REMOTING = $00000001,
    D2D1_RENDER_TARGET_USAGE_GDI_COMPATIBLE = $00000002,
    D2D1_RENDER_TARGET_USAGE_FORCE_DWORD = $FFFFFFFF
  );

  TD2D1_PRESENT_OPTIONS = (
    D2D1_PRESENT_OPTIONS_NONE = $00000000,
    D2D1_PRESENT_OPTIONS_RETAIN_CONTENTS = $00000001,
    D2D1_PRESENT_OPTIONS_IMMEDIATELY = $00000002,
    D2D1_PRESENT_OPTIONS_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_RENDER_TARGET_PROPERTIES }

  TD2D1_RENDER_TARGET_PROPERTIES = record
    _type: TD2D1_RENDER_TARGET_TYPE;
    pixelFormat: TD2D1_PIXEL_FORMAT;
    dpiX: single;
    dpiY: single;
    usage: TD2D1_RENDER_TARGET_USAGE;
    minLevel: TD2D1_FEATURE_LEVEL;
  end;

  PD2D1_RENDER_TARGET_PROPERTIES = ^TD2D1_RENDER_TARGET_PROPERTIES;

  { TD2D1_HWND_RENDER_TARGET_PROPERTIES }

  TD2D1_HWND_RENDER_TARGET_PROPERTIES = record
    hwnd: hwnd;
    pixelSize: TD2D1_SIZE_U;
    presentOptions: TD2D1_PRESENT_OPTIONS;
  end;

  PD2D1_HWND_RENDER_TARGET_PROPERTIES = ^TD2D1_HWND_RENDER_TARGET_PROPERTIES;

  TD2D1_COMPATIBLE_RENDER_TARGET_OPTIONS = (
    D2D1_COMPATIBLE_RENDER_TARGET_OPTIONS_NONE = $00000000,
    D2D1_COMPATIBLE_RENDER_TARGET_OPTIONS_GDI_COMPATIBLE = $00000001,
    D2D1_COMPATIBLE_RENDER_TARGET_OPTIONS_FORCE_DWORD = $FFFFFFFF
  );

  { TD2D1_DRAWING_STATE_DESCRIPTION }

  TD2D1_DRAWING_STATE_DESCRIPTION = record
    antialiasMode: TD2D1_ANTIALIAS_MODE;
    textAntialiasMode: TD2D1_TEXT_ANTIALIAS_MODE;
    tag1: TD2D1_TAG;
    tag2: TD2D1_TAG;
    transform: TD2D1_MATRIX_3X2_F;
  end;

  PD2D1_DRAWING_STATE_DESCRIPTION = ^TD2D1_DRAWING_STATE_DESCRIPTION;

  TD2D1_COLOR_SPACE = (
    D2D1_COLOR_SPACE_CUSTOM = 0,
    D2D1_COLOR_SPACE_SRGB = 1,
    D2D1_COLOR_SPACE_SCRGB = 2,
    D2D1_COLOR_SPACE_FORCE_DWORD = $ffffffff
  );

  TD2D1_BUFFER_PRECISION = (
    D2D1_BUFFER_PRECISION_UNKNOWN = 0,
    D2D1_BUFFER_PRECISION_8BPC_UNORM = 1,
    D2D1_BUFFER_PRECISION_8BPC_UNORM_SRGB = 2,
    D2D1_BUFFER_PRECISION_16BPC_UNORM = 3,
    D2D1_BUFFER_PRECISION_16BPC_FLOAT = 4,
    D2D1_BUFFER_PRECISION_32BPC_FLOAT = 5,
    D2D1_BUFFER_PRECISION_FORCE_DWORD = $ffffffff
  );

  TD2D1_COLOR_INTERPOLATION_MODE = (
    D2D1_COLOR_INTERPOLATION_MODE_STRAIGHT = 0,
    D2D1_COLOR_INTERPOLATION_MODE_PREMULTIPLIED = 1,
    D2D1_COLOR_INTERPOLATION_MODE_FORCE_DWORD = $ffffffff
  );

  { TD2D1_RENDERING_CONTROLS }

  TD2D1_RENDERING_CONTROLS = record
    bufferPrecision: TD2D1_BUFFER_PRECISION;
    tileSize: TD2D1_SIZE_U;
  end;

  PD2D1_RENDERING_CONTROLS = ^TD2D1_RENDERING_CONTROLS;

  { TD2D1_FACTORY_OPTIONS }

  TD2D1_FACTORY_OPTIONS = record
    debugLevel: TD2D1_DEBUG_LEVEL;
  end;

  PD2D1_FACTORY_OPTIONS = ^TD2D1_FACTORY_OPTIONS;

  ID2D1Factory = interface;

  { ID2D1Resource }

  ID2D1Resource = interface(IUnknown)
    ['{2cd90691-12e2-11dc-9fed-001143a055f9}']
    procedure GetFactory(out factory: ID2D1Factory); stdcall;
  end;

  { ID2D1Image }

  ID2D1Image = interface(ID2D1Resource)
    ['{65019f75-8da2-497c-b32c-dfa34e48ede6}']
  end;

  ID2D1RenderTarget = interface;
  ID2D1ColorContext = interface;
  IDXGISurface = interface;

  { TD2D1_POINT_DESCRIPTION }

  TD2D1_POINT_DESCRIPTION = record
    point: TD2D1_POINT_2F;
    unitTangentVector: TD2D1_POINT_2F;
    endSegment: UINT32;
    endFigure: UINT32;
    lengthToEndSegment: single;
  end;

  PD2D1_POINT_DESCRIPTION = ^TD2D1_POINT_DESCRIPTION;

  TD2D1_PROPERTY_TYPE = (
    D2D1_PROPERTY_TYPE_UNKNOWN = 0,
    D2D1_PROPERTY_TYPE_STRING = 1,
    D2D1_PROPERTY_TYPE_BOOL = 2,
    D2D1_PROPERTY_TYPE_UINT32 = 3,
    D2D1_PROPERTY_TYPE_INT32 = 4,
    D2D1_PROPERTY_TYPE_FLOAT = 5,
    D2D1_PROPERTY_TYPE_VECTOR2 = 6,
    D2D1_PROPERTY_TYPE_VECTOR3 = 7,
    D2D1_PROPERTY_TYPE_VECTOR4 = 8,
    D2D1_PROPERTY_TYPE_BLOB = 9,
    D2D1_PROPERTY_TYPE_IUNKNOWN = 10,
    D2D1_PROPERTY_TYPE_ENUM = 11,
    D2D1_PROPERTY_TYPE_ARRAY = 12,
    D2D1_PROPERTY_TYPE_CLSID = 13,
    D2D1_PROPERTY_TYPE_MATRIX_3X2 = 14,
    D2D1_PROPERTY_TYPE_MATRIX_4X3 = 15,
    D2D1_PROPERTY_TYPE_MATRIX_4X4 = 16,
    D2D1_PROPERTY_TYPE_MATRIX_5X4 = 17,
    D2D1_PROPERTY_TYPE_COLOR_CONTEXT = 18,
    D2D1_PROPERTY_TYPE_FORCE_DWORD = $ffffffff
  );

  TD2D1_PROPERTY = (
    D2D1_PROPERTY_CLSID = $80000000,
    D2D1_PROPERTY_DISPLAYNAME = $80000001,
    D2D1_PROPERTY_AUTHOR = $80000002,
    D2D1_PROPERTY_CATEGORY = $80000003,
    D2D1_PROPERTY_DESCRIPTION = $80000004,
    D2D1_PROPERTY_INPUTS = $80000005,
    D2D1_PROPERTY_CACHED = $80000006,
    D2D1_PROPERTY_PRECISION = $80000007,
    D2D1_PROPERTY_MIN_INPUTS = $80000008,
    D2D1_PROPERTY_MAX_INPUTS = $80000009,
    D2D1_PROPERTY_FORCE_DWORD = $ffffffff
  );

  TD2D1_SUBPROPERTY = (
    D2D1_SUBPROPERTY_DISPLAYNAME = $80000000,
    D2D1_SUBPROPERTY_ISREADONLY = $80000001,
    D2D1_SUBPROPERTY_MIN = $80000002,
    D2D1_SUBPROPERTY_MAX = $80000003,
    D2D1_SUBPROPERTY_DEFAULT = $80000004,
    D2D1_SUBPROPERTY_FIELDS = $80000005,
    D2D1_SUBPROPERTY_INDEX = $80000006,
    D2D1_SUBPROPERTY_FORCE_DWORD = $ffffffff
  );

  { ID2D1Properties }

  ID2D1Properties = interface(IUnknown)
    ['{483473d7-cd46-4f9d-9d3a-3112aa80159d}']
    function GetPropertyCount(): UINT32; stdcall;
    function GetPropertyName(index: UINT32; out Name: PWideChar; nameCount: UINT32): HResult; stdcall;
    function GetPropertyNameLength(index: UINT32): UINT32; stdcall;
    function GetType(index: UINT32): TD2D1_PROPERTY_TYPE; stdcall;
    function GetPropertyIndex(Name: PWideChar): UINT32; stdcall;
    function SetValueByName(Name: PWideChar; _type: TD2D1_PROPERTY_TYPE; Data: PBYTE; dataSize: UINT32):
      HResult; stdcall;
    function SetValue(index: UINT32; _type: TD2D1_PROPERTY_TYPE; Data: PBYTE; dataSize: UINT32):
      HResult; stdcall;
    function GetValueByName(Name: PWideChar; _type: TD2D1_PROPERTY_TYPE; out Data: PBYTE; dataSize: UINT32):
      HResult; stdcall;
    function GetValue(index: UINT32; _type: TD2D1_PROPERTY_TYPE; out Data: PBYTE; dataSize: UINT32):
      HResult; stdcall;
    function GetValueSize(index: UINT32): UINT32; stdcall;
    function GetSubProperties(index: UINT32; out subProperties: ID2D1Properties): HResult; stdcall;
  end;

  { ID2D1Effect }

  ID2D1Effect = interface(ID2D1Properties)
    ['{28211a43-7d89-476f-8181-2d6159b220ad}']
    procedure SetInput(index: UINT32; input: ID2D1Image; invalidate: longbool = True); stdcall;
    function SetInputCount(inputCount: UINT32): HResult; stdcall;
    procedure GetInput(index: UINT32; out input: ID2D1Image); stdcall;
    function GetInputCount(): UINT32; stdcall;
    procedure GetOutput(out outputImage: ID2D1Image); stdcall;
  end;

  TD2D1_BITMAP_OPTIONS = (
    D2D1_BITMAP_OPTIONS_NONE = $00000000,
    D2D1_BITMAP_OPTIONS_TARGET = $00000001,
    D2D1_BITMAP_OPTIONS_CANNOT_DRAW = $00000002,
    D2D1_BITMAP_OPTIONS_TARGET_CANNOT_DRAW = $00000003,
    D2D1_BITMAP_OPTIONS_CPU_READ = $00000004,
    D2D1_BITMAP_OPTIONS_GDI_COMPATIBLE = $00000008,
    D2D1_BITMAP_OPTIONS_FORCE_DWORD = $ffffffff
  );

  { TD2D1_BITMAP_PROPERTIES1 }

  TD2D1_BITMAP_PROPERTIES1 = record
    pixelFormat: TD2D1_PIXEL_FORMAT;
    dpiX: single;
    dpiY: single;
    bitmapOptions: TD2D1_BITMAP_OPTIONS;
    colorContext: ID2D1ColorContext;
  end;

  PD2D1_BITMAP_PROPERTIES1 = ^TD2D1_BITMAP_PROPERTIES1;

  { ID2D1Bitmap }

  ID2D1Bitmap = interface(ID2D1Image)
    ['{a2296057-ea42-4099-983b-539fb6505426}']
    function GetSize(): TD2D1_SIZE_F; stdcall;
    function GetPixelSize(): TD2D1_SIZE_U; stdcall;
    function GetPixelFormat(): TD2D1_PIXEL_FORMAT; stdcall;
    procedure GetDpi(out dpiX: single; out dpiY: single); stdcall;
    function CopyFromBitmap( destPoint: PD2D1_POINT_2U; bitmap: ID2D1Bitmap;  srcRect: PD2D1_RECT_U):
      HResult; stdcall;
    function CopyFromRenderTarget(const destPoint: TD2D1_POINT_2U; renderTarget: ID2D1RenderTarget;
        const srcRect: TD2D1_RECT_U): HResult; stdcall;
    function CopyFromMemory(dstRect: PD2D1_RECT_U; srcData: Pointer; pitch: UINT32): HResult; stdcall;
  end;

  TD2D1_MAP_OPTIONS = (
    D2D1_MAP_OPTIONS_NONE = 0,
    D2D1_MAP_OPTIONS_READ = 1,
    D2D1_MAP_OPTIONS_WRITE = 2,
    D2D1_MAP_OPTIONS_DISCARD = 4,
    D2D1_MAP_OPTIONS_FORCE_DWORD = $ffffffff
  );

  { ID2D1Bitmap1 }

  ID2D1Bitmap1 = interface(ID2D1Bitmap)
    ['{a898a84c-3873-4588-b08b-ebbf978df041}']
    procedure GetColorContext(out colorContext: ID2D1ColorContext); stdcall;
    function GetOptions(): TD2D1_BITMAP_OPTIONS; stdcall;
    function GetSurface(out dxgiSurface: IDXGISurface): HResult; stdcall;
    function Map(options: TD2D1_MAP_OPTIONS; out mappedRect: TD2D1_MAPPED_RECT): HResult; stdcall;
    function Unmap(): HResult; stdcall;
  end;

  { ID2D1GradientStopCollection }

  ID2D1GradientStopCollection = interface(ID2D1Resource)
    ['{2cd906a7-12e2-11dc-9fed-001143a055f9}']
    function GetGradientStopCount(): UINT32; stdcall;
    procedure GetGradientStops(out gradientStops: PD2D1_GRADIENT_STOP; gradientStopsCount: UINT32); stdcall;
    function GetColorInterpolationGamma(): TD2D1_GAMMA; stdcall;
    function GetExtendMode(): TD2D1_EXTEND_MODE; stdcall;
  end;

  { ID2D1Brush }

  ID2D1Brush = interface(ID2D1Resource)
    ['{2cd906a8-12e2-11dc-9fed-001143a055f9}']
    procedure SetOpacity(opacity: single); stdcall;
    procedure SetTransform(transform: PD2D1_MATRIX_3X2_F); stdcall;
    function GetOpacity(): single; stdcall;
    procedure GetTransform(out transform: TD2D1_MATRIX_3X2_F); stdcall;
  end;

  { ID2D1BitmapBrush }

  ID2D1BitmapBrush = interface(ID2D1Brush)
    ['{2cd906aa-12e2-11dc-9fed-001143a055f9}']
    procedure SetExtendModeX(extendModeX: TD2D1_EXTEND_MODE); stdcall;
    procedure SetExtendModeY(extendModeY: TD2D1_EXTEND_MODE); stdcall;
    procedure SetInterpolationMode(interpolationMode: TD2D1_BITMAP_INTERPOLATION_MODE); stdcall;
    procedure SetBitmap(bitmap: ID2D1Bitmap); stdcall;
    function GetExtendModeX(): TD2D1_EXTEND_MODE; stdcall;
    function GetExtendModeY(): TD2D1_EXTEND_MODE; stdcall;
    function GetInterpolationMode(): TD2D1_BITMAP_INTERPOLATION_MODE; stdcall;
    procedure GetBitmap(out bitmap: ID2D1Bitmap); stdcall;
  end;

  { ID2D1SolidColorBrush }

  ID2D1SolidColorBrush = interface(ID2D1Brush)
    ['{2cd906a9-12e2-11dc-9fed-001143a055f9}']
    procedure SetColor(color: PD2D1_COLOR_F); stdcall;
    function GetColor(): TD2D1_COLOR_F; stdcall;
  end;

  { ID2D1LinearGradientBrush }

  ID2D1LinearGradientBrush = interface(ID2D1Brush)
    ['{2cd906ab-12e2-11dc-9fed-001143a055f9}']
    procedure SetStartPoint(startPoint: TD2D1_POINT_2F); stdcall;
    procedure SetEndPoint(endPoint: TD2D1_POINT_2F); stdcall;
    function GetStartPoint(): TD2D1_POINT_2F; stdcall;
    function GetEndPoint(): TD2D1_POINT_2F; stdcall;
    procedure GetGradientStopCollection(out gradientStopCollection: ID2D1GradientStopCollection); stdcall;
  end;

  { ID2D1RadialGradientBrush }

  ID2D1RadialGradientBrush = interface(ID2D1Brush)
    ['{2cd906ac-12e2-11dc-9fed-001143a055f9}']
    procedure SetCenter(center: TD2D1_POINT_2F); stdcall;
    procedure SetGradientOriginOffset(gradientOriginOffset: TD2D1_POINT_2F); stdcall;
    procedure SetRadiusX(radiusX: single); stdcall;
    procedure SetRadiusY(radiusY: single); stdcall;
    function GetCenter(): TD2D1_POINT_2F; stdcall;
    function GetGradientOriginOffset(): TD2D1_POINT_2F; stdcall;
    function GetRadiusX(): single; stdcall;
    function GetRadiusY(): single; stdcall;
    procedure GetGradientStopCollection(out gradientStopCollection: ID2D1GradientStopCollection); stdcall;
  end;

  { ID2D1StrokeStyle }

  ID2D1StrokeStyle = interface(ID2D1Resource)
    ['{2cd9069d-12e2-11dc-9fed-001143a055f9}']
    function GetStartCap(): TD2D1_CAP_STYLE; stdcall;
    function GetEndCap(): TD2D1_CAP_STYLE; stdcall;
    function GetDashCap(): TD2D1_CAP_STYLE; stdcall;
    function GetMiterLimit(): single; stdcall;
    function GetLineJoin(): TD2D1_LINE_JOIN; stdcall;
    function GetDashOffset(): single; stdcall;
    function GetDashStyle(): TD2D1_DASH_STYLE; stdcall;
    function GetDashesCount(): UINT32; stdcall;
    procedure GetDashes(out dashes: Psingle; dashesCount: UINT32); stdcall;
  end;

  { ID2D1GradientStopCollection1 }

  ID2D1GradientStopCollection1 = interface(ID2D1GradientStopCollection)
    ['{ae1572f4-5dd0-4777-998b-9279472ae63b}']
    procedure GetGradientStops1(out gradientStops: PD2D1_GRADIENT_STOP; gradientStopsCount: UINT32); stdcall;
    function GetPreInterpolationSpace(): TD2D1_COLOR_SPACE; stdcall;
    function GetPostInterpolationSpace(): TD2D1_COLOR_SPACE; stdcall;
    function GetBufferPrecision(): TD2D1_BUFFER_PRECISION; stdcall;
    function GetColorInterpolationMode(): TD2D1_COLOR_INTERPOLATION_MODE; stdcall;
  end;

  { TD2D1_DRAWING_STATE_DESCRIPTION1 }

  TD2D1_DRAWING_STATE_DESCRIPTION1 = record
    antialiasMode: TD2D1_ANTIALIAS_MODE;
    textAntialiasMode: TD2D1_TEXT_ANTIALIAS_MODE;
    tag1: TD2D1_TAG;
    tag2: TD2D1_TAG;
    transform: TD2D1_MATRIX_3X2_F;
    primitiveBlend: TD2D1_PRIMITIVE_BLEND;
    unitMode: TD2D1_UNIT_MODE;
  end;

  PD2D1_DRAWING_STATE_DESCRIPTION1 = ^TD2D1_DRAWING_STATE_DESCRIPTION1;

  { ID2D1DrawingStateBlock }

  ID2D1DrawingStateBlock = interface(ID2D1Resource)
    ['{28506e39-ebf6-46a1-bb47-fd85565ab957}']
    procedure GetDescription(out stateDescription: TD2D1_DRAWING_STATE_DESCRIPTION); stdcall;
    procedure SetDescription(stateDescription: PD2D1_DRAWING_STATE_DESCRIPTION); stdcall;
    procedure SetTextRenderingParams(textRenderingParams: IDWriteRenderingParams = nil); stdcall;
    procedure GetTextRenderingParams(out textRenderingParams: IDWriteRenderingParams); stdcall;
  end;

  { ID2D1DrawingStateBlock1 }

  ID2D1DrawingStateBlock1 = interface(ID2D1DrawingStateBlock)
    ['{689f1f85-c72e-4e33-8f19-85754efd5ace}']
    procedure GetDescription(out stateDescription: TD2D1_DRAWING_STATE_DESCRIPTION1); stdcall; overload;
    procedure SetDescription(stateDescription: PD2D1_DRAWING_STATE_DESCRIPTION1); stdcall; overload;
  end;

  ID2D1SimplifiedGeometrySink = interface;
  ID2D1TessellationSink = interface;

  { ID2D1Geometry }

  ID2D1Geometry = interface(ID2D1Resource)
    ['{2cd906a1-12e2-11dc-9fed-001143a055f9}']
    function GetBounds(worldTransform: PD2D1_MATRIX_3X2_F; out bounds: TD2D1_RECT_F): HResult; stdcall;
    function GetWidenedBounds(strokeWidth: single; strokeStyle: ID2D1StrokeStyle;
      worldTransform: PD2D1_MATRIX_3X2_F;
        flatteningTolerance: single; out bounds: TD2D1_RECT_F): HResult; stdcall;
    function StrokeContainsPoint(point: TD2D1_POINT_2F; strokeWidth: single; strokeStyle: ID2D1StrokeStyle;
        worldTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single; out contains: longbool): HResult; stdcall;
    function FillContainsPoint(point: TD2D1_POINT_2F; worldTransform: PD2D1_MATRIX_3X2_F;
      flatteningTolerance: single;
        out contains: longbool): HResult;
        stdcall;
    function CompareWithGeometry(inputGeometry: ID2D1Geometry; inputGeometryTransform: PD2D1_MATRIX_3X2_F;
        flatteningTolerance: single; out relation: TD2D1_GEOMETRY_RELATION): HResult; stdcall;
    function Simplify(simplificationOption: TD2D1_GEOMETRY_SIMPLIFICATION_OPTION;
      worldTransform: PD2D1_MATRIX_3X2_F;
        flatteningTolerance: single; geometrySink: ID2D1SimplifiedGeometrySink): HResult; stdcall;
    function Tessellate(worldTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single;
        tessellationSink: ID2D1TessellationSink): HResult; stdcall;
    function CombineWithGeometry(inputGeometry: ID2D1Geometry; combineMode: TD2D1_COMBINE_MODE;
        inputGeometryTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single; geometrySink: ID2D1SimplifiedGeometrySink): HResult; stdcall;
    function Outline(worldTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single;
        geometrySink: ID2D1SimplifiedGeometrySink): HResult; stdcall;
    function ComputeArea(worldTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single; out area: single):
      HResult; stdcall;
    function ComputeLength(worldTransform: PD2D1_MATRIX_3X2_F; flatteningTolerance: single;
      out length: single): HResult; stdcall;
    function ComputePointAtLength(length: single; worldTransform: PD2D1_MATRIX_3X2_F;
      flatteningTolerance: single;
        out point: TD2D1_POINT_2F; out unitTangentVector: TD2D1_POINT_2F): HResult; stdcall;
    function Widen(strokeWidth: single; strokeStyle: ID2D1StrokeStyle; worldTransform: PD2D1_MATRIX_3X2_F;
        flatteningTolerance: single; geometrySink: ID2D1SimplifiedGeometrySink): HResult; stdcall;
  end;

  { ID2D1RectangleGeometry }

  ID2D1RectangleGeometry = interface(ID2D1Geometry)
    ['{2cd906a2-12e2-11dc-9fed-001143a055f9}']
    procedure GetRect(out rect: TD2D1_RECT_F); stdcall;
  end;

  { ID2D1RoundedRectangleGeometry }

  ID2D1RoundedRectangleGeometry = interface(ID2D1Geometry)
    ['{2cd906a3-12e2-11dc-9fed-001143a055f9}']
    procedure GetRoundedRect(out roundedRect: TD2D1_ROUNDED_RECT); stdcall;
  end;

  { ID2D1EllipseGeometry }

  ID2D1EllipseGeometry = interface(ID2D1Geometry)
    ['{2cd906a4-12e2-11dc-9fed-001143a055f9}']
    procedure GetEllipse(out ellipse: TD2D1_ELLIPSE); stdcall;
  end;

  PID2D1Geometry = ^ID2D1Geometry;

  { ID2D1GeometryGroup }

  ID2D1GeometryGroup = interface(ID2D1Geometry)
    ['{2cd906a6-12e2-11dc-9fed-001143a055f9}']
    function GetFillMode(): TD2D1_FILL_MODE; stdcall;
    function GetSourceGeometryCount(): UINT32; stdcall;
    procedure GetSourceGeometries(out geometries: PID2D1Geometry; geometriesCount: UINT32); stdcall;
  end;

  { ID2D1TransformedGeometry }

  ID2D1TransformedGeometry = interface(ID2D1Geometry)
    ['{2cd906bb-12e2-11dc-9fed-001143a055f9}']
    procedure GetSourceGeometry(out sourceGeometry: ID2D1Geometry); stdcall;
    procedure GetTransform(out transform: TD2D1_MATRIX_3X2_F); stdcall;
  end;

  { ID2D1SimplifiedGeometrySink }

  ID2D1SimplifiedGeometrySink = interface(IUnknown)
    ['{2cd9069e-12e2-11dc-9fed-001143a055f9}']
    procedure SetFillMode(fillMode: TD2D1_FILL_MODE); stdcall;
    procedure SetSegmentFlags(vertexFlags: TD2D1_PATH_SEGMENT); stdcall;
    procedure BeginFigure(startPoint: TD2D1_POINT_2F; figureBegin: TD2D1_FIGURE_BEGIN); stdcall;
    procedure AddLines(points: PD2D1_POINT_2F; pointsCount: UINT32); stdcall;
    procedure AddBeziers(beziers: PD2D1_BEZIER_SEGMENT; beziersCount: UINT32); stdcall;
    procedure EndFigure(figureEnd: TD2D1_FIGURE_END); stdcall;
    function Close(): HResult; stdcall;
  end;

  { ID2D1GeometrySink }

  ID2D1GeometrySink = interface(ID2D1SimplifiedGeometrySink)
    ['{2cd9069f-12e2-11dc-9fed-001143a055f9}']
    procedure AddLine(point: TD2D1_POINT_2F); stdcall;
    procedure AddBezier(bezier: PD2D1_BEZIER_SEGMENT); stdcall;
    procedure AddQuadraticBezier(bezier: PD2D1_QUADRATIC_BEZIER_SEGMENT); stdcall;
    procedure AddQuadraticBeziers(beziers: PD2D1_QUADRATIC_BEZIER_SEGMENT; beziersCount: UINT32); stdcall;
    procedure AddArc(const arc: TD2D1_ARC_SEGMENT); stdcall;
  end;

  { ID2D1TessellationSink }

  ID2D1TessellationSink = interface(IUnknown)
    ['{2cd906c1-12e2-11dc-9fed-001143a055f9}']
    procedure AddTriangles(triangles: PD2D1_TRIANGLE; trianglesCount: UINT32); stdcall;
    function Close(): HResult; stdcall;
  end;

  { ID2D1PathGeometry }

  ID2D1PathGeometry = interface(ID2D1Geometry)
    ['{2cd906a5-12e2-11dc-9fed-001143a055f9}']
    function Open(out geometrySink: ID2D1GeometrySink): HResult; stdcall;
    function Stream(geometrySink: ID2D1GeometrySink): HResult; stdcall;
    function GetSegmentCount(out Count: UINT32): HResult; stdcall;
    function GetFigureCount(out Count: UINT32): HResult; stdcall;
  end;

  { ID2D1Mesh }

  ID2D1Mesh = interface(ID2D1Resource)
    ['{2cd906c2-12e2-11dc-9fed-001143a055f9}']
    function Open(out tessellationSink: ID2D1TessellationSink): HResult; stdcall;
  end;

  { ID2D1Layer }

  ID2D1Layer = interface(ID2D1Resource)
    ['{2cd9069b-12e2-11dc-9fed-001143a055f9}']
    function GetSize(): TD2D1_SIZE_F; stdcall;
  end;

  { ID2D1GdiMetafileSink }

  ID2D1GdiMetafileSink = interface(IUnknown)
    ['{82237326-8111-4f7c-bcf4-b5c1175564fe}']
    function ProcessRecord(recordType: DWORD; recordData: Pointer; recordDataSize: DWORD): HResult; stdcall;
  end;

  { ID2D1GdiMetafile }

  ID2D1GdiMetafile = interface(ID2D1Resource)
    ['{2f543dc3-cfc1-4211-864f-cfd91c6f3395}']
    function Stream(sink: ID2D1GdiMetafileSink): HResult; stdcall;
    function GetBounds(out bounds: TD2D1_RECT_F): HResult; stdcall;
  end;

  TD2D1_LAYER_OPTIONS1 = (
    D2D1_LAYER_OPTIONS1_NONE = 0,
    D2D1_LAYER_OPTIONS1_INITIALIZE_FROM_BACKGROUND = 1,
    D2D1_LAYER_OPTIONS1_IGNORE_ALPHA = 2,
    D2D1_LAYER_OPTIONS1_FORCE_DWORD = $ffffffff
  );

  { TD2D1_LAYER_PARAMETERS1 }

  TD2D1_LAYER_PARAMETERS1 = record
    contentBounds: TD2D1_RECT_F;
    geometricMask: ID2D1Geometry;
    maskAntialiasMode: TD2D1_ANTIALIAS_MODE;
    maskTransform: TD2D1_MATRIX_3X2_F;
    opacity: single;
    opacityBrush: ID2D1Brush;
    layerOptions: TD2D1_LAYER_OPTIONS1;
  end;

  PD2D1_LAYER_PARAMETERS1 = ^TD2D1_LAYER_PARAMETERS1;

  { ID2D1CommandSink }

  ID2D1CommandSink = interface(IUnknown)
    ['{54d7898a-a061-40a7-bec7-e465bcba2c4f}']
    function BeginDraw(): HResult; stdcall;
    function EndDraw(): HResult; stdcall;
    function SetAntialiasMode(antialiasMode: TD2D1_ANTIALIAS_MODE): HResult; stdcall;
    function SetTags(tag1: TD2D1_TAG; tag2: TD2D1_TAG): HResult; stdcall;
    function SetTextAntialiasMode(textAntialiasMode: TD2D1_TEXT_ANTIALIAS_MODE): HResult; stdcall;
    function SetTextRenderingParams(textRenderingParams: IDWriteRenderingParams): HResult; stdcall;
    function SetTransform(transform: PD2D1_MATRIX_3X2_F): HResult; stdcall;
    function SetPrimitiveBlend(primitiveBlend: TD2D1_PRIMITIVE_BLEND): HResult; stdcall;
    function SetUnitMode(unitMode: TD2D1_UNIT_MODE): HResult; stdcall;
    function Clear(color: PD2D1_COLOR_F): HResult; stdcall;
    function DrawGlyphRun(baselineOrigin: TD2D1_POINT_2F; glyphRun: PDWRITE_GLYPH_RUN;
        glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION; foregroundBrush: ID2D1Brush;
        measuringMode: TDWRITE_MEASURING_MODE): HResult; stdcall;
    function DrawLine(point0: TD2D1_POINT_2F; point1: TD2D1_POINT_2F; brush: ID2D1Brush; strokeWidth: single;
        strokeStyle: ID2D1StrokeStyle): HResult; stdcall;
    function DrawGeometry(geometry: ID2D1Geometry; brush: ID2D1Brush; strokeWidth: single;
        strokeStyle: ID2D1StrokeStyle): HResult; stdcall;
    function DrawRectangle(rect: PD2D1_RECT_F; brush: ID2D1Brush; strokeWidth: single;
        strokeStyle: ID2D1StrokeStyle): HResult; stdcall;
    function DrawBitmap(bitmap: ID2D1Bitmap; destinationRectangle: PD2D1_RECT_F; opacity: single;
        interpolationMode: TD2D1_INTERPOLATION_MODE; sourceRectangle: PD2D1_RECT_F;
        perspectiveTransform: PD2D1_MATRIX_4X4_F): HResult; stdcall;
    function DrawImage(image: ID2D1Image; targetOffset: PD2D1_POINT_2F; imageRectangle: PD2D1_RECT_F;
        interpolationMode: TD2D1_INTERPOLATION_MODE; compositeMode: TD2D1_COMPOSITE_MODE): HResult; stdcall;
    function DrawGdiMetafile(gdiMetafile: ID2D1GdiMetafile; targetOffset: PD2D1_POINT_2F): HResult; stdcall;
    function FillMesh(mesh: ID2D1Mesh; brush: ID2D1Brush): HResult; stdcall;
    function FillOpacityMask(opacityMask: ID2D1Bitmap; brush: ID2D1Brush; destinationRectangle: PD2D1_RECT_F;
        sourceRectangle: PD2D1_RECT_F): HResult; stdcall;
    function FillGeometry(geometry: ID2D1Geometry; brush: ID2D1Brush; opacityBrush: ID2D1Brush):
      HResult; stdcall;
    function FillRectangle(rect: PD2D1_RECT_F; brush: ID2D1Brush): HResult; stdcall;
    function PushAxisAlignedClip(clipRect: PD2D1_RECT_F; antialiasMode: TD2D1_ANTIALIAS_MODE):
      HResult; stdcall;
    function PushLayer(layerParameters1: PD2D1_LAYER_PARAMETERS1; layer: ID2D1Layer): HResult; stdcall;
    function PopAxisAlignedClip(): HResult; stdcall;
    function PopLayer(): HResult; stdcall;
  end;

  { ID2D1CommandList }

  ID2D1CommandList = interface(ID2D1Image)
    ['{b4f34a19-2383-4d76-94f6-ec343657c3dc}']
    function Stream(sink: ID2D1CommandSink): HResult; stdcall;
    function Close(): HResult; stdcall;
  end;

  { ID2D1PrintControl }

  ID2D1PrintControl = interface(IUnknown)
    ['{2c1d867d-c290-41c8-ae7e-34a98702e9a5}']
    function AddPage(commandList: ID2D1CommandList; pageSize: TD2D_SIZE_F; pagePrintTicketStream: IStream;
        out tag1: TD2D1_TAG; out tag2: TD2D1_TAG): HResult; stdcall;
    function Close(): HResult; stdcall;
  end;

  { ID2D1ImageBrush }

  ID2D1ImageBrush = interface(ID2D1Brush)
    ['{fe9e984d-3f95-407c-b5db-cb94d4e8f87c}']
    procedure SetImage(image: ID2D1Image); stdcall;
    procedure SetExtendModeX(extendModeX: TD2D1_EXTEND_MODE); stdcall;
    procedure SetExtendModeY(extendModeY: TD2D1_EXTEND_MODE); stdcall;
    procedure SetInterpolationMode(interpolationMode: TD2D1_INTERPOLATION_MODE); stdcall;
    procedure SetSourceRectangle(sourceRectangle: TD2D1_RECT_F); stdcall;
    procedure GetImage(out image: ID2D1Image); stdcall;
    function GetExtendModeX(): TD2D1_EXTEND_MODE; stdcall;
    function GetExtendModeY(): TD2D1_EXTEND_MODE; stdcall;
    function GetInterpolationMode(): TD2D1_INTERPOLATION_MODE; stdcall;
    procedure GetSourceRectangle(out sourceRectangle: TD2D1_RECT_F); stdcall;
  end;

   { ID2D1BitmapBrush1 }

  ID2D1BitmapBrush1 = interface(ID2D1BitmapBrush)
    ['{41343a53-e41a-49a2-91cd-21793bbb62e5}']
    procedure SetInterpolationMode1(interpolationMode: TD2D1_INTERPOLATION_MODE); stdcall;
    function GetInterpolationMode1(): TD2D1_INTERPOLATION_MODE; stdcall;
  end;

  { ID2D1StrokeStyle1 }

  ID2D1StrokeStyle1 = interface(ID2D1StrokeStyle)
    ['{10a72a66-e91c-43f4-993f-ddf4b82b0b4a}']
    function GetStrokeTransformType(): TD2D1_STROKE_TRANSFORM_TYPE; stdcall;
  end;

  { ID2D1PathGeometry1 }

  ID2D1PathGeometry1 = interface(ID2D1PathGeometry)
    ['{62baa2d2-ab54-41b7-b872-787e0106a421}']
    function ComputePointAndSegmentAtLength(length: single; startSegment: UINT32;
      worldTransform: PD2D1_MATRIX_3X2_F;
        flatteningTolerance: single; out pointDescription: TD2D1_POINT_DESCRIPTION): HResult; stdcall;
  end;

  ID2D1BitmapRenderTarget = interface;

  { ID2D1RenderTarget }

  ID2D1RenderTarget = interface(ID2D1Resource)
    ['{2cd90694-12e2-11dc-9fed-001143a055f9}']
    function CreateBitmap(size: TD2D1_SIZE_U; srcData: Pointer; pitch: UINT32;
      const bitmapProperties: TD2D1_BITMAP_PROPERTIES;
        out bitmap: ID2D1Bitmap): HResult; stdcall;
    function CreateBitmapFromWicBitmap(wicBitmapSource: IWICBitmapSource;
      bitmapProperties: PD2D1_BITMAP_PROPERTIES;
        out bitmap: ID2D1Bitmap): HResult;
        stdcall;
    function CreateSharedBitmap(const riid: TGUID; Data: Pointer;
      const bitmapProperties: TD2D1_BITMAP_PROPERTIES;
        out bitmap: ID2D1Bitmap): HResult; stdcall;
    function CreateBitmapBrush(bitmap: ID2D1Bitmap; bitmapBrushProperties: PD2D1_BITMAP_BRUSH_PROPERTIES;
        brushProperties: PD2D1_BRUSH_PROPERTIES; out bitmapBrush: ID2D1BitmapBrush): HResult; stdcall;
    function CreateSolidColorBrush(const color: TD2D1_COLOR_F; brushProperties: PD2D1_BRUSH_PROPERTIES;
        out solidColorBrush: ID2D1SolidColorBrush): HResult;
        stdcall;
    function CreateGradientStopCollection(gradientStops: PD2D1_GRADIENT_STOP; gradientStopsCount: UINT32;
        colorInterpolationGamma: TD2D1_GAMMA; extendMode: TD2D1_EXTEND_MODE;
        out gradientStopCollection: ID2D1GradientStopCollection): HResult; stdcall;
    function CreateLinearGradientBrush(linearGradientBrushProperties: PD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES;
        brushProperties: PD2D1_BRUSH_PROPERTIES; gradientStopCollection: ID2D1GradientStopCollection;
        out linearGradientBrush: ID2D1LinearGradientBrush): HResult; stdcall;
    function CreateRadialGradientBrush(radialGradientBrushProperties: PD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES;
        brushProperties: PD2D1_BRUSH_PROPERTIES; gradientStopCollection: ID2D1GradientStopCollection;
        out radialGradientBrush: ID2D1RadialGradientBrush): HResult; stdcall;
    function CreateCompatibleRenderTarget(const desiredSize: TD2D1_SIZE_F; desiredPixelSize: PD2D1_SIZE_U;
        desiredFormat: PD2D1_PIXEL_FORMAT; options: TD2D1_COMPATIBLE_RENDER_TARGET_OPTIONS;
        out bitmapRenderTarget: ID2D1BitmapRenderTarget): HResult; stdcall;
    function CreateLayer(size: PD2D1_SIZE_F; out layer: ID2D1Layer): HResult; stdcall;
    function CreateMesh(out mesh: ID2D1Mesh): HResult; stdcall;
    procedure DrawLine(point0: TD2D1_POINT_2F; point1: TD2D1_POINT_2F; brush: ID2D1Brush;
      strokeWidth: single = 1.0;
        strokeStyle: ID2D1StrokeStyle = nil);
        stdcall;
    procedure DrawRectangle(const rect: TD2D1_RECT_F; brush: ID2D1Brush; strokeWidth: single = 1.0;
        strokeStyle: ID2D1StrokeStyle = nil); stdcall;
    procedure FillRectangle(const rect: TD2D1_RECT_F; brush: ID2D1Brush); stdcall;
    procedure DrawRoundedRectangle(const roundedRect: TD2D1_ROUNDED_RECT; brush: ID2D1Brush;
      strokeWidth: single = 1.0;
        strokeStyle: ID2D1StrokeStyle = nil);
        stdcall;
    procedure FillRoundedRectangle(const roundedRect: TD2D1_ROUNDED_RECT; brush: ID2D1Brush); stdcall;
    procedure DrawEllipse(const ellipse: TD2D1_ELLIPSE; brush: ID2D1Brush; strokeWidth: single = 1.0;
        strokeStyle: ID2D1StrokeStyle = nil); stdcall;
    procedure FillEllipse(const ellipse: TD2D1_ELLIPSE; brush: ID2D1Brush); stdcall;
    procedure DrawGeometry(geometry: ID2D1Geometry; brush: ID2D1Brush; strokeWidth: single = 1.0;
      strokeStyle: ID2D1StrokeStyle = nil); stdcall;
    procedure FillGeometry(geometry: ID2D1Geometry; brush: ID2D1Brush;
      opacityBrush: ID2D1Brush = nil); stdcall;
    procedure FillMesh(mesh: ID2D1Mesh; brush: ID2D1Brush); stdcall;
    procedure FillOpacityMask(opacityMask: ID2D1Bitmap; brush: ID2D1Brush;
      content: TD2D1_OPACITY_MASK_CONTENT;
        destinationRectangle: PD2D1_RECT_F = nil; sourceRectangle: PD2D1_RECT_F = nil); stdcall;
    procedure DrawBitmap(bitmap: ID2D1Bitmap; destinationRectangle: PD2D1_RECT_F = nil; opacity: single = 1.0;
        interpolationMode: TD2D1_BITMAP_INTERPOLATION_MODE = D2D1_BITMAP_INTERPOLATION_MODE_LINEAR;
        sourceRectangle: PD2D1_RECT_F = nil); stdcall;
    procedure DrawText(Text: PWideChar; stringLength: UINT32; textFormat: IDWriteTextFormat;
      layoutRect: PD2D1_RECT_F;
        defaultFillBrush: ID2D1Brush; options: TD2D1_DRAW_TEXT_OPTIONS = D2D1_DRAW_TEXT_OPTIONS_NONE;
        measuringMode: TDWRITE_MEASURING_MODE = DWRITE_MEASURING_MODE_NATURAL); stdcall;
    procedure DrawTextLayout(origin: TD2D1_POINT_2F; textLayout: IDWriteTextLayout;
      defaultFillBrush: ID2D1Brush;
        options: TD2D1_DRAW_TEXT_OPTIONS = D2D1_DRAW_TEXT_OPTIONS_NONE); stdcall;
    procedure DrawGlyphRun(baselineOrigin: TD2D1_POINT_2F; glyphRun: PDWRITE_GLYPH_RUN;
      foregroundBrush: ID2D1Brush;
        measuringMode: TDWRITE_MEASURING_MODE = DWRITE_MEASURING_MODE_NATURAL); stdcall;
    procedure SetTransform(const transform: TD2D1_MATRIX_3X2_F); stdcall;
    procedure GetTransform(out transform: TD2D1_MATRIX_3X2_F); stdcall;
    procedure SetAntialiasMode(antialiasMode: TD2D1_ANTIALIAS_MODE); stdcall;
    function GetAntialiasMode(): TD2D1_ANTIALIAS_MODE; stdcall;
    procedure SetTextAntialiasMode(textAntialiasMode: TD2D1_TEXT_ANTIALIAS_MODE); stdcall;
    function GetTextAntialiasMode(): TD2D1_TEXT_ANTIALIAS_MODE; stdcall;
    procedure SetTextRenderingParams(textRenderingParams: IDWriteRenderingParams = nil); stdcall;
    procedure GetTextRenderingParams(out textRenderingParams: IDWriteRenderingParams); stdcall;
    procedure SetTags(tag1: TD2D1_TAG; tag2: TD2D1_TAG); stdcall;
    procedure GetTags(out tag1: TD2D1_TAG; out tag2: TD2D1_TAG); stdcall;
    procedure PushLayer(layerParameters: PD2D1_LAYER_PARAMETERS; layer: ID2D1Layer); stdcall;
    procedure PopLayer(); stdcall;
    function Flush(out tag1: TD2D1_TAG; out tag2: TD2D1_TAG): HResult; stdcall;
    procedure SaveDrawingState(var drawingStateBlock: ID2D1DrawingStateBlock); stdcall;
    procedure RestoreDrawingState(drawingStateBlock: ID2D1DrawingStateBlock); stdcall;
    procedure PushAxisAlignedClip(const clipRect: TD2D1_RECT_F; antialiasMode: TD2D1_ANTIALIAS_MODE); stdcall;
    procedure PopAxisAlignedClip(); stdcall;
    procedure Clear(const ClearColor: TD2D1_COLOR_F); stdcall;
    procedure BeginDraw(); stdcall;
    function EndDraw(tag1: PD2D1_TAG = nil; Tag2: PD2D1_TAG = nil): HResult; stdcall;
    function GetPixelFormat(): TD2D1_PIXEL_FORMAT; stdcall;
    procedure SetDpi(dpiX: single; dpiY: single); stdcall;
    procedure GetDpi(out dpiX: single; out dpiY: single); stdcall;
    function GetSize(): TD2D1_SIZE_F; stdcall;
    function GetPixelSize(): TD2D1_SIZE_U; stdcall;

    function GetMaximumBitmapSize(): UINT32; stdcall;
    function IsSupported(renderTargetProperties: PD2D1_RENDER_TARGET_PROPERTIES): longbool; stdcall;
  end;

  { ID2D1BitmapRenderTarget }

  ID2D1BitmapRenderTarget = interface(ID2D1RenderTarget)
    ['{2cd90695-12e2-11dc-9fed-001143a055f9}']
    function GetBitmap(out bitmap: ID2D1Bitmap): HResult; stdcall;
  end;

  { ID2D1HwndRenderTarget }

  ID2D1HwndRenderTarget = interface(ID2D1RenderTarget)
    ['{2cd90698-12e2-11dc-9fed-001143a055f9}']
    function CheckWindowState(): TD2D1_WINDOW_STATE; stdcall;
    function Resize(pixelSize: PD2D1_SIZE_U): HResult; stdcall;
    function GetHwnd(): hwnd; stdcall;
  end;

  { ID2D1GdiInteropRenderTarget }

  ID2D1GdiInteropRenderTarget = interface(IUnknown)
    ['{e0db51c3-6f77-4bae-b3d5-e47509b35838}']
    function GetDC(mode: TD2D1_DC_INITIALIZE_MODE; out hdc: hdc): HResult; stdcall;
    function ReleaseDC(update: PRECT): HResult; stdcall;
  end;

  { ID2D1DCRenderTarget }

  ID2D1DCRenderTarget = interface(ID2D1RenderTarget)
    ['{1c51bc64-de61-46fd-9899-63a5d8f03950}']
    function BindDC(hdc: hdc; pSubRect: PRECT): HResult; stdcall;
  end;

  { IDXGIObject }

  IDXGIObject = interface(IUnknown)
    ['{aec22fb8-76f3-4639-9be0-28eb43a67a2e}']
    function SetPrivateData(Name: TGUID; DataSize: UINT; const pData: Pointer): HResult; stdcall;
    function SetPrivateDataInterface(Name: TGUID; const pUnknown: IUnknown): HResult; stdcall;
    function GetPrivateData(Name: TGUID; var pDataSize: UINT; out pData: POinter): HResult; stdcall;
    function GetParent(const riid: TGUID; out ppParent: Pointer): HResult; stdcall;
  end;

  { IDXGIDeviceSubObject }

  IDXGIDeviceSubObject = interface(IDXGIObject)
    ['{3d3e0379-f9de-4d58-bb6c-18d62992f1a6}']
    function GetDevice(const riid: TGUID; out ppDevice: pointer): HResult; stdcall;
  end;

  { TDXGI_SURFACE_DESC }

  TDXGI_SURFACE_DESC = record
    Width: UINT;
    Height: UINT;
    Format: TDXGI_FORMAT;
    SampleDesc: TDXGI_SAMPLE_DESC;
  end;

  PDXGI_SURFACE_DESC = ^TDXGI_SURFACE_DESC;

  TDXGI_USAGE = UINT;

  { TDXGI_FRAME_STATISTICS }

  TDXGI_FRAME_STATISTICS = record
    PresentCount: UINT;
    PresentRefreshCount: UINT;
    SyncRefreshCount: UINT;
    SyncQPCTime: LARGE_INTEGER;
    SyncGPUTime: LARGE_INTEGER;
  end;

  PDXGI_FRAME_STATISTICS = ^TDXGI_FRAME_STATISTICS;

  { TDXGI_MAPPED_RECT }

  TDXGI_MAPPED_RECT = record
    Pitch: integer;
    pBits: PBYTE;
  end;

  { IDXGISurface }

  IDXGISurface = interface(IDXGIDeviceSubObject)
    ['{cafcb56c-6ac3-4889-bf47-9e23bbd260ec}']
    function GetDesc(out pDesc: TDXGI_SURFACE_DESC): HResult; stdcall;
    function Map(out pLockedRect: TDXGI_MAPPED_RECT; MapFlags: UINT): HResult; stdcall;
    function Unmap(): HResult; stdcall;
  end;

  PIDXGISurface = ^IDXGISurface;

  { IDXGISurface1 }

  IDXGISurface1 = interface(IDXGISurface)
    ['{4AE63092-6327-4c1b-80AE-BFE12EA32B86}']
    function GetDC(Discard: longbool; out phdc: HDC): HResult; stdcall;
    function ReleaseDC(pDirtyRect: PRECT): HResult; stdcall;
  end;

  IDXGIOutput = interface;

  TDXGI_MODE_SCANLINE_ORDER = (
    DXGI_MODE_SCANLINE_ORDER_UNSPECIFIED = 0,
    DXGI_MODE_SCANLINE_ORDER_PROGRESSIVE = 1,
    DXGI_MODE_SCANLINE_ORDER_UPPER_FIELD_FIRST = 2,
    DXGI_MODE_SCANLINE_ORDER_LOWER_FIELD_FIRST = 3
  );

  TDXGI_MODE_SCALING = (
    DXGI_MODE_SCALING_UNSPECIFIED = 0,
    DXGI_MODE_SCALING_CENTERED = 1,
    DXGI_MODE_SCALING_STRETCHED = 2
  );

  TDXGI_MODE_ROTATION = (
    DXGI_MODE_ROTATION_UNSPECIFIED = 0,
    DXGI_MODE_ROTATION_IDENTITY = 1,
    DXGI_MODE_ROTATION_ROTATE90 = 2,
    DXGI_MODE_ROTATION_ROTATE180 = 3,
    DXGI_MODE_ROTATION_ROTATE270 = 4
  );

  { TDXGI_ADAPTER_DESC }

  TDXGI_ADAPTER_DESC = record
    Description: array [0.. 127] of widechar;
    VendorId: UINT;
    DeviceId: UINT;
    SubSysId: UINT;
    Revision: UINT;
    DedicatedVideoMemory: SIZE_T;
    DedicatedSystemMemory: SIZE_T;
    SharedSystemMemory: SIZE_T;
    AdapterLuid: TLUID;
  end;

  { TDXGI_OUTPUT_DESC }

  TDXGI_OUTPUT_DESC = record
    DeviceName: array [0.. 31] of widechar;
    DesktopCoordinates: TRECT;
    AttachedToDesktop: longbool;
    Rotation: TDXGI_MODE_ROTATION;
    Monitor: HMONITOR;
  end;

  PDXGI_OUTPUT_DESC = ^TDXGI_OUTPUT_DESC;

  { TDXGI_SHARED_RESOURCE }

  TDXGI_SHARED_RESOURCE = record
    Handle: THANDLE;
  end;

  PDXGI_SHARED_RESOURCE = ^TDXGI_SHARED_RESOURCE;

  TDXGI_RESIDENCY = (
    DXGI_RESIDENCY_FULLY_RESIDENT = 1,
    DXGI_RESIDENCY_RESIDENT_IN_SHARED_MEMORY = 2,
    DXGI_RESIDENCY_EVICTED_TO_DISK = 3
  );

  PDXGI_RESIDENCY = ^TDXGI_RESIDENCY;

  TDXGI_ADAPTER_FLAG = (
    DXGI_ADAPTER_FLAG_NONE = 0,
    DXGI_ADAPTER_FLAG_REMOTE = 1,
    DXGI_ADAPTER_FLAG_SOFTWARE = 2,
    DXGI_ADAPTER_FLAG_FORCE_DWORD = $ffffffff
  );

  { TDXGI_ADAPTER_DESC1 }

  TDXGI_ADAPTER_DESC1 = record
    Description: array [0.. 127] of widechar;
    VendorId: UINT;
    DeviceId: UINT;
    SubSysId: UINT;
    Revision: UINT;
    DedicatedVideoMemory: SIZE_T;
    DedicatedSystemMemory: SIZE_T;
    SharedSystemMemory: SIZE_T;
    AdapterLuid: TLUID;
    Flags: UINT;
  end;

  { TDXGI_DISPLAY_COLOR_SPACE }

  TDXGI_DISPLAY_COLOR_SPACE = record
    PrimaryCoordinates: array [0..7, 0..1] of single;
    WhitePoints: array [0.. 15, 0..1] of single;
  end;

  { TDXGI_RGB }

  TDXGI_RGB = record
    Red: single;
    Green: single;
    Blue: single;
  end;

  { TDXGI_GAMMA_CONTROL }

  TDXGI_GAMMA_CONTROL = record
    Scale: TDXGI_RGB;
    Offset: TDXGI_RGB;
    GammaCurve: array [0.. 1024] of TDXGI_RGB;
  end;

  PDXGI_GAMMA_CONTROL = ^TDXGI_GAMMA_CONTROL;

  { TDXGI_GAMMA_CONTROL_CAPABILITIES }

  TDXGI_GAMMA_CONTROL_CAPABILITIES = record
    ScaleAndOffsetSupported: longbool;
    MaxConvertedValue: single;
    MinConvertedValue: single;
    NumGammaControlPoints: UINT;
    ControlPointPositions: array [0..1024] of single;
  end;

  PDXGI_GAMMA_CONTROL_CAPABILITIES = ^TDXGI_GAMMA_CONTROL_CAPABILITIES;

  { TDXGI_RATIONAL }

  TDXGI_RATIONAL = record
    Numerator: UINT;
    Denominator: UINT;
  end;

  PDXGI_RATIONAL = ^TDXGI_RATIONAL;

  { TDXGI_MODE_DESC }

  TDXGI_MODE_DESC = record
    Width: UINT;
    Height: UINT;
    RefreshRate: TDXGI_RATIONAL;
    Format: TDXGI_FORMAT;
    ScanlineOrdering: TDXGI_MODE_SCANLINE_ORDER;
    Scaling: TDXGI_MODE_SCALING;
  end;

  PDXGI_MODE_DESC = ^TDXGI_MODE_DESC;

  TDXGI_OFFER_RESOURCE_PRIORITY = (
    DXGI_OFFER_RESOURCE_PRIORITY_LOW = 1,
    DXGI_OFFER_RESOURCE_PRIORITY_NORMAL = Ord(DXGI_OFFER_RESOURCE_PRIORITY_LOW) + 1,
    DXGI_OFFER_RESOURCE_PRIORITY_HIGH = Ord(DXGI_OFFER_RESOURCE_PRIORITY_NORMAL) + 1
  );

  { IDXGIAdapter }

  IDXGIAdapter = interface(IDXGIObject)
    ['{2411e7e1-12ac-4ccf-bd14-9798e8534dc0}']
    function EnumOutputs(Output: UINT; out ppOutput: IDXGIOutput): HResult; stdcall;
    function GetDesc(out pDesc: TDXGI_ADAPTER_DESC): HResult; stdcall;
    function CheckInterfaceSupport(const InterfaceName: TGUID; out pUMDVersion: LARGE_INTEGER):
      HResult; stdcall;
  end;

  { IDXGIOutput }

  IDXGIOutput = interface(IDXGIObject)
    ['{ae02eedb-c735-4690-8d52-5a8dc20213aa}']
    function GetDesc(out pDesc: TDXGI_OUTPUT_DESC): HResult; stdcall;
    function GetDisplayModeList(EnumFormat: TDXGI_FORMAT; Flags: UINT; var pNumModes: UINT;
        pDesc: PDXGI_MODE_DESC): HResult; stdcall;
    function FindClosestMatchingMode(const pModeToMatch: PDXGI_MODE_DESC; out pClosestMatch: TDXGI_MODE_DESC;
        pConcernedDevice: IUnknown): HResult; stdcall;
    function WaitForVBlank(): HResult; stdcall;
    function TakeOwnership(pDevice: IUnknown; Exclusive: longbool): HResult; stdcall;
    procedure ReleaseOwnership(); stdcall;
    function GetGammaControlCapabilities(out pGammaCaps: TDXGI_GAMMA_CONTROL_CAPABILITIES): HResult; stdcall;
    function SetGammaControl(const pArray: PDXGI_GAMMA_CONTROL): HResult; stdcall;
    function GetGammaControl(out pArray: TDXGI_GAMMA_CONTROL): HResult; stdcall;
    function SetDisplaySurface(pScanoutSurface: IDXGISurface): HResult; stdcall;
    function GetDisplaySurfaceData(pDestination: IDXGISurface): HResult; stdcall;
    function GetFrameStatistics(out pStats: TDXGI_FRAME_STATISTICS): HResult; stdcall;
  end;

  PIDXGIOutput = ^IDXGIOutput;

  { IDXGIDevice }

  IDXGIDevice = interface(IDXGIObject)
    ['{54ec77fa-1377-44e6-8c32-88fd5f44c84c}']
    function GetAdapter(out pAdapter: IDXGIAdapter): HResult; stdcall;
    function CreateSurface(const pDesc: PDXGI_SURFACE_DESC; NumSurfaces: UINT; Usage: TDXGI_USAGE;
        const pSharedResource: PDXGI_SHARED_RESOURCE; out ppSurface: IDXGISurface): HResult; stdcall;
    function QueryResourceResidency(const ppResources: PIUnknown; out pResidencyStatus: PDXGI_RESIDENCY;
        NumResources: UINT): HResult; stdcall;
    function SetGPUThreadPriority(Priority: integer): HResult; stdcall;
    function GetGPUThreadPriority(out pPriority: integer): HResult; stdcall;
  end;

  { IDXGIResource }

  IDXGIResource = interface(IDXGIDeviceSubObject)
    ['{035f3ab4-482e-4e50-b41f-8a7f8bd8960b}']
    function GetSharedHandle(out pSharedHandle: THANDLE): HResult; stdcall;
    function GetUsage(out pUsage: TDXGI_USAGE): HResult; stdcall;
    function SetEvictionPriority(EvictionPriority: UINT): HResult; stdcall;
    function GetEvictionPriority(out pEvictionPriority: UINT): HResult; stdcall;
  end;

  PIDXGIResource = ^IDXGIResource;

  { IDXGIAdapter1 }

  IDXGIAdapter1 = interface(IDXGIAdapter)
    ['{29038f61-3839-4626-91fd-086879011a05}']
    function GetDesc1(out pDesc: TDXGI_ADAPTER_DESC1): HResult; stdcall;
  end;

  { IDXGIDevice1 }

  IDXGIDevice1 = interface(IDXGIDevice)
    ['{77db970f-6276-48ba-ba28-070143b4392c}']
    function SetMaximumFrameLatency(MaxLatency: UINT): HResult; stdcall;
    function GetMaximumFrameLatency(out pMaxLatency: UINT): HResult; stdcall;
  end;

  { IDXGIDevice2 }

  IDXGIDevice2 = interface(IDXGIDevice1)
    ['{05008617-fbfd-4051-a790-144884b4f6a9}']
    function OfferResources(NumResources: UINT; ppResources: PIDXGIResource;
        Priority: TDXGI_OFFER_RESOURCE_PRIORITY): HResult; stdcall;
    function ReclaimResources(NumResources: UINT; ppResources: PIDXGIResource;
        out pDiscarded: PBoolean): HResult; stdcall;
    function EnqueueSetEvent(hEvent: THANDLE): HResult; stdcall;
  end;

  { IDXGIDevice3 }

  IDXGIDevice3 = interface(IDXGIDevice2)
    ['{6007896c-3244-4afd-bf18-a6d3beda5023}']
    procedure Trim(); stdcall;
  end;

  PD2D1_EFFECT_FACTORY = function(out effectImpl: IUnknown): HResult; stdcall;

  { ID2D1Factory }

  ID2D1Factory = interface(IUnknown)
    ['{06152247-6f50-465a-9245-118bfd3b6007}']
    function ReloadSystemMetrics(): HResult; stdcall;
    procedure GetDesktopDpi(out dpiX: single; out dpiY: single); stdcall;
    function CreateRectangleGeometry(const rectangle: PD2D1_RECT_F;
      out rectangleGeometry: ID2D1RectangleGeometry): HResult; stdcall;
    function CreateRoundedRectangleGeometry(roundedRectangle: PD2D1_ROUNDED_RECT;
        out roundedRectangleGeometry: ID2D1RoundedRectangleGeometry): HResult;
        stdcall;
    function CreateEllipseGeometry(ellipse: PD2D1_ELLIPSE; out ellipseGeometry: ID2D1EllipseGeometry):
      HResult; stdcall;
    function CreateGeometryGroup(fillMode: TD2D1_FILL_MODE; geometries: PID2D1Geometry;
      geometriesCount: UINT32;
        out geometryGroup: ID2D1GeometryGroup): HResult; stdcall;
    function CreateTransformedGeometry(sourceGeometry: ID2D1Geometry; transform: PD2D1_MATRIX_3X2_F;
        out transformedGeometry: ID2D1TransformedGeometry): HResult; stdcall;
    function CreatePathGeometry(out pathGeometry: ID2D1PathGeometry): HResult; stdcall;
    function CreateStrokeStyle(const strokeStyleProperties: TD2D1_STROKE_STYLE_PROPERTIES; dashes: Psingle;
        dashesCount: UINT32; out strokeStyle: ID2D1StrokeStyle): HResult; stdcall;
    function CreateDrawingStateBlock(drawingStateDescription: PD2D1_DRAWING_STATE_DESCRIPTION;
        textRenderingParams: IDWriteRenderingParams; out drawingStateBlock: ID2D1DrawingStateBlock): HResult; stdcall;
    function CreateWicBitmapRenderTarget(target: IWICBitmap;
      const renderTargetProperties: TD2D1_RENDER_TARGET_PROPERTIES;
        out renderTarget: ID2D1RenderTarget): HResult; stdcall;
    function CreateHwndRenderTarget(const renderTargetProperties: TD2D1_RENDER_TARGET_PROPERTIES;
        const hwndRenderTargetProperties: TD2D1_HWND_RENDER_TARGET_PROPERTIES; out hwndRenderTarget: ID2D1HwndRenderTarget): HResult; stdcall;
    function CreateDxgiSurfaceRenderTarget(dxgiSurface: IDXGISurface;
      renderTargetProperties: PD2D1_RENDER_TARGET_PROPERTIES;
        out renderTarget: ID2D1RenderTarget): HResult; stdcall;
    function CreateDCRenderTarget(renderTargetProperties: PD2D1_RENDER_TARGET_PROPERTIES;
        out dcRenderTarget: ID2D1DCRenderTarget): HResult; stdcall;
  end;

  { ID2D1ColorContext }

  ID2D1ColorContext = interface(ID2D1Resource)
    ['{1c4820bb-5771-4518-a581-2fe4dd0ec657}']
    function GetColorSpace(): TD2D1_COLOR_SPACE; stdcall;
    function GetProfileSize(): UINT32; stdcall;
    function GetProfile(out profile: PBYTE; profileSize: UINT32): HResult; stdcall;
  end;

  TD2D1_DEVICE_CONTEXT_OPTIONS = (
    D2D1_DEVICE_CONTEXT_OPTIONS_NONE = 0,
    D2D1_DEVICE_CONTEXT_OPTIONS_ENABLE_MULTITHREADED_OPTIMIZATIONS = 1,
    D2D1_DEVICE_CONTEXT_OPTIONS_FORCE_DWORD = $ffffffff
  );

  ID2D1Device = interface;

  { TD2D1_EFFECT_INPUT_DESCRIPTION }

  TD2D1_EFFECT_INPUT_DESCRIPTION = record
    effect: ID2D1Effect;
    inputIndex: UINT32;
    inputRectangle: TD2D1_RECT_F;
  end;

  PD2D1_EFFECT_INPUT_DESCRIPTION = ^TD2D1_EFFECT_INPUT_DESCRIPTION;

  TD2D1_PRINT_FONT_SUBSET_MODE = (
    D2D1_PRINT_FONT_SUBSET_MODE_DEFAULT = 0,
    D2D1_PRINT_FONT_SUBSET_MODE_EACHPAGE = 1,
    D2D1_PRINT_FONT_SUBSET_MODE_NONE = 2,
    D2D1_PRINT_FONT_SUBSET_MODE_FORCE_DWORD = $ffffffff
  );

  { TD2D1_PRINT_CONTROL_PROPERTIES }

  TD2D1_PRINT_CONTROL_PROPERTIES = record
    fontSubset: TD2D1_PRINT_FONT_SUBSET_MODE;
    rasterDPI: single;
    colorSpace: TD2D1_COLOR_SPACE;
  end;

  PD2D1_PRINT_CONTROL_PROPERTIES = ^TD2D1_PRINT_CONTROL_PROPERTIES;

  PD2D1_PROPERTY_SET_FUNCTION = function(effect: IUnknown; Data: PBYTE; dataSize: UINT32): HResult; stdcall;
  PD2D1_PROPERTY_GET_FUNCTION = function(effect: IUnknown; out Data: PBYTE; dataSize: UINT32;
    out actualSize: UINT32): HResult; stdcall;

  { TD2D1_PROPERTY_BINDING }

  TD2D1_PROPERTY_BINDING = record
    propertyName: PWideChar;
    setFunction: PD2D1_PROPERTY_SET_FUNCTION;
    getFunction: PD2D1_PROPERTY_GET_FUNCTION;
  end;

  PD2D1_PROPERTY_BINDING = ^TD2D1_PROPERTY_BINDING;

  { ID2D1DeviceContext }

  ID2D1DeviceContext = interface(ID2D1RenderTarget)
    ['{e8f7fe7a-191c-466d-ad95-975678bda998}']
    function CreateBitmap(size: TD2D1_SIZE_U; sourceData: Pointer; pitch: UINT32;
      bitmapProperties: PD2D1_BITMAP_PROPERTIES1;
        out bitmap: ID2D1Bitmap1): HResult; stdcall; overload;
    function CreateBitmapFromWicBitmap(wicBitmapSource: IWICBitmapSource;
      bitmapProperties: PD2D1_BITMAP_PROPERTIES1;
        out bitmap: ID2D1Bitmap1): HResult; stdcall; overload;
    function CreateColorContext(space: TD2D1_COLOR_SPACE; profile: PBYTE; profileSize: UINT32;
        out colorContext: ID2D1ColorContext): HResult; stdcall;
    function CreateColorContextFromFilename(filename: PWideChar; out colorContext: ID2D1ColorContext):
      HResult; stdcall;
    function CreateColorContextFromWicColorContext(wicColorContext: IWICColorContext;
        out colorContext: ID2D1ColorContext): HResult; stdcall;
    function CreateBitmapFromDxgiSurface(surface: IDXGISurface;
      const bitmapProperties: TD2D1_BITMAP_PROPERTIES1;
        out bitmap: ID2D1Bitmap1): HResult; stdcall;
    function CreateEffect(effectId: TGUID; out effect: ID2D1Effect): HResult; stdcall;
    function CreateGradientStopCollection(straightAlphaGradientStops: PD2D1_GRADIENT_STOP;
        straightAlphaGradientStopsCount: UINT32; preInterpolationSpace: TD2D1_COLOR_SPACE;
        postInterpolationSpace: TD2D1_COLOR_SPACE; bufferPrecision: TD2D1_BUFFER_PRECISION; extendMode: TD2D1_EXTEND_MODE;
        colorInterpolationMode: TD2D1_COLOR_INTERPOLATION_MODE; out gradientStopCollection1: ID2D1GradientStopCollection1): HResult; stdcall; overload;
    function CreateImageBrush(image: ID2D1Image; imageBrushProperties: PD2D1_IMAGE_BRUSH_PROPERTIES;
        brushProperties: PD2D1_BRUSH_PROPERTIES; out imageBrush: ID2D1ImageBrush): HResult; stdcall;
    function CreateBitmapBrush(bitmap: ID2D1Bitmap; bitmapBrushProperties: PD2D1_BITMAP_BRUSH_PROPERTIES1;
        brushProperties: PD2D1_BRUSH_PROPERTIES; out bitmapBrush: ID2D1BitmapBrush1): HResult; stdcall; overload;
    function CreateCommandList(out commandList: ID2D1CommandList): HResult; stdcall;
    function IsDxgiFormatSupported(format: TDXGI_FORMAT): longbool; stdcall;
    function IsBufferPrecisionSupported(bufferPrecision: TD2D1_BUFFER_PRECISION): longbool; stdcall;
    function GetImageLocalBounds(image: ID2D1Image; out localBounds: TD2D1_RECT_F): HResult; stdcall;
    function GetImageWorldBounds(image: ID2D1Image; out worldBounds: TD2D1_RECT_F): HResult; stdcall;
    function GetGlyphRunWorldBounds(baselineOrigin: TD2D1_POINT_2F; glyphRun: PDWRITE_GLYPH_RUN;
        measuringMode: TDWRITE_MEASURING_MODE; out bounds: TD2D1_RECT_F): HResult; stdcall;
    procedure GetDevice(out device: ID2D1Device); stdcall;
    procedure SetTarget(image: ID2D1Image); stdcall;
    procedure GetTarget(out image: ID2D1Image); stdcall;
    procedure SetRenderingControls(renderingControls: PD2D1_RENDERING_CONTROLS); stdcall;
    procedure GetRenderingControls(out renderingControls: TD2D1_RENDERING_CONTROLS); stdcall;
    procedure SetPrimitiveBlend(primitiveBlend: TD2D1_PRIMITIVE_BLEND); stdcall;
    function GetPrimitiveBlend(): TD2D1_PRIMITIVE_BLEND; stdcall;
    procedure SetUnitMode(unitMode: TD2D1_UNIT_MODE); stdcall;
    function GetUnitMode(): TD2D1_UNIT_MODE; stdcall;
    procedure DrawGlyphRun(baselineOrigin: TD2D1_POINT_2F; glyphRun: PDWRITE_GLYPH_RUN;
        glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION; foregroundBrush: ID2D1Brush;
        measuringMode: TDWRITE_MEASURING_MODE = DWRITE_MEASURING_MODE_NATURAL); stdcall; overload;
    procedure DrawImage(image: ID2D1Image; targetOffset: PD2D1_POINT_2F = nil;
      imageRectangle: PD2D1_RECT_F = nil;
        interpolationMode: TD2D1_INTERPOLATION_MODE = D2D1_INTERPOLATION_MODE_LINEAR;
        compositeMode: TD2D1_COMPOSITE_MODE = D2D1_COMPOSITE_MODE_SOURCE_OVER); stdcall;
    procedure DrawGdiMetafile(gdiMetafile: ID2D1GdiMetafile; targetOffset: PD2D1_POINT_2F = nil); stdcall;
    procedure DrawBitmap(bitmap: ID2D1Bitmap; destinationRectangle: PD2D1_RECT_F; opacity: single;
        interpolationMode: TD2D1_INTERPOLATION_MODE; sourceRectangle: PD2D1_RECT_F = nil;
        perspectiveTransform: PD2D1_MATRIX_4X4_F = nil); stdcall; overload;
    procedure PushLayer(layerParameters: PD2D1_LAYER_PARAMETERS1; layer: ID2D1Layer); stdcall; overload;
    function InvalidateEffectInputRectangle(effect: ID2D1Effect; input: UINT32; inputRectangle: PD2D1_RECT_F):
      HResult; stdcall;
    function GetEffectInvalidRectangleCount(effect: ID2D1Effect; out rectangleCount: UINT32):
      HResult; stdcall;
    function GetEffectInvalidRectangles(effect: ID2D1Effect; out rectangles: PD2D1_RECT_F;
      rectanglesCount: UINT32): HResult; stdcall;
    function GetEffectRequiredInputRectangles(renderEffect: ID2D1Effect; renderImageRectangle: PD2D1_RECT_F;
        inputDescriptions: PD2D1_EFFECT_INPUT_DESCRIPTION; out requiredInputRects: PD2D1_RECT_F;
        inputCount: UINT32): HResult; stdcall;
    procedure FillOpacityMask(opacityMask: ID2D1Bitmap; brush: ID2D1Brush;
      destinationRectangle: PD2D1_RECT_F = nil;
        sourceRectangle: PD2D1_RECT_F = nil); stdcall; overload;
  end;

  { IPrintDocumentPackageTarget }

  IPrintDocumentPackageTarget = interface(IUnknown)
    ['{1b8efec4-3019-4c27-964e-367202156906}']
    function GetPackageTargetTypes(out targetCount: UINT32; out targetTypes: PGUID): HResult; stdcall;
    function GetPackageTarget(guidTargetType: TGUID; riid: TGUID; out ppvTarget: Pointer): HResult; stdcall;
    function Cancel(): HResult; stdcall;
  end;

  { ID2D1Device }

  ID2D1Device = interface(ID2D1Resource)
    ['{47dd575d-ac05-4cdd-8049-9b02cd16f44c}']
    function CreateDeviceContext(options: TD2D1_DEVICE_CONTEXT_OPTIONS;
      out deviceContext: ID2D1DeviceContext): HResult; stdcall;
    function CreatePrintControl(wicFactory: IWICImagingFactory; documentTarget: IPrintDocumentPackageTarget;
        printControlProperties: PD2D1_PRINT_CONTROL_PROPERTIES; out printControl: ID2D1PrintControl): HResult; stdcall;
    procedure SetMaximumTextureMemory(maximumInBytes: UINT64); stdcall;
    function GetMaximumTextureMemory(): UINT64; stdcall;
    procedure ClearResources(millisecondsSinceUse: UINT32 = 0); stdcall;
  end;

  { ID2D1Factory1 }

  ID2D1Factory1 = interface(ID2D1Factory)
    ['{bb12d362-daee-4b9a-aa1d-14ba401cfa1f}']
    function CreateDevice(dxgiDevice: IDXGIDevice; out d2dDevice: ID2D1Device): HResult; stdcall;
    function CreateStrokeStyle(strokeStyleProperties: PD2D1_STROKE_STYLE_PROPERTIES1; dashes: Psingle;
        dashesCount: UINT32; out strokeStyle: ID2D1StrokeStyle1): HResult; stdcall; overload;
    function CreatePathGeometry(out pathGeometry: ID2D1PathGeometry1): HResult; stdcall; overload;
    function CreateDrawingStateBlock(drawingStateDescription: PD2D1_DRAWING_STATE_DESCRIPTION1;
        textRenderingParams: IDWriteRenderingParams; out drawingStateBlock: ID2D1DrawingStateBlock1): HResult; stdcall; overload;
    function CreateGdiMetafile(metafileStream: IStream; out metafile: ID2D1GdiMetafile): HResult; stdcall;
    function RegisterEffectFromStream(classId: TGUID; propertyXml: IStream; bindings: PD2D1_PROPERTY_BINDING;
        bindingsCount: UINT32; effectFactory: PD2D1_EFFECT_FACTORY): HResult; stdcall;
    function RegisterEffectFromString(classId: TGUID; propertyXml: PWideChar;
      bindings: PD2D1_PROPERTY_BINDING;
        bindingsCount: UINT32; effectFactory: PD2D1_EFFECT_FACTORY): HResult; stdcall;
    function UnregisterEffect(classId: TGUID): HResult; stdcall;
    function GetRegisteredEffects(out effects: PGUID; effectsCount: UINT32; out effectsReturned: UINT32;
        out effectsRegistered: UINT32): HResult; stdcall;
    function GetEffectProperties(effectId: TGUID; out properties: ID2D1Properties): HResult; stdcall;
  end;

const
  COMPOSITIONOBJECT_READ = $0001;
  COMPOSITIONOBJECT_WRITE = $0002;

  COMPOSITIONOBJECT_ALL_ACCESS = (COMPOSITIONOBJECT_READ or COMPOSITIONOBJECT_WRITE);

  DCOMPOSITION_MAX_WAITFORCOMPOSITORCLOCK_OBJECTS = 32;

  COMPOSITION_STATS_MAX_TARGETS = 256;

type

  _LUID = record
    case integer of
      0: (
          LowPart: DWORD;
          HighPart: LONG);
      1: (Value: ULONG64)
  end;

  TLUID = _LUID;
  PLUID = ^TLUID;

  TDCOMPOSITION_BITMAP_INTERPOLATION_MODE = (
    DCOMPOSITION_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR = 0,
    DCOMPOSITION_BITMAP_INTERPOLATION_MODE_LINEAR = 1,
    DCOMPOSITION_BITMAP_INTERPOLATION_MODE_INHERIT = $ffffffff
  );

  PDCOMPOSITION_BITMAP_INTERPOLATION_MODE = ^TDCOMPOSITION_BITMAP_INTERPOLATION_MODE;

  TDCOMPOSITION_BORDER_MODE = (
    DCOMPOSITION_BORDER_MODE_SOFT = 0,
    DCOMPOSITION_BORDER_MODE_HARD = 1,
    DCOMPOSITION_BORDER_MODE_INHERIT = $ffffffff
  );

  PDCOMPOSITION_BORDER_MODE = ^TDCOMPOSITION_BORDER_MODE;

  TDCOMPOSITION_COMPOSITE_MODE = (
    DCOMPOSITION_COMPOSITE_MODE_SOURCE_OVER = 0,
    DCOMPOSITION_COMPOSITE_MODE_DESTINATION_INVERT = 1,
    DCOMPOSITION_COMPOSITE_MODE_MIN_BLEND = 2,
    DCOMPOSITION_COMPOSITE_MODE_INHERIT = $ffffffff
  );

  PDCOMPOSITION_COMPOSITE_MODE = ^TDCOMPOSITION_COMPOSITE_MODE;

  TDCOMPOSITION_BACKFACE_VISIBILITY = (
    DCOMPOSITION_BACKFACE_VISIBILITY_VISIBLE = 0,
    DCOMPOSITION_BACKFACE_VISIBILITY_HIDDEN = 1,
    DCOMPOSITION_BACKFACE_VISIBILITY_INHERIT = $ffffffff
  );

  PDCOMPOSITION_BACKFACE_VISIBILITY = ^TDCOMPOSITION_BACKFACE_VISIBILITY;

  TDCOMPOSITION_OPACITY_MODE = (
    DCOMPOSITION_OPACITY_MODE_LAYER = 0,
    DCOMPOSITION_OPACITY_MODE_MULTIPLY = 1,
    DCOMPOSITION_OPACITY_MODE_INHERIT = $ffffffff
  );

  PDCOMPOSITION_OPACITY_MODE = ^TDCOMPOSITION_OPACITY_MODE;

  TDCOMPOSITION_DEPTH_MODE = (
    DCOMPOSITION_DEPTH_MODE_TREE = 0,
    DCOMPOSITION_DEPTH_MODE_SPATIAL = 1,
    DCOMPOSITION_DEPTH_MODE_SORTED = 3,
    DCOMPOSITION_DEPTH_MODE_INHERIT = $ffffffff
  );

  PDCOMPOSITION_DEPTH_MODE = ^TDCOMPOSITION_DEPTH_MODE;

  { TDCOMPOSITION_FRAME_STATISTICS }

  TDCOMPOSITION_FRAME_STATISTICS = record
    lastFrameTime: LARGE_INTEGER;
    currentCompositionRate: TDXGI_RATIONAL;
    currentTime: LARGE_INTEGER;
    timeFrequency: LARGE_INTEGER;
    nextEstimatedFrameTime: LARGE_INTEGER;
  end;

  PDCOMPOSITION_FRAME_STATISTICS = ^TDCOMPOSITION_FRAME_STATISTICS;

  TCOMPOSITION_FRAME_ID_TYPE = (
    COMPOSITION_FRAME_ID_CREATED = 0,
    COMPOSITION_FRAME_ID_CONFIRMED = 1,
    COMPOSITION_FRAME_ID_COMPLETED = 2
  );

  PCOMPOSITION_FRAME_ID_TYPE = ^TCOMPOSITION_FRAME_ID_TYPE;

  TCOMPOSITION_FRAME_ID = ULONG64;
  PCOMPOSITION_FRAME_ID = ^TCOMPOSITION_FRAME_ID;

  tagCOMPOSITION_FRAME_STATS = record
    startTime: uint64;
    targetTime: uint64;
    framePeriod: uint64;
  end;

  TCOMPOSITION_FRAME_STATS = tagCOMPOSITION_FRAME_STATS;
  PCOMPOSITION_FRAME_STATS = ^TCOMPOSITION_FRAME_STATS;

  tagCOMPOSITION_TARGET_ID = record
  public
    displayAdapterLuid: TLUID;
    renderAdapterLuid: TLUID;
    vidPnSourceId: UINT;
    vidPnTargetId: UINT;
    uniqueId: UINT;
  public
    class operator =(lhs: tagCOMPOSITION_TARGET_ID; rhs: tagCOMPOSITION_TARGET_ID): boolean;
  end;

  TCOMPOSITION_TARGET_ID = tagCOMPOSITION_TARGET_ID;
  PCOMPOSITION_TARGET_ID = ^TCOMPOSITION_TARGET_ID;

class operator tagCOMPOSITION_TARGET_ID.=(lhs: tagCOMPOSITION_TARGET_ID;
  rhs: tagCOMPOSITION_TARGET_ID): boolean;
begin
  Result := ((lhs.displayAdapterLuid.LowPart = rhs.displayAdapterLuid.LowPart) and
    (lhs.displayAdapterLuid.HighPart = rhs.displayAdapterLuid.HighPart) and (lhs.renderAdapterLuid.LowPart =
    rhs.renderAdapterLuid.LowPart) and (lhs.renderAdapterLuid.HighPart = rhs.renderAdapterLuid.HighPart) and
      (lhs.vidPnSourceId = rhs.vidPnSourceId) and (lhs.vidPnTargetId = rhs.vidPnTargetId) and
      ((lhs.uniqueId = rhs.uniqueId) or (lhs.uniqueId = 0) or (rhs.uniqueId = 0)));
end;

type

  tagCOMPOSITION_STATS = record
    presentCount: UINT;
    refreshCount: UINT;
    virtualRefreshCount: UINT;
    time: uint64;
  end;

  TCOMPOSITION_STATS = tagCOMPOSITION_STATS;
  PCOMPOSITION_STATS = ^TCOMPOSITION_STATS;

  tagCOMPOSITION_TARGET_STATS = record
    outstandingPresents: UINT;
    presentTime: uint64;
    vblankDuration: uint64;
    presentedStats: TCOMPOSITION_STATS;
    completedStats: TCOMPOSITION_STATS;
  end;

  TCOMPOSITION_TARGET_STATS = tagCOMPOSITION_TARGET_STATS;
  PCOMPOSITION_TARGET_STATS = ^TCOMPOSITION_TARGET_STATS;

  { IDCompositionSurface }

  IDCompositionSurface = interface(IUnknown)
    ['{bb8a4953-2c99-4f5a-96f5-4819027fa3ac}']
    function BeginDraw(updateRect: PRECT; iid: REFIID; out updateObject;
        updateOffset: PPOINT): HRESULT; stdcall;
    function EndDraw(): HRESULT; stdcall;
    function SuspendDraw(): HRESULT; stdcall;
    function ResumeDraw(): HRESULT; stdcall;
    function Scroll(scrollRect: PRECT; clipRect: PRECT; offsetX: int32;
        offsetY: int32): HRESULT; stdcall;
  end;

  { IDCompositionVirtualSurface }

  IDCompositionVirtualSurface = interface(IDCompositionSurface)
    ['{ae471c51-5f53-4a24-8d3e-d0c39c30b3f0}']
    function Resize(Width: UINT; Height: UINT): HRESULT; stdcall;
    function Trim(rectangles: PRECT; Count: UINT): HRESULT; stdcall;
  end;

  TDXGI_ALPHA_MODE = (
    DXGI_ALPHA_MODE_UNSPECIFIED = 0,
    DXGI_ALPHA_MODE_PREMULTIPLIED = 1,
    DXGI_ALPHA_MODE_STRAIGHT = 2,
    DXGI_ALPHA_MODE_IGNORE = 3,
    DXGI_ALPHA_MODE_FORCE_DWORD = $ffffffff
  );

  { IDCompositionSurfaceFactory }

  IDCompositionSurfaceFactory = interface(IUnknown)
    ['{e334bc12-3937-4e02-85eb-fcf4eb30d2c8}']
    function CreateSurface(Width: UINT; Height: UINT; pixelFormat: TDXGI_FORMAT;
        alphaMode: TDXGI_ALPHA_MODE; out surface: IDCompositionSurface): HRESULT; stdcall;
    function CreateVirtualSurface(initialWidth: UINT; initialHeight: UINT;
        pixelFormat: TDXGI_FORMAT; alphaMode: TDXGI_ALPHA_MODE;
        out virtualSurface: IDCompositionVirtualSurface): HRESULT; stdcall;
  end;

  IDCompositionAnimation = interface;
  PIDCompositionAnimation = ^IDCompositionAnimation;

  { IDCompositionAnimation }

  IDCompositionAnimation = interface(IUnknown)
    ['{cbfd91d9-51b2-45e4-b3de-d19ccfb863c5}']
    function Reset(): HRESULT; stdcall;
    function SetAbsoluteBeginTime(beginTime: LARGE_INTEGER): HRESULT; stdcall;
    function AddCubic(beginOffset: double; constantCoefficient: single;
      linearCoefficient: single; quadraticCoefficient: single;
      cubicCoefficient: single): HRESULT; stdcall;
    function AddSinusoidal(beginOffset: double; bias: single; amplitude: single;
        frequency: single; phase: single): HRESULT; stdcall;
    function AddRepeat(beginOffset: double; durationToRepeat: double): HRESULT; stdcall;
    function _End(endOffset: double; endValue: single): HRESULT; stdcall;
  end;

  IDCompositionVisual = interface;

  { IDCompositionTarget }

  IDCompositionTarget = interface(IUnknown)
    ['{eacdd04c-117e-4e17-88f4-d1b12b0e3d89}']
    function SetRoot(visual: IDCompositionVisual): HRESULT; stdcall;
  end;

  { IDCompositionClip }

  IDCompositionClip = interface(IUnknown)
    ['{64ac3703-9d3f-45ec-a109-7cac0e7a13a7}']
  end;

  { IDCompositionRectangleClip }

  IDCompositionRectangleClip = interface(IDCompositionClip)
    ['{9842ad7d-d9cf-4908-aed7-48b51da5e7c2}']
    function SetLeft(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetLeft(left: single): HRESULT; stdcall;
    function SetTop(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetTop(top: single): HRESULT; stdcall;
    function SetRight(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetRight(right: single): HRESULT; stdcall;
    function SetBottom(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBottom(bottom: single): HRESULT; stdcall;
    function SetTopLeftRadiusX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetTopLeftRadiusX(radius: single): HRESULT; stdcall;
    function SetTopLeftRadiusY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetTopLeftRadiusY(radius: single): HRESULT; stdcall;
    function SetTopRightRadiusX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetTopRightRadiusX(radius: single): HRESULT; stdcall;
    function SetTopRightRadiusY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetTopRightRadiusY(radius: single): HRESULT; stdcall;
    function SetBottomLeftRadiusX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBottomLeftRadiusX(radius: single): HRESULT; stdcall;
    function SetBottomLeftRadiusY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBottomLeftRadiusY(radius: single): HRESULT; stdcall;
    function SetBottomRightRadiusX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBottomRightRadiusX(radius: single): HRESULT; stdcall;
    function SetBottomRightRadiusY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBottomRightRadiusY(radius: single): HRESULT; stdcall;
  end;

  IDCompositionEffect = interface;
  IDCompositionTransform = interface;

  { IDCompositionVisual }

  IDCompositionVisual = interface(IUnknown)
    ['{4d93059d-097b-4651-9a60-f0f25116e2f3}']
    function SetOffsetX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetX(offsetX: single): HRESULT; stdcall;
    function SetOffsetY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetY(offsetY: single): HRESULT; stdcall;
    function SetTransform(matrix: TD2D_MATRIX_3X2_F): HRESULT; stdcall;
    function SetTransform(transform: IDCompositionTransform): HRESULT; stdcall;
    function SetTransformParent(visual: IDCompositionVisual): HRESULT; stdcall;
    function SetEffect(effect: IDCompositionEffect): HRESULT; stdcall;
    function SetBitmapInterpolationMode(interpolationMode: TDCOMPOSITION_BITMAP_INTERPOLATION_MODE):
      HRESULT; stdcall;
    function SetBorderMode(borderMode: TDCOMPOSITION_BORDER_MODE): HRESULT; stdcall;
    function SetClip(clip: IDCompositionClip): HRESULT; stdcall;
    function SetClip(constref rect: TD2D_RECT_F): HRESULT; stdcall;
    function SetContent(content: IUnknown): HRESULT; stdcall;
    function AddVisual(visual: IDCompositionVisual; insertAbove: BOOL;
        referenceVisual: IDCompositionVisual): HRESULT; stdcall;
    function RemoveVisual(visual: IDCompositionVisual): HRESULT; stdcall;
    function RemoveAllVisuals(): HRESULT; stdcall;
    function SetCompositeMode(compositeMode: TDCOMPOSITION_COMPOSITE_MODE): HRESULT; stdcall;
  end;

  { IDCompositionVisual2 }

  IDCompositionVisual2 = interface(IDCompositionVisual)
    ['{e8de1639-4331-4b26-bc5f-6a321d347a85}']
    function SetOpacityMode(mode: TDCOMPOSITION_OPACITY_MODE): HRESULT; stdcall;
    function SetBackFaceVisibility(visibility: TDCOMPOSITION_BACKFACE_VISIBILITY): HRESULT; stdcall;
  end;

  { IDCompositionVisualDebug }

  IDCompositionVisualDebug = interface(IDCompositionVisual2)
    ['{fed2b808-5eb4-43a0-aea3-35f65280f91b}']
    function EnableHeatMap(color: TD2D1_COLOR_F): HRESULT; stdcall;
    function DisableHeatMap(): HRESULT; stdcall;
    function EnableRedrawRegions(): HRESULT; stdcall;
    function DisableRedrawRegions(): HRESULT; stdcall;
  end;

  IDCompositionTransform3D = interface;

  { IDCompositionVisual3 }

  IDCompositionVisual3 = interface(IDCompositionVisualDebug)
    ['{2775f462-b6c1-4015-b0be-b3e7d6a4976d}']
    function SetDepthMode(mode: TDCOMPOSITION_DEPTH_MODE): HRESULT; stdcall;
    function SetOffsetZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetZ(offsetZ: single): HRESULT; stdcall;
    function SetOpacityAnimation(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOpacityValue(opacity: single): HRESULT; stdcall;
    function SetTransform(matrix: TD2D_MATRIX_4X4_F): HRESULT; stdcall;
    function SetTransform(transform: IDCompositionTransform3D): HRESULT; stdcall;
    function SetVisible(Visible: boolean): HRESULT; stdcall;
  end;

  { IDCompositionEffect }

  IDCompositionEffect = interface(IUnknown)
    ['{ec81b08f-bfcb-4e8d-b193-a915587999e8}']
  end;

  { IDCompositionTransform3D }

  IDCompositionTransform3D = interface(IDCompositionEffect)
    ['{71185722-246b-41f2-aad1-0443f7f4bfc2}']
  end;

  PIDCompositionTransform3D = ^IDCompositionTransform3D;

  { IDCompositionTransform }

  IDCompositionTransform = interface(IDCompositionTransform3D)
    ['{fd55faa7-37e0-4c20-95d2-9be45bc33f55}']
  end;

  PIDCompositionTransform = ^IDCompositionTransform;

  { IDCompositionTranslateTransform }

  IDCompositionTranslateTransform = interface(IDCompositionTransform)
    ['{06791122-C6F0-417d-8323-269E987F5954}']
    function SetOffsetX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetX(offsetX: single): HRESULT; stdcall;
    function SetOffsetY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetY(offsetY: single): HRESULT; stdcall;
  end;

  { IDCompositionScaleTransform }

  IDCompositionScaleTransform = interface(IDCompositionTransform)
    ['{71fde914-40ef-45ef-bd51-68b037c339f9}']
    function SetScaleX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetScaleX(scaleX: single): HRESULT; stdcall;
    function SetScaleY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetScaleY(scaleY: single): HRESULT; stdcall;
    function SetCenterX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterX(centerX: single): HRESULT; stdcall;
    function SetCenterY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterY(centerY: single): HRESULT; stdcall;
  end;

  { IDCompositionRotateTransform }

  IDCompositionRotateTransform = interface(IDCompositionTransform)
    ['{641ed83c-ae96-46c5-90dc-32774cc5c6d5}']
    function SetAngle(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAngle(angle: single): HRESULT; stdcall;
    function SetCenterX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterX(centerX: single): HRESULT; stdcall;
    function SetCenterY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterY(centerY: single): HRESULT; stdcall;
  end;

  { IDCompositionSkewTransform }

  IDCompositionSkewTransform = interface(IDCompositionTransform)
    ['{e57aa735-dcdb-4c72-9c61-0591f58889ee}']
    function SetAngleX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAngleX(angleX: single): HRESULT; stdcall;
    function SetAngleY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAngleY(angleY: single): HRESULT; stdcall;
    function SetCenterX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterX(centerX: single): HRESULT; stdcall;
    function SetCenterY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterY(centerY: single): HRESULT; stdcall;
  end;

  { IDCompositionMatrixTransform }

  IDCompositionMatrixTransform = interface(IDCompositionTransform)
    ['{16cdff07-c503-419c-83f2-0965c7af1fa6}']
    function SetMatrix(matrix: TD2D_MATRIX_3X2_F): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32; Value: single): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32;
        animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionEffectGroup }

  IDCompositionEffectGroup = interface(IDCompositionEffect)
    ['{a7929a74-e6b2-4bd6-8b95-4040119ca34d}']
    function SetOpacityAnimation(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOpacityValue(opacity: single): HRESULT; stdcall;
    function SetTransform3D(transform3D: IDCompositionTransform3D): HRESULT; stdcall;
  end;

  { IDCompositionTranslateTransform3D }

  IDCompositionTranslateTransform3D = interface(IDCompositionTransform3D)
    ['{91636d4b-9ba1-4532-aaf7-e3344994d788}']
    function SetOffsetX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetX(offsetX: single): HRESULT; stdcall;
    function SetOffsetY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetY(offsetY: single): HRESULT; stdcall;
    function SetOffsetZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetOffsetZ(offsetZ: single): HRESULT; stdcall;
  end;

  { IDCompositionScaleTransform3D }

  IDCompositionScaleTransform3D = interface(IDCompositionTransform3D)
    ['{2a9e9ead-364b-4b15-a7c4-a1997f78b389}']
    function SetScaleX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetScaleX(scaleX: single): HRESULT; stdcall;
    function SetScaleY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetScaleY(scaleY: single): HRESULT; stdcall;
    function SetScaleZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetScaleZ(scaleZ: single): HRESULT; stdcall;
    function SetCenterX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterX(centerX: single): HRESULT; stdcall;
    function SetCenterY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterY(centerY: single): HRESULT; stdcall;
    function SetCenterZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterZ(centerZ: single): HRESULT; stdcall;
  end;

  { IDCompositionRotateTransform3D }

  IDCompositionRotateTransform3D = interface(IDCompositionTransform3D)
    ['{d8f5b23f-d429-4a91-b55a-d2f45fd75b18}']
    function SetAngle(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAngle(angle: single): HRESULT; stdcall;
    function SetAxisX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAxisX(axisX: single): HRESULT; stdcall;
    function SetAxisY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAxisY(axisY: single): HRESULT; stdcall;
    function SetAxisZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAxisZ(axisZ: single): HRESULT; stdcall;
    function SetCenterX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterX(centerX: single): HRESULT; stdcall;
    function SetCenterY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterY(centerY: single): HRESULT; stdcall;
    function SetCenterZ(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCenterZ(centerZ: single): HRESULT; stdcall;
  end;

  { IDCompositionMatrixTransform3D }

  IDCompositionMatrixTransform3D = interface(IDCompositionTransform3D)
    ['{4b3363f0-643b-41b7-b6e0-ccf22d34467c}']
    function SetMatrix(matrix: TD3DMATRIX): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32; Value: single): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32;
        animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionDevice2 }

  IDCompositionDevice2 = interface(IUnknown)
    ['{75f6468d-1b8e-447c-9bc6-75fea80b5b25}']
    function Commit(): HRESULT; stdcall;
    function WaitForCommitCompletion(): HRESULT; stdcall;
    function GetFrameStatistics(statistics: PDCOMPOSITION_FRAME_STATISTICS): HRESULT; stdcall;
    function CreateVisual(out visual: IDCompositionVisual2): HRESULT; stdcall;
    function CreateSurfaceFactory(renderingDevice: IUnknown;
        out surfaceFactory: IDCompositionSurfaceFactory): HRESULT; stdcall;
    function CreateSurface(Width: UINT; Height: UINT; pixelFormat: TDXGI_FORMAT;
        alphaMode: TDXGI_ALPHA_MODE; out surface: IDCompositionSurface): HRESULT; stdcall;
    function CreateVirtualSurface(initialWidth: UINT; initialHeight: UINT;
        pixelFormat: TDXGI_FORMAT; alphaMode: TDXGI_ALPHA_MODE;
        out virtualSurface: IDCompositionVirtualSurface): HRESULT; stdcall;
    function CreateTranslateTransform(out translateTransform: IDCompositionTranslateTransform):
      HRESULT; stdcall;
    function CreateScaleTransform(out scaleTransform: IDCompositionScaleTransform): HRESULT; stdcall;
    function CreateRotateTransform(out rotateTransform: IDCompositionRotateTransform): HRESULT; stdcall;
    function CreateSkewTransform(out skewTransform: IDCompositionSkewTransform): HRESULT; stdcall;
    function CreateMatrixTransform(out matrixTransform: IDCompositionMatrixTransform): HRESULT; stdcall;
    function CreateTransformGroup(transforms: PIDCompositionTransform; elements: UINT;
        out transformGroup: IDCompositionTransform): HRESULT; stdcall;
    function CreateTranslateTransform3D(out translateTransform3D: IDCompositionTranslateTransform3D):
      HRESULT; stdcall;
    function CreateScaleTransform3D(out scaleTransform3D: IDCompositionScaleTransform3D): HRESULT; stdcall;
    function CreateRotateTransform3D(out rotateTransform3D: IDCompositionRotateTransform3D): HRESULT; stdcall;
    function CreateMatrixTransform3D(out matrixTransform3D: IDCompositionMatrixTransform3D): HRESULT; stdcall;
    function CreateTransform3DGroup(transforms3D: PIDCompositionTransform3D; elements: UINT;
        out transform3DGroup: IDCompositionTransform3D): HRESULT; stdcall;
    function CreateEffectGroup(out effectGroup: IDCompositionEffectGroup): HRESULT; stdcall;
    function CreateRectangleClip(out clip: IDCompositionRectangleClip): HRESULT; stdcall;
    function CreateAnimation(out animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionDesktopDevice }

  IDCompositionDesktopDevice = interface(IDCompositionDevice2)
    ['{5f4633fe-1e08-4cb8-8c75-ce24333f5602}']
    function CreateTargetForHwnd(hwnd: HWND; topmost: BOOL;
        out target: IDCompositionTarget): HRESULT; stdcall;
    function CreateSurfaceFromHandle(handle: HANDLE; out surface: IUnknown): HRESULT; stdcall;
    function CreateSurfaceFromHwnd(hwnd: HWND; out surface: IUnknown): HRESULT; stdcall;
  end;

  { IDCompositionFilterEffect }

  IDCompositionFilterEffect = interface(IDCompositionEffect)
    ['{30C421D5-8CB2-4E9F-B133-37BE270D4AC2}']
    function SetInput(index: UINT; input: IUnknown; flags: UINT): HRESULT; stdcall;
  end;

  { IDCompositionGaussianBlurEffect }

  IDCompositionGaussianBlurEffect = interface(IDCompositionFilterEffect)
    ['{45d4d0b7-1bd4-454e-8894-2bfa68443033}']
    function SetStandardDeviation(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetStandardDeviation(amount: single): HRESULT; stdcall;
    function SetBorderMode(mode: TD2D1_BORDER_MODE): HRESULT; stdcall;
  end;

  { IDCompositionBrightnessEffect }

  IDCompositionBrightnessEffect = interface(IDCompositionFilterEffect)
    ['{6027496e-cb3a-49ab-934f-d798da4f7da6}']
    function SetWhitePoint(whitePoint: TD2D1_VECTOR_2F): HRESULT; stdcall;
    function SetBlackPoint(blackPoint: TD2D1_VECTOR_2F): HRESULT; stdcall;
    function SetWhitePointX(whitePointX: single): HRESULT; stdcall;
    function SetWhitePointX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetWhitePointY(whitePointY: single): HRESULT; stdcall;
    function SetWhitePointY(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlackPointX(blackPointX: single): HRESULT; stdcall;
    function SetBlackPointX(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlackPointY(blackPointY: single): HRESULT; stdcall;
    function SetBlackPointY(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionColorMatrixEffect }

  IDCompositionColorMatrixEffect = interface(IDCompositionFilterEffect)
    ['{c1170a22-3ce2-4966-90d4-55408bfc84c4}']
    function SetMatrix(matrix: TD2D1_MATRIX_5X4_F): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32; Value: single): HRESULT; stdcall;
    function SetMatrixElement(row: int32; column: int32;
        animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAlphaMode(mode: TD2D1_COLORMATRIX_ALPHA_MODE): HRESULT; stdcall;
    function SetClampOutput(clamp: boolean): HRESULT; stdcall;
  end;

  { IDCompositionShadowEffect }

  IDCompositionShadowEffect = interface(IDCompositionFilterEffect)
    ['{4ad18ac0-cfd2-4c2f-bb62-96e54fdb6879}']
    function SetStandardDeviation(amount: single): HRESULT; stdcall;
    function SetStandardDeviation(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetColor(color: TD2D1_VECTOR_4F): HRESULT; stdcall;
    function SetRed(amount: single): HRESULT; stdcall;
    function SetRed(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetGreen(amount: single): HRESULT; stdcall;
    function SetGreen(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlue(amount: single): HRESULT; stdcall;
    function SetBlue(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAlpha(amount: single): HRESULT; stdcall;
    function SetAlpha(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionHueRotationEffect }

  IDCompositionHueRotationEffect = interface(IDCompositionFilterEffect)
    ['{6db9f920-0770-4781-b0c6-381912f9d167}']
    function SetAngle(amountDegrees: single): HRESULT; stdcall;
    function SetAngle(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionSaturationEffect }

  IDCompositionSaturationEffect = interface(IDCompositionFilterEffect)
    ['{a08debda-3258-4fa4-9f16-9174d3fe93b1}']
    function SetSaturation(ratio: single): HRESULT; stdcall;
    function SetSaturation(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionTurbulenceEffect }

  IDCompositionTurbulenceEffect = interface(IDCompositionFilterEffect)
    ['{a6a55bda-c09c-49f3-9193-a41922c89715}']
    function SetOffset(offset: TD2D1_VECTOR_2F): HRESULT; stdcall;
    function SetBaseFrequency(frequency: TD2D1_VECTOR_2F): HRESULT; stdcall;
    function SetSize(size: TD2D1_VECTOR_2F): HRESULT; stdcall;
    function SetNumOctaves(numOctaves: UINT): HRESULT; stdcall;
    function SetSeed(seed: UINT): HRESULT; stdcall;
    function SetNoise(noise: TD2D1_TURBULENCE_NOISE): HRESULT; stdcall;
    function SetStitchable(stitchable: boolean): HRESULT; stdcall;
  end;

  { IDCompositionLinearTransferEffect }

  IDCompositionLinearTransferEffect = interface(IDCompositionFilterEffect)
    ['{4305ee5b-c4a0-4c88-9385-67124e017683}']
    function SetRedYIntercept(redYIntercept: single): HRESULT; stdcall;
    function SetRedYIntercept(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetRedSlope(redSlope: single): HRESULT; stdcall;
    function SetRedSlope(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetRedDisable(redDisable: boolean): HRESULT; stdcall;
    function SetGreenYIntercept(greenYIntercept: single): HRESULT; stdcall;
    function SetGreenYIntercept(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetGreenSlope(greenSlope: single): HRESULT; stdcall;
    function SetGreenSlope(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetGreenDisable(greenDisable: boolean): HRESULT; stdcall;
    function SetBlueYIntercept(blueYIntercept: single): HRESULT; stdcall;
    function SetBlueYIntercept(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlueSlope(blueSlope: single): HRESULT; stdcall;
    function SetBlueSlope(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlueDisable(blueDisable: boolean): HRESULT; stdcall;
    function SetAlphaYIntercept(alphaYIntercept: single): HRESULT; stdcall;
    function SetAlphaYIntercept(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAlphaSlope(alphaSlope: single): HRESULT; stdcall;
    function SetAlphaSlope(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAlphaDisable(alphaDisable: boolean): HRESULT; stdcall;
    function SetClampOutput(clampOutput: boolean): HRESULT; stdcall;
  end;

  { IDCompositionTableTransferEffect }

  IDCompositionTableTransferEffect = interface(IDCompositionFilterEffect)
    ['{9b7e82e2-69c5-4eb4-a5f5-a7033f5132cd}']
    function SetRedTable(tableValues: Psingle; Count: UINT): HRESULT; stdcall;
    function SetGreenTable(tableValues: Psingle; Count: UINT): HRESULT; stdcall;
    function SetBlueTable(tableValues: Psingle; Count: UINT): HRESULT; stdcall;
    function SetAlphaTable(tableValues: Psingle; Count: UINT): HRESULT; stdcall;
    function SetRedDisable(redDisable: boolean): HRESULT; stdcall;
    function SetGreenDisable(greenDisable: boolean): HRESULT; stdcall;
    function SetBlueDisable(blueDisable: boolean): HRESULT; stdcall;
    function SetAlphaDisable(alphaDisable: boolean): HRESULT; stdcall;
    function SetClampOutput(clampOutput: boolean): HRESULT; stdcall;
    function SetRedTableValue(index: UINT; Value: single): HRESULT; stdcall;
    function SetRedTableValue(index: UINT; animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetGreenTableValue(index: UINT; Value: single): HRESULT; stdcall;
    function SetGreenTableValue(index: UINT; animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetBlueTableValue(index: UINT; Value: single): HRESULT; stdcall;
    function SetBlueTableValue(index: UINT; animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetAlphaTableValue(index: UINT; Value: single): HRESULT; stdcall;
    function SetAlphaTableValue(index: UINT; animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionCompositeEffect }

  IDCompositionCompositeEffect = interface(IDCompositionFilterEffect)
    ['{576616c0-a231-494d-a38d-00fd5ec4db46}']
    function SetMode(mode: TD2D1_COMPOSITE_MODE): HRESULT; stdcall;
  end;

  { IDCompositionBlendEffect }

  IDCompositionBlendEffect = interface(IDCompositionFilterEffect)
    ['{33ecdc0a-578a-4a11-9c14-0cb90517f9c5}']
    function SetMode(mode: TD2D1_BLEND_MODE): HRESULT; stdcall;
  end;

  { IDCompositionArithmeticCompositeEffect }

  IDCompositionArithmeticCompositeEffect = interface(IDCompositionFilterEffect)
    ['{3b67dfa8-e3dd-4e61-b640-46c2f3d739dc}']
    function SetCoefficients(coefficients: TD2D1_VECTOR_4F): HRESULT; stdcall;
    function SetClampOutput(clampoutput: boolean): HRESULT; stdcall;
    function SetCoefficient1(Coeffcient1: single): HRESULT; stdcall;
    function SetCoefficient1(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCoefficient2(Coefficient2: single): HRESULT; stdcall;
    function SetCoefficient2(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCoefficient3(Coefficient3: single): HRESULT; stdcall;
    function SetCoefficient3(animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetCoefficient4(Coefficient4: single): HRESULT; stdcall;
    function SetCoefficient4(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionAffineTransform2DEffect }

  IDCompositionAffineTransform2DEffect = interface(IDCompositionFilterEffect)
    ['{0b74b9e8-cdd6-492f-bbbc-5ed32157026d}']
    function SetInterpolationMode(interpolationMode: TD2D1_2DAFFINETRANSFORM_INTERPOLATION_MODE):
      HRESULT; stdcall;
    function SetBorderMode(borderMode: TD2D1_BORDER_MODE): HRESULT; stdcall;
    function SetTransformMatrix(transformMatrix: TD2D1_MATRIX_3X2_F): HRESULT; stdcall;
    function SetTransformMatrixElement(row: int32; column: int32; Value: single): HRESULT; stdcall;
    function SetTransformMatrixElement(row: int32; column: int32;
        animation: IDCompositionAnimation): HRESULT; stdcall;
    function SetSharpness(sharpness: single): HRESULT; stdcall;
    function SetSharpness(animation: IDCompositionAnimation): HRESULT; stdcall;
  end;

  { IDCompositionDevice3 }

  IDCompositionDevice3 = interface(IDCompositionDevice2)
    ['{0987cb06-f916-48bf-8d35-ce7641781bd9}']
    function CreateGaussianBlurEffect(out gaussianBlurEffect: IDCompositionGaussianBlurEffect):
      HRESULT; stdcall;
    function CreateBrightnessEffect(out brightnessEffect: IDCompositionBrightnessEffect): HRESULT; stdcall;
    function CreateColorMatrixEffect(out colorMatrixEffect: IDCompositionColorMatrixEffect): HRESULT; stdcall;
    function CreateShadowEffect(out shadowEffect: IDCompositionShadowEffect): HRESULT; stdcall;
    function CreateHueRotationEffect(out hueRotationEffect: IDCompositionHueRotationEffect): HRESULT; stdcall;
    function CreateSaturationEffect(out saturationEffect: IDCompositionSaturationEffect): HRESULT; stdcall;
    function CreateTurbulenceEffect(out turbulenceEffect: IDCompositionTurbulenceEffect): HRESULT; stdcall;
    function CreateLinearTransferEffect(out linearTransferEffect: IDCompositionLinearTransferEffect):
      HRESULT; stdcall;
    function CreateTableTransferEffect(out tableTransferEffect: IDCompositionTableTransferEffect):
      HRESULT; stdcall;
    function CreateCompositeEffect(out compositeEffect: IDCompositionCompositeEffect): HRESULT; stdcall;
    function CreateBlendEffect(out blendEffect: IDCompositionBlendEffect): HRESULT; stdcall;
    function CreateArithmeticCompositeEffect(
      out arithmeticCompositeEffect: IDCompositionArithmeticCompositeEffect): HRESULT; stdcall;
    function CreateAffineTransform2DEffect(out affineTransform2dEffect: IDCompositionAffineTransform2DEffect):
      HRESULT; stdcall;
  end;

  TDXGI_SWAP_EFFECT = (
    DXGI_SWAP_EFFECT_DISCARD = 0,
    DXGI_SWAP_EFFECT_SEQUENTIAL = 1,
    DXGI_SWAP_EFFECT_FLIP_SEQUENTIAL = 3,
    DXGI_SWAP_EFFECT_FLIP_DISCARD = 4
  );

  TDXGI_SWAP_CHAIN_FLAG = (
    DXGI_SWAP_CHAIN_FLAG_NONPREROTATED = 1,
    DXGI_SWAP_CHAIN_FLAG_ALLOW_MODE_SWITCH = 2,
    DXGI_SWAP_CHAIN_FLAG_GDI_COMPATIBLE = 4,
    DXGI_SWAP_CHAIN_FLAG_RESTRICTED_CONTENT = 8,
    DXGI_SWAP_CHAIN_FLAG_RESTRICT_SHARED_RESOURCE_DRIVER = 16,
    DXGI_SWAP_CHAIN_FLAG_DISPLAY_ONLY = 32,
    DXGI_SWAP_CHAIN_FLAG_FRAME_LATENCY_WAITABLE_OBJECT = 64,
    DXGI_SWAP_CHAIN_FLAG_FOREGROUND_LAYER = 128,
    DXGI_SWAP_CHAIN_FLAG_FULLSCREEN_VIDEO = 256,
    DXGI_SWAP_CHAIN_FLAG_YUV_VIDEO = 512,
    DXGI_SWAP_CHAIN_FLAG_HW_PROTECTED = 1024,
    DXGI_SWAP_CHAIN_FLAG_ALLOW_TEARING = 2048,
    DXGI_SWAP_CHAIN_FLAG_RESTRICTED_TO_ALL_HOLOGRAPHIC_DISPLAYS = 4096
  );

  { TDXGI_SWAP_CHAIN_DESC }

  TDXGI_SWAP_CHAIN_DESC = record
    BufferDesc: TDXGI_MODE_DESC;
    SampleDesc: TDXGI_SAMPLE_DESC;
    BufferUsage: TDXGI_USAGE;
    BufferCount: UINT;
    OutputWindow: HWND;
    Windowed: longbool;
    SwapEffect: TDXGI_SWAP_EFFECT;
    Flags: UINT;
  end;

  PDXGI_SWAP_CHAIN_DESC = ^TDXGI_SWAP_CHAIN_DESC;

  { IDXGISwapChain }

  IDXGISwapChain = interface(IDXGIDeviceSubObject)
    ['{310d36a0-d2e7-4c0a-aa04-6a9d23b8886a}']
    function Present(SyncInterval: UINT; Flags: UINT): HRESULT; stdcall;
    function GetBuffer(Buffer: UINT; riid: REFIID; out ppSurface): HRESULT; stdcall;
    function SetFullscreenState(Fullscreen: boolean; pTarget: IDXGIOutput): HRESULT; stdcall;
    function GetFullscreenState(pFullscreen: Pboolean; ppTarget: PIDXGIOutput): HRESULT; stdcall;
    function GetDesc(pDesc: PDXGI_SWAP_CHAIN_DESC): HRESULT; stdcall;
    function ResizeBuffers(BufferCount: UINT; Width: UINT; Height: UINT;
        NewFormat: TDXGI_FORMAT; SwapChainFlags: UINT): HRESULT; stdcall;
    function ResizeTarget(pNewTargetParameters: PDXGI_MODE_DESC): HRESULT; stdcall;
    function GetContainingOutput(out ppOutput: IDXGIOutput): HRESULT; stdcall;
    function GetFrameStatistics(pStats: PDXGI_FRAME_STATISTICS): HRESULT; stdcall;
    function GetLastPresentCount(pLastPresentCount: PUINT): HRESULT; stdcall;
  end;

  { IDXGIFactory }

  IDXGIFactory = interface(IDXGIObject)
    ['{7b7166ec-21c7-44ae-b21a-c9ae321ae369}']
    function EnumAdapters(Adapter: UINT; out ppAdapter: IDXGIAdapter): HRESULT; stdcall;
    function MakeWindowAssociation(WindowHandle: HWND; Flags: UINT): HRESULT; stdcall;
    function GetWindowAssociation(pWindowHandle: PHANDLE): HRESULT; stdcall;
    function CreateSwapChain(pDevice: IUnknown; pDesc: PDXGI_SWAP_CHAIN_DESC;
        out ppSwapChain: IDXGISwapChain): HRESULT; stdcall;
    function CreateSoftwareAdapter(Module: HMODULE; out ppAdapter: IDXGIAdapter): HRESULT; stdcall;
  end;

  { IDXGIFactory1 }

  IDXGIFactory1 = interface(IDXGIFactory)
    ['{770aae78-f26f-4dba-a829-253c83d1b387}']
    function EnumAdapters1(Adapter: UINT; out ppAdapter: IDXGIAdapter1): HRESULT; stdcall;
    function IsCurrent(): boolean; stdcall;
  end;

  TDXGI_SCALING = (
    DXGI_SCALING_STRETCH = 0,
    DXGI_SCALING_NONE = 1,
    DXGI_SCALING_ASPECT_RATIO_STRETCH = 2
  );

  { TDXGI_SWAP_CHAIN_DESC1 }

  TDXGI_SWAP_CHAIN_DESC1 = record
    Width: UINT;
    Height: UINT;
    Format: TDXGI_FORMAT;
    Stereo: boolean;
    SampleDesc: TDXGI_SAMPLE_DESC;
    BufferUsage: TDXGI_USAGE;
    BufferCount: UINT;
    Scaling: TDXGI_SCALING;
    SwapEffect: TDXGI_SWAP_EFFECT;
    AlphaMode: TDXGI_ALPHA_MODE;
    Flags: UINT;
  end;

  PDXGI_SWAP_CHAIN_DESC1 = ^TDXGI_SWAP_CHAIN_DESC1;

  { TDXGI_SWAP_CHAIN_FULLSCREEN_DESC }

  TDXGI_SWAP_CHAIN_FULLSCREEN_DESC = record
    RefreshRate: TDXGI_RATIONAL;
    ScanlineOrdering: TDXGI_MODE_SCANLINE_ORDER;
    Scaling: TDXGI_MODE_SCALING;
    Windowed: longbool;
  end;

  PDXGI_SWAP_CHAIN_FULLSCREEN_DESC = ^TDXGI_SWAP_CHAIN_FULLSCREEN_DESC;

  TDXGI_RGBA = TD3DCOLORVALUE;
  PDXGI_RGBA = ^TDXGI_RGBA;

  { TDXGI_PRESENT_PARAMETERS }

  TDXGI_PRESENT_PARAMETERS = record
    DirtyRectsCount: UINT;
    pDirtyRects: PRECT;
    pScrollRect: PRECT;
    pScrollOffset: PPOINT;
  end;

  PDXGI_PRESENT_PARAMETERS = ^TDXGI_PRESENT_PARAMETERS;

  { IDXGISwapChain1 }

  IDXGISwapChain1 = interface(IDXGISwapChain)
    ['{790a45f7-0d42-4876-983a-0a55cfe6f4aa}']
    function GetDesc1(out pDesc: TDXGI_SWAP_CHAIN_DESC1): HResult; stdcall;
    function GetFullscreenDesc(out pDesc: TDXGI_SWAP_CHAIN_FULLSCREEN_DESC): HResult; stdcall;
    function GetHwnd(out pHwnd: HWND): HResult; stdcall;
    function GetCoreWindow(refiid: TGUID; out ppUnk: pointer): HResult; stdcall;
    function Present1(SyncInterval: UINT; PresentFlags: UINT;
        pPresentParameters: PDXGI_PRESENT_PARAMETERS): HResult; stdcall;
    function IsTemporaryMonoSupported(): longbool; stdcall;
    function GetRestrictToOutput(out ppRestrictToOutput: IDXGIOutput): HResult; stdcall;
    function SetBackgroundColor(pColor: PDXGI_RGBA): HResult; stdcall;
    function GetBackgroundColor(out pColor: TDXGI_RGBA): HResult; stdcall;
    function SetRotation(Rotation: TDXGI_MODE_ROTATION): HResult; stdcall;
    function GetRotation(out pRotation: TDXGI_MODE_ROTATION): HResult; stdcall;
  end;

  { TDXGI_MATRIX_3X2_F }

  TDXGI_MATRIX_3X2_F = record
    _11: single;
    _12: single;
    _21: single;
    _22: single;
    _31: single;
    _32: single;
  end;

  PDXGI_MATRIX_3X2_F = ^TDXGI_MATRIX_3X2_F;

  { IDXGISwapChain2 }

  IDXGISwapChain2 = interface(IDXGISwapChain1)
    ['{a8be2ac4-199f-4946-b331-79599fb98de7}']
    function SetSourceSize(Width: UINT; Height: UINT): HRESULT; stdcall;
    function GetSourceSize(pWidth: PUINT; pHeight: PUINT): HRESULT; stdcall;
    function SetMaximumFrameLatency(MaxLatency: UINT): HRESULT; stdcall;
    function GetMaximumFrameLatency(pMaxLatency: PUINT): HRESULT; stdcall;

    function GetFrameLatencyWaitableObject(): HANDLE; stdcall;

    function SetMatrixTransform(pMatrix: PDXGI_MATRIX_3X2_F): HRESULT; stdcall;
    function GetMatrixTransform(pMatrix: PDXGI_MATRIX_3X2_F): HRESULT; stdcall;
  end;

  TDXGI_SWAP_CHAIN_COLOR_SPACE_SUPPORT_FLAG = (
    DXGI_SWAP_CHAIN_COLOR_SPACE_SUPPORT_FLAG_PRESENT = $1,
    DXGI_SWAP_CHAIN_COLOR_SPACE_SUPPORT_FLAG_OVERLAY_PRESENT = $2
  );

  PDXGI_SWAP_CHAIN_COLOR_SPACE_SUPPORT_FLAG = ^TDXGI_SWAP_CHAIN_COLOR_SPACE_SUPPORT_FLAG;

  TDXGI_COLOR_SPACE_TYPE = (
    DXGI_COLOR_SPACE_RGB_FULL_G22_NONE_P709 = 0,
    DXGI_COLOR_SPACE_RGB_FULL_G10_NONE_P709 = 1,
    DXGI_COLOR_SPACE_RGB_STUDIO_G22_NONE_P709 = 2,
    DXGI_COLOR_SPACE_RGB_STUDIO_G22_NONE_P2020 = 3,
    DXGI_COLOR_SPACE_RESERVED = 4,
    DXGI_COLOR_SPACE_YCBCR_FULL_G22_NONE_P709_X601 = 5,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G22_LEFT_P601 = 6,
    DXGI_COLOR_SPACE_YCBCR_FULL_G22_LEFT_P601 = 7,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G22_LEFT_P709 = 8,
    DXGI_COLOR_SPACE_YCBCR_FULL_G22_LEFT_P709 = 9,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G22_LEFT_P2020 = 10,
    DXGI_COLOR_SPACE_YCBCR_FULL_G22_LEFT_P2020 = 11,
    DXGI_COLOR_SPACE_RGB_FULL_G2084_NONE_P2020 = 12,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G2084_LEFT_P2020 = 13,
    DXGI_COLOR_SPACE_RGB_STUDIO_G2084_NONE_P2020 = 14,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G22_TOPLEFT_P2020 = 15,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G2084_TOPLEFT_P2020 = 16,
    DXGI_COLOR_SPACE_RGB_FULL_G22_NONE_P2020 = 17,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_GHLG_TOPLEFT_P2020 = 18,
    DXGI_COLOR_SPACE_YCBCR_FULL_GHLG_TOPLEFT_P2020 = 19,
    DXGI_COLOR_SPACE_RGB_STUDIO_G24_NONE_P709 = 20,
    DXGI_COLOR_SPACE_RGB_STUDIO_G24_NONE_P2020 = 21,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G24_LEFT_P709 = 22,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G24_LEFT_P2020 = 23,
    DXGI_COLOR_SPACE_YCBCR_STUDIO_G24_TOPLEFT_P2020 = 24,
    DXGI_COLOR_SPACE_CUSTOM = longint($FFFFFFFF)
  );

  PDXGI_COLOR_SPACE_TYPE = ^TDXGI_COLOR_SPACE_TYPE;

  { IDXGISwapChain3 }

  IDXGISwapChain3 = interface(IDXGISwapChain2)
    ['{94d99bdb-f1f8-4ab0-b236-7da0170edab1}']
    function GetCurrentBackBufferIndex(): UINT; stdcall;
    function CheckColorSpaceSupport(ColorSpace: TDXGI_COLOR_SPACE_TYPE;
        pColorSpaceSupport: PUINT): HRESULT; stdcall;
    function SetColorSpace1(ColorSpace: TDXGI_COLOR_SPACE_TYPE): HRESULT; stdcall;
    function ResizeBuffers1(BufferCount: UINT; Width: UINT; Height: UINT;
        Format: TDXGI_FORMAT; SwapChainFlags: UINT; pCreationNodeMask: PUINT;
        ppPresentQueue: PIUnknown): HRESULT; stdcall;
  end;

  { IDXGIFactory2 }

  IDXGIFactory2 = interface(IDXGIFactory1)
    ['{50c83a1c-e072-4c48-87b0-3630fa36a6d0}']
    function IsWindowedStereoEnabled(): boolean; stdcall;
    function CreateSwapChainForHwnd(pDevice: IUnknown; hWnd: HWND;
        pDesc: PDXGI_SWAP_CHAIN_DESC1; pFullscreenDesc: PDXGI_SWAP_CHAIN_FULLSCREEN_DESC;
        pRestrictToOutput: IDXGIOutput; out ppSwapChain: IDXGISwapChain1): HRESULT; stdcall;
    function CreateSwapChainForCoreWindow(pDevice: IUnknown; pWindow: IUnknown;
        pDesc: PDXGI_SWAP_CHAIN_DESC1; pRestrictToOutput: IDXGIOutput;
        out ppSwapChain: IDXGISwapChain1): HRESULT; stdcall;
    function GetSharedResourceAdapterLuid(hResource: HANDLE; pLuid: PLUID): HRESULT; stdcall;
    function RegisterStereoStatusWindow(WindowHandle: HWND; wMsg: UINT;
        pdwCookie: PDWORD): HRESULT; stdcall;
    function RegisterStereoStatusEvent(hEvent: HANDLE; pdwCookie: PDWORD): HRESULT; stdcall;
    procedure UnregisterStereoStatus(dwCookie: DWORD); stdcall;
    function RegisterOcclusionStatusWindow(WindowHandle: HWND; wMsg: UINT;
        pdwCookie: PDWORD): HRESULT; stdcall;
    function RegisterOcclusionStatusEvent(hEvent: HANDLE; pdwCookie: PDWORD): HRESULT; stdcall;
    procedure UnregisterOcclusionStatus(dwCookie: DWORD); stdcall;
    function CreateSwapChainForComposition(pDevice: IUnknown; pDesc: PDXGI_SWAP_CHAIN_DESC1;
        pRestrictToOutput: IDXGIOutput; out ppSwapChain: IDXGISwapChain1): HRESULT; stdcall;
end;

  { IDXGIFactory3 }

  IDXGIFactory3 = interface(IDXGIFactory2)
    ['{25483823-cd46-4c7d-86ca-47aa95b837bd}']
    function GetCreationFlags(): UINT; stdcall;
  end;

  { IDXGIFactory4 }

  IDXGIFactory4 = interface(IDXGIFactory3)
    ['{1bc6ea02-ef36-464f-bf0c-21ca39e5168a}']
    function EnumAdapterByLuid(AdapterLuid: TLUID; riid: TGUID;
        out ppvAdapter): HRESULT; stdcall;
    function EnumWarpAdapter(riid: TGUID; out ppvAdapter): HRESULT; stdcall;
  end;

  TDXGI_FEATURE = (
    DXGI_FEATURE_PRESENT_ALLOW_TEARING = 0
  );

  PDXGI_FEATURE = ^TDXGI_FEATURE;

  { IDXGIFactory5 }

  IDXGIFactory5 = interface(IDXGIFactory4)
    ['{7632e1f5-ee65-4dca-87fd-84cd75f8838d}']
    function CheckFeatureSupport(Feature: TDXGI_FEATURE;
        pFeatureSupportData: pointer; FeatureSupportDataSize: UINT): HRESULT; stdcall;
  end;

  TDXGI_GPU_PREFERENCE = (
    DXGI_GPU_PREFERENCE_UNSPECIFIED = 0,
    DXGI_GPU_PREFERENCE_MINIMUM_POWER = Ord(DXGI_GPU_PREFERENCE_UNSPECIFIED) + 1,
    DXGI_GPU_PREFERENCE_HIGH_PERFORMANCE = Ord(DXGI_GPU_PREFERENCE_MINIMUM_POWER) + 1
  );

  PDXGI_GPU_PREFERENCE = ^TDXGI_GPU_PREFERENCE;

  { IDXGIFactory6 }

  IDXGIFactory6 = interface(IDXGIFactory5)
    ['{c1b6694f-ff09-44a9-b03c-77900a0a1d17}']
    function EnumAdapterByGpuPreference(Adapter: UINT;
        GpuPreference: TDXGI_GPU_PREFERENCE; riid: REFIID;
        out ppvAdapter): HRESULT; stdcall;
  end;

  { IDXGIFactory7 }

  IDXGIFactory7 = interface(IDXGIFactory6)
    ['{a4966eed-76db-44da-84c1-ee9a7afb20a8}']
    function RegisterAdaptersChangedEvent(hEvent: HANDLE; pdwCookie: PDWORD): HRESULT; stdcall;
    function UnregisterAdaptersChangedEvent(dwCookie: DWORD): HRESULT; stdcall;
  end;

function D3D11CreateDevice(Adapter: IDXGIAdapter; DriverType: TD3D_DRIVER_TYPE;
  Software: HMODULE; Flags: LongWord; pFeatureLevels: PD3D_FEATURE_LEVEL;
  FeatureLevels: LongWord; SDKVersion: LongWord; out Device: ID3D11Device;
  pFeatureLevel: PD3D_FEATURE_LEVEL; out ImmediateContext: ID3D11DeviceContext
  ): HResult; stdcall; external D3D11_DLL;
function DCompositionCreateDevice2(dxgiDevice: IDXGIDevice;
  iid: REFIID; out dcompositionDevice): HRESULT; stdcall; external DComp_DLL;
function CreateDXGIFactory2(Flags: UINT; const riid: TGUID; out ppFactory): HRESULT;
  stdcall; external 'dxgi.dll';
function D2D1CreateFactory(factoryType: TD2D1_FACTORY_TYPE; riid: REFIID;
  pFactoryOptions: PD2D1_FACTORY_OPTIONS = nil; out ppIFactory): HRESULT;
  stdcall; external D2D1_DLL; overload;
function DWriteCreateFactory(factoryType: TDWRITE_FACTORY_TYPE;
  const iid: TIID; out factory: IUnknown): HResult;
  stdcall; external 'DWrite.dll';

var
  GlobalD3D11DeviceRaw: ID3D11Device = nil;
  GlobalD3D11FeatureLevelSupported: TD3D_FEATURE_LEVEL = D3D_FEATURE_LEVEL_11_1;
  GlobalD3D11DeviceContextRaw: ID3D11DeviceContext = nil;
  GlobalD2DFactoryRaw: ID2D1Factory1 = nil;
  GlobalD2DDeviceRaw: ID2D1Device = nil;
  GlobalD2DWriteFactoryRaw: IDWriteFactory = nil;
  GlobalDXGIDeviceRaw: IDXGIDevice = nil;
  GlobalDXGIFactoryRaw: IDXGIFactory7 = nil;
  GlobalDCompositionDeviceRaw: IDCompositionDesktopDevice = nil;
  GlobalDirectXReady: Boolean = False;
  Win32SystemFontValid: Boolean = False;
  Win32SystemFontName: UnicodeString;
  Win32SystemFontSize: Double;

procedure EnsureDirectX; forward;

function GlobalD3D11Device: ID3D11Device;
begin
  EnsureDirectX;
  Result := GlobalD3D11DeviceRaw;
end;

function GlobalD3D11DeviceContext: ID3D11DeviceContext;
begin
  EnsureDirectX;
  Result := GlobalD3D11DeviceContextRaw;
end;

function GlobalD2DFactory: ID2D1Factory1;
begin
  EnsureDirectX;
  Result := GlobalD2DFactoryRaw;
end;

function GlobalD2DDevice: ID2D1Device;
begin
  EnsureDirectX;
  Result := GlobalD2DDeviceRaw;
end;

function GlobalD2DWriteFactory: IDWriteFactory;
begin
  EnsureDirectX;
  Result := GlobalD2DWriteFactoryRaw;
end;

function GlobalDXGIDevice: IDXGIDevice;
begin
  EnsureDirectX;
  Result := GlobalDXGIDeviceRaw;
end;

function GlobalDXGIFactory: IDXGIFactory7;
begin
  EnsureDirectX;
  Result := GlobalDXGIFactoryRaw;
end;

function GlobalDCompositionDevice: IDCompositionDesktopDevice;
begin
  EnsureDirectX;
  Result := GlobalDCompositionDeviceRaw;
end;

procedure Win32LoadSystemFont;
var
  Metrics: TNonClientMetrics;
  DC: HDC;
  Dpi: Integer;
begin
  if Win32SystemFontValid then
    exit;
  FillChar(Metrics, SizeOf(Metrics), 0);
  Metrics.cbSize := SizeOf(Metrics);
  if not SystemParametersInfo(SPI_GETNONCLIENTMETRICS, Metrics.cbSize, @Metrics, 0) then
    RaiseLastOSError;
  DC := GetDC(0);
  if DC = 0 then
    RaiseLastOSError;
  try
    Dpi := GetDeviceCaps(DC, LOGPIXELSY);
    if Dpi <= 0 then
      raise EInvalidOperation.Create(TopazMessage(tmCannotDetermineSystemFontDPI));
    Win32SystemFontName := UnicodeString(PChar(@Metrics.lfMessageFont.lfFaceName[0]));
    Win32SystemFontSize := Abs(Metrics.lfMessageFont.lfHeight) * 96 / Dpi;
    Win32SystemFontValid := True;
  finally
    ReleaseDC(0, DC);
  end;
end;

function Win32FontName(const AFont: TTopazUIElementFont): UnicodeString;
begin
  if (AFont.Name <> '') and not SameText(AFont.Name, 'default') then
    exit(AFont.Name);
  Win32LoadSystemFont;
  Result := Win32SystemFontName;
end;

function Win32FontSize(const AFont: TTopazUIElementFont): Double;
begin
  if AFont.Size > 0 then
    exit(AFont.Size);
  Win32LoadSystemFont;
  Result := Win32SystemFontSize;
end;

function TopazColorToD2DColor(AColor: TTopazUIColor): TD2D_COLOR_F;
begin
  Result.Init(AColor shr 8, (AColor and $FF) / $FF);
end;

type

  { IWin32ElementTextEffect }

  IWin32ElementTextEffect = interface(IUnknown)
    ['{63040B93-184D-4D09-8B96-83ABA0F3F305}']
    function GetSelection: PTopazUIElementTextSelection; stdcall;
    function GetText: PTopazUIElementText; stdcall;
    function GetIndex: SizeInt; stdcall;

    property Text: PTopazUIElementText read GetText;
    property Index: SizeInt read GetIndex;
    property Selection: PTopazUIElementTextSelection read GetSelection;
  end;

  { TWin32ElementTextEffect }

  TWin32ElementTextEffect = class(TInterfacedObject, IWin32ElementTextEffect)
  private
    FText: PTopazUIElementText;
    FIndex: SizeInt;
    FSelection: PTopazUIElementTextSelection;

    function GetIndex: SizeInt; stdcall;
    function GetSelection: PTopazUIElementTextSelection; stdcall;
    function GetText: PTopazUIElementText; stdcall;
  public
    constructor Create(AText: PTopazUIElementText; AIndex: SizeInt;
      ASelection: PTopazUIElementTextSelection);

    property Text: PTopazUIElementText read GetText;
    property Index: SizeInt read GetIndex;
  end;

{ TWin32ElementProperties }

{ TWin32ElementTextEffect }

function TWin32ElementTextEffect.GetText: PTopazUIElementText; stdcall;
begin
  Result := FText;
end;

function TWin32ElementTextEffect.GetIndex: SizeInt; stdcall;
begin
  Result := FIndex;
end;

function TWin32ElementTextEffect.GetSelection: PTopazUIElementTextSelection;
  stdcall;
begin
  Result := FSelection;
end;

constructor TWin32ElementTextEffect.Create(AText: PTopazUIElementText;
  AIndex: SizeInt; ASelection: PTopazUIElementTextSelection);
begin
  inherited Create;

  FText := AText;
  FIndex := AIndex;
  FSelection := ASelection;
end;

type

  { TWin32TextExclusionInterval }

  TWin32TextExclusionInterval = record
    StartX: Single;
    EndX: Single;
  end;

  TWin32TextExclusionIntervals = array of TWin32TextExclusionInterval;

  { TWin32ElementTextRenderer }

  TWin32ElementTextRenderer = class(TInterfacedObject, IDWriteTextRenderer)
  private
    FRubyDrawn: array of Boolean;
    FD2DFactory: ID2D1Factory;
    FDWriteFactory: IDWriteFactory;
    FRenderTarget: ID2D1RenderTarget;
    FDefaultBrush: ID2D1Brush;

    procedure SortAndMergeIntervals(var AIntervals: TWin32TextExclusionIntervals;
      var ACount: SizeInt);
    function CreateWavyGeometry(AGlobalStartX, ASegStartX, ASegEndX, ABaseY,
      AWaveLength, AAmplitude: Single): ID2D1PathGeometry;
    procedure RenderSingleLineDecoration(const ALine: TTopazUIElementTextDecoration;
      AStartX, ABaseY, AWidth: Single;
      const AIntervals: TWin32TextExclusionIntervals; AIntervalCount: SizeInt);
    procedure RenderRubyText(AEffect: IWin32ElementTextEffect;
      ABaseX, ABaseY, ARunWidth: Single);
    procedure RenderSelectionBackgrounds(ALayout: IDWriteTextLayout;
      constref ASelection: TTopazUIElementTextSelection; AOriginX, AOriginY: Single);
  public
    constructor Create(AD2DFactory: ID2D1Factory; ADWriteFactory: IDWriteFactory;
      ARenderTarget: ID2D1RenderTarget; ADefaultBrush: ID2D1Brush);

    function IsPixelSnappingDisabled(clientDrawingContext: Pointer; out isDisabled: longbool):
      HResult; stdcall;
    function GetCurrentTransform(clientDrawingContext: Pointer; out transform: TDWRITE_MATRIX):
      HResult; stdcall;
    function GetPixelsPerDip(clientDrawingContext: Pointer; out pixelsPerDip: single): HResult; stdcall;

    function DrawGlyphRun(clientDrawingContext: Pointer; baselineOriginX: single; baselineOriginY: single;
        measuringMode: TDWRITE_MEASURING_MODE; glyphRun: PDWRITE_GLYPH_RUN; glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION;
        clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawUnderline(clientDrawingContext: Pointer; baselineOriginX: single; baselineOriginY: single;
        underline: PDWRITE_UNDERLINE; clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawStrikethrough(clientDrawingContext: Pointer; baselineOriginX: single;
      baselineOriginY: single;
        strikethrough: PDWRITE_STRIKETHROUGH; clientDrawingEffect: IUnknown): HResult; stdcall;
    function DrawInlineObject(clientDrawingContext: Pointer; originX: single; originY: single;
        inlineObject: IDWriteInlineObject; isSideways: longbool; isRightToLeft: longbool;
        clientDrawingEffect: IUnknown): HResult; stdcall;
  end;

{ TWin32ElementTextRenderer }

procedure TWin32ElementTextRenderer.SortAndMergeIntervals(
  var AIntervals: TWin32TextExclusionIntervals; var ACount: SizeInt);
var
  I, J, MaxIdx: SizeInt;
  Temp: TWin32TextExclusionInterval;
begin
  if ACount <= 1 then
    exit;

  for I := 0 to ACount - 2 do
    for J := I + 1 to ACount - 1 do
      if AIntervals[I].StartX > AIntervals[J].StartX then begin
        Temp := AIntervals[I];
        AIntervals[I] := AIntervals[J];
        AIntervals[J] := Temp;
      end;

  MaxIdx := 0;
  for I := 1 to ACount - 1 do begin
    if AIntervals[I].StartX <= AIntervals[MaxIdx].EndX then begin
      if AIntervals[I].EndX > AIntervals[MaxIdx].EndX then
        AIntervals[MaxIdx].EndX := AIntervals[I].EndX;
    end else begin
      Inc(MaxIdx);
      AIntervals[MaxIdx] := AIntervals[I];
    end;
  end;

  ACount := MaxIdx + 1;
end;

function TWin32ElementTextRenderer.CreateWavyGeometry(AGlobalStartX,
  ASegStartX, ASegEndX, ABaseY, AWaveLength, AAmplitude: Single
  ): ID2D1PathGeometry;
var
  Sink: ID2D1GeometrySink;
  X, CurrY: Single;
begin
  FD2DFactory.CreatePathGeometry(Result);
  Result.Open(Sink);

  X := ASegStartX;
  CurrY := ABaseY + Sin((X - AGlobalStartX) * (2 * Pi / AWaveLength)) * AAmplitude;
  Sink.BeginFigure(Point2F(X, CurrY), D2D1_FIGURE_BEGIN_HOLLOW);

  while X <= ASegEndX do begin
    CurrY := ABaseY + Sin((X - AGlobalStartX) * (2 * Pi / AWaveLength)) * AAmplitude;
    Sink.AddLine(Point2F(X, CurrY));
    X += 1.0;
  end;

  Sink.EndFigure(D2D1_FIGURE_END_OPEN);
  Sink.Close;
end;

procedure TWin32ElementTextRenderer.RenderSingleLineDecoration(
  const ALine: TTopazUIElementTextDecoration; AStartX, ABaseY, AWidth: Single;
  const AIntervals: TWin32TextExclusionIntervals; AIntervalCount: SizeInt);
var
  Brush: ID2D1SolidColorBrush;
  StrokeProps: TD2D1_STROKE_STYLE_PROPERTIES;
  StrokeStyle: ID2D1StrokeStyle = nil;
  WavyGeom: ID2D1PathGeometry;
  CurrentX, LineEndX, SegStart, SegEnd, T3: Single;
  I: Integer;
  R: TD2D1_RECT_F;

  procedure DrawSegment(ASegStart, ASegEnd: Single);
  var
    SegWidth: Single;
  begin
    SegWidth := ASegEnd - ASegStart;

    if SegWidth <= 0 then
      exit;

    case ALine.Style of
      tdsSolid: begin
        R := TD2D_RECT_F.Create(ASegStart, ABaseY, ASegEnd, ABaseY + ALine.Thickness);
        FRenderTarget.FillRectangle(R, Brush);
      end;
      tdsDouble: begin
        T3 := ALine.Thickness;
        R := TD2D_RECT_F.Create(ASegStart, ABaseY, ASegEnd, ABaseY + T3);
        FRenderTarget.FillRectangle(R, Brush);
        R := TD2D_RECT_F.Create(ASegStart, ABaseY + (T3 * 2), ASegEnd, ABaseY + (T3 * 3));
        FRenderTarget.FillRectangle(R, Brush);
      end;
      tdsDotted, tdsDashed: begin
        FRenderTarget.DrawLine(
          Point2F(ASegStart, ABaseY + (ALine.Thickness / 2)),
          Point2F(ASegEnd, ABaseY + (ALine.Thickness / 2)),
          Brush, ALine.Thickness, StrokeStyle
        );
      end;
      tdsWavy: begin
        WavyGeom := CreateWavyGeometry(AStartX, ASegStart, ASegEnd, ABaseY + ALine.Thickness,
          3 * ALine.Thickness, ALine.Thickness * 0.5);
        if WavyGeom <> nil then begin
          FRenderTarget.DrawGeometry(WavyGeom, Brush, ALine.Thickness, StrokeStyle);
          WavyGeom := nil;
        end;
      end;
    end;
  end;

begin
  if (AWidth <= 0) or not Succeeded(FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(ALine.Color),
    nil, Brush)) then
    exit;

  if ALine.Style in [tdsDotted, tdsDashed, tdsWavy] then begin
    FillChar(StrokeProps, SizeOf(StrokeProps), 0);
    StrokeProps.dashCap := D2D1_CAP_STYLE_SQUARE;

    case ALine.Style of
      tdsDotted: begin
        StrokeProps.dashStyle := D2D1_DASH_STYLE_DOT;
        StrokeProps.dashCap := D2D1_CAP_STYLE_ROUND;
      end;
      tdsDashed:
        StrokeProps.dashStyle := D2D1_DASH_STYLE_DASH;
      else
        StrokeProps.dashStyle := D2D1_DASH_STYLE_SOLID;
    end;

    FD2DFactory.CreateStrokeStyle(StrokeProps, nil, 0, StrokeStyle);
  end;

  LineEndX := AStartX + AWidth;
  CurrentX := AStartX;

  for I := 0 to AIntervalCount - 1 do begin
    if AIntervals[I].StartX > CurrentX then begin
      SegStart := CurrentX;

      if AIntervals[I].StartX < LineEndX then
        SegEnd := AIntervals[I].StartX
      else
        SegEnd := LineEndX;

      DrawSegment(SegStart, SegEnd);
    end;

    if AIntervals[I].EndX > CurrentX then
      CurrentX := AIntervals[I].EndX;

    if CurrentX >= LineEndX then
      break;
  end;

  if CurrentX < LineEndX then
    DrawSegment(CurrentX, LineEndX);

  StrokeStyle := nil;
  Brush := nil;
end;

procedure TWin32ElementTextRenderer.RenderRubyText(
  AEffect: IWin32ElementTextEffect; ABaseX, ABaseY, ARunWidth: Single);
var
  RubyFormat: IDWriteTextFormat;
  RubyLayout: IDWriteTextLayout;
  RubyFontSize, RubyX, RubyY: Single;
begin
  RubyFontSize := Win32FontSize(AEffect.Text^.Font) * 0.45;

  FDWriteFactory.CreateTextFormat(
    PWideChar(Win32FontName(AEffect.Text^.Font)), nil,
    DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
    RubyFontSize, '', RubyFormat
  );

  case AEffect.Text^.Ruby.Align of
    raStart:
      RubyFormat.SetTextAlignment(DWRITE_TEXT_ALIGNMENT_LEADING);
    raCenter:
      RubyFormat.SetTextAlignment(DWRITE_TEXT_ALIGNMENT_CENTER);
    raSpaceBetween,
    raSpaceAround:
      RubyFormat.SetTextAlignment(DWRITE_TEXT_ALIGNMENT_JUSTIFIED);
  end;

  FDWriteFactory.CreateTextLayout(
    PWideChar(AEffect.Text^.Ruby.Content), Length(AEffect.Text^.Ruby.Content),
    RubyFormat, ARunWidth, RubyFontSize * 2.0, RubyLayout
  );

  RubyX := ABaseX;
  case AEffect.Text^.Ruby.Position of
    rpOver:
      RubyY := ABaseY - Win32FontSize(AEffect.Text^.Font) - RubyFontSize;
    rpUnder:
      RubyY := ABaseY + (Win32FontSize(AEffect.Text^.Font) * 0.35);
    rpInterCharacter:
      RubyY := ABaseY - Win32FontSize(AEffect.Text^.Font) - RubyFontSize;
  end;

  if AEffect.Index >= Length(FRubyDrawn) then
    SetLength(FRubyDrawn, AEffect.Index + 1);
  FRubyDrawn[AEffect.Index] := True;
  RubyLayout.Draw(nil, Self, RubyX, RubyY);
end;

procedure TWin32ElementTextRenderer.RenderSelectionBackgrounds(
  ALayout: IDWriteTextLayout; constref
  ASelection: TTopazUIElementTextSelection; AOriginX, AOriginY: Single);
var
  I, J: SizeInt;
  StartPos, Len: SizeInt;
  MetricsCount: UINT32;
  Metrics: array of TDWRITE_HIT_TEST_METRICS = nil;
  BGBrush, EdgeBrush: ID2D1SolidColorBrush;
  R: TD2D1_RECT_F;
  RoundR: TD2D1_ROUNDED_RECT;
begin
  if Length(ASelection.Positions) = 0 then
    exit;

  if not Succeeded(FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(ASelection.BackgroundColor), nil,
    BGBrush)) then
    exit;

  EdgeBrush := nil;
  if (ASelection.BorderColor <> 0) and
    Failed(FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(ASelection.BorderColor), nil, EdgeBrush)) then
      EdgeBrush := nil;

  for I := 0 to High(ASelection.Positions) do begin
    StartPos := ASelection.Positions[I].From;
    Len := ASelection.Positions[I].&To - StartPos;

    if Len <= 0 then
      continue;

    MetricsCount := 0;
    ALayout.HitTestTextRange(StartPos, Len, 0, 0, nil, 0, MetricsCount);

    if MetricsCount > 0 then begin
      SetLength(Metrics, MetricsCount);
      if Succeeded(ALayout.HitTestTextRange(StartPos, Len, 0, 0, @Metrics[0], MetricsCount,
        MetricsCount)) then begin
        for J := 0 to MetricsCount - 1 do begin
          R.left := AOriginX + Metrics[J].left;
          R.top := AOriginY + Metrics[J].top;
          R.right := R.left + Metrics[J].width;
          R.bottom := R.top + Metrics[J].height - ASelection.Inset;
          R.top := R.top + ASelection.Inset;
          if ASelection.Inset > 0 then begin
            R.left := Round((R.left + R.right - (R.bottom - R.top)) / 2);
            R.right := R.left + (R.bottom - R.top);
          end;
          RoundR.rect := R;
          RoundR.radiusX := ASelection.Rounding;
          RoundR.radiusY := ASelection.Rounding;

          if Assigned(EdgeBrush) then begin
            RoundR.rect.left := R.left + 1;
            RoundR.rect.right := R.right - 1;
            RoundR.rect.top := R.top + 1;
            RoundR.rect.bottom := R.bottom;
            FRenderTarget.FillRoundedRectangle(RoundR, EdgeBrush);
            RoundR.rect.left := R.left + 2;
            RoundR.rect.right := R.right - 2;
            RoundR.rect.top := R.top + 2;
            RoundR.rect.bottom := R.bottom - 2;
          end;

          FRenderTarget.FillRoundedRectangle(RoundR, BGBrush);
        end;
      end;
    end;
  end;

  EdgeBrush := nil;
  BGBrush := nil;
end;

constructor TWin32ElementTextRenderer.Create(AD2DFactory: ID2D1Factory;
  ADWriteFactory: IDWriteFactory; ARenderTarget: ID2D1RenderTarget;
  ADefaultBrush: ID2D1Brush);
begin
  inherited Create;

  FRubyDrawn := nil;
  FD2DFactory := AD2DFactory;
  FDWriteFactory := ADWriteFactory;
  FRenderTarget := ARenderTarget;
  FDefaultBrush := ADefaultBrush;
end;

function TWin32ElementTextRenderer.IsPixelSnappingDisabled(
  clientDrawingContext: Pointer; out isDisabled: longbool): HResult; stdcall;
begin
  isDisabled := False;
  Result := S_OK;
end;

function TWin32ElementTextRenderer.GetCurrentTransform(
  clientDrawingContext: Pointer; out transform: TDWRITE_MATRIX): HResult;
  stdcall;
var
  Matrix: TD2D1_MATRIX_3X2_F;
begin
  FRenderTarget.GetTransform(Matrix);
  transform.m11 := Matrix._11;
  transform.m12 := Matrix._12;
  transform.m21 := Matrix._21;
  transform.m22 := Matrix._22;
  transform.dx := Matrix._31;
  transform.dy := Matrix._32;

  Result := S_OK;
end;

function TWin32ElementTextRenderer.GetPixelsPerDip(
  clientDrawingContext: Pointer; out pixelsPerDip: single): HResult; stdcall;
var
  DpiX, DpiY: Single;
begin
  FRenderTarget.GetDpi(DpiX, DpiY);
  pixelsPerDip := DpiX / 96.0;
  Result := S_OK;
end;

function TWin32ElementTextRenderer.DrawGlyphRun(clientDrawingContext: Pointer;
  baselineOriginX: single; baselineOriginY: single;
  measuringMode: TDWRITE_MEASURING_MODE; glyphRun: PDWRITE_GLYPH_RUN;
  glyphRunDescription: PDWRITE_GLYPH_RUN_DESCRIPTION;
  clientDrawingEffect: IUnknown): HResult; stdcall;
var
  Effect: IWin32ElementTextEffect = nil;
  GlyphBrush, LayerBrush: ID2D1Brush;
  RunWidth: Single = 0;
  I, D, IntervalCount: SizeInt;
  DWriteFactory2: IDWriteFactory2;
  ColorEnumerator: IDWriteColorGlyphRunEnumerator;
  ColorRun: PDWRITE_COLOR_GLYPH_RUN;
  HasNextRun: BOOL;
  TranslateHR: HRESULT;
  LayerColor: TD2D1_COLOR_F;
  FontMetrics: TDWRITE_FONT_METRICS;
  GlyphMetrics: array of TDWRITE_GLYPH_METRICS = nil;
  Intervals: TWin32TextExclusionIntervals = nil;
  ScaleFactor, CurrentGlyphX, GlyphX, SafetyMargin: Single;

  procedure DrawTextOutline;
  var
    GlyphGeometry: ID2D1PathGeometry;
    GeometrySink: ID2D1GeometrySink;
    OutlineBrush: ID2D1Brush;
    OldTransform, Translation: TD2D1_MATRIX_3X2_F;
  begin
    if Effect.Text^.Outline.Size <= 0 then
      exit;

    FD2DFactory.CreatePathGeometry(GlyphGeometry);
    FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(Effect.Text^.Outline.Color), nil,
      ID2D1SolidColorBrush(OutlineBrush));

    if Succeeded(GlyphGeometry.Open(GeometrySink)) then begin
      glyphRun^.fontFace.GetGlyphRunOutline(
        glyphRun^.fontEmSize, glyphRun^.glyphIndices, glyphRun^.glyphAdvances,
        glyphRun^.glyphOffsets, glyphRun^.glyphCount, glyphRun^.isSideways,
        LongBool(glyphRun^.bidiLevel and 1), GeometrySink
      );
      GeometrySink.Close;
      GeometrySink := nil;
    end;

    if Assigned(GlyphGeometry) then begin
      FRenderTarget.GetTransform(OldTransform);
      Translation := OldTransform;
      Translation._31 := OldTransform._11 * baselineOriginX + OldTransform._21 * baselineOriginY +
        OldTransform._31;
      Translation._32 := OldTransform._12 * baselineOriginX + OldTransform._22 * baselineOriginY +
        OldTransform._32;
      FRenderTarget.SetTransform(Translation);

      FRenderTarget.DrawGeometry(GlyphGeometry, OutlineBrush, Effect.Text^.Outline.Size, nil);
      FRenderTarget.FillGeometry(GlyphGeometry, GlyphBrush, nil);

      FRenderTarget.SetTransform(OldTransform);
      GlyphGeometry := nil;
    end;
  end;

  procedure DrawText;
  var
    SelectionBrush: ID2D1Brush;

    function IsCharSelected(AAbsPos: SizeInt; constref ASelection: TTopazUIElementTextSelection): Boolean;
    var
      LowIdx, HighIdx, MidIdx: Integer;
    begin
      Result := False;

      if Length(ASelection.Positions) = 0 then
        exit;

      LowIdx := 0;
      HighIdx := High(ASelection.Positions);

      while LowIdx <= HighIdx do begin
        MidIdx := (LowIdx + HighIdx) div 2;

        if (AAbsPos >= ASelection.Positions[MidIdx].From) and (AAbsPos < ASelection.Positions[
          MidIdx].&To) then
          exit(True);

        if ASelection.Positions[MidIdx].&To <= AAbsPos then
          LowIdx := MidIdx + 1
        else
          HighIdx := MidIdx - 1;
      end;
    end;

    procedure RenderRunSliced(const TargetRun: TDWRITE_GLYPH_RUN; ABaseX, ABaseY: Single;
      ANormalBrush: ID2D1Brush; AIsColorFont: Boolean);
    var
      GlyphSelected: array of Boolean;
      I, C, GIdx: Integer;
      AbsPos: SizeInt;
      StartIdx, CurrentIdx: Integer;
      CurrentState: Boolean;
      SubRun: TDWRITE_GLYPH_RUN;
      SubRunOriginX: Single;
    begin
      if TargetRun.glyphCount = 0 then
        exit;

      if Length(Effect.Selection^.Positions) = 0 then begin
        FRenderTarget.DrawGlyphRun(Point2F(ABaseX, ABaseY), @TargetRun,
          ANormalBrush, measuringMode);
        exit;
      end;

      SetLength(GlyphSelected, TargetRun.glyphCount);
      for I := 0 to TargetRun.glyphCount - 1 do
        GlyphSelected[I] := False;

      if (glyphRunDescription <> nil) then begin
        for C := 0 to glyphRunDescription^.stringLength - 1 do begin
          AbsPos := glyphRunDescription^.textPosition + C;

          if IsCharSelected(AbsPos, Effect.Selection^) then begin
            if glyphRunDescription^.clusterMap <> nil then
              GIdx := glyphRunDescription^.clusterMap[C]
            else
              GIdx := C;

            if (GIdx >= 0) and (GIdx < Integer(TargetRun.glyphCount)) then
              GlyphSelected[GIdx] := True;
          end;
        end;
      end;

      StartIdx := 0;
      SubRunOriginX := ABaseX;

      while StartIdx < Integer(TargetRun.glyphCount) do begin
        CurrentState := GlyphSelected[StartIdx];
        CurrentIdx := StartIdx;

        while (CurrentIdx < Integer(TargetRun.glyphCount)) and (GlyphSelected[CurrentIdx] = CurrentState) do
          Inc(CurrentIdx);

        SubRun.fontFace := TargetRun.fontFace;
        SubRun.fontEmSize := TargetRun.fontEmSize;
        SubRun.glyphCount := CurrentIdx - StartIdx;
        SubRun.glyphIndices := @TargetRun.glyphIndices[StartIdx];
        SubRun.glyphAdvances := @TargetRun.glyphAdvances[StartIdx];

        if TargetRun.glyphOffsets <> nil then
          SubRun.glyphOffsets := @TargetRun.glyphOffsets[StartIdx]
        else
          SubRun.glyphOffsets := nil;

        SubRun.isSideways := TargetRun.isSideways;
        SubRun.bidiLevel := TargetRun.bidiLevel;

        if CurrentState and not AIsColorFont then
          FRenderTarget.DrawGlyphRun(Point2F(SubRunOriginX, ABaseY), @SubRun, SelectionBrush, measuringMode)
        else
          FRenderTarget.DrawGlyphRun(Point2F(SubRunOriginX, ABaseY), @SubRun, ANormalBrush, measuringMode);

        for I := StartIdx to CurrentIdx - 1 do
          SubRunOriginX := SubRunOriginX + TargetRun.glyphAdvances[I];

        StartIdx := CurrentIdx;
      end;

      SetLength(GlyphSelected, 0);
    end;

  begin
    if Assigned(Effect) and (Length(Effect.Selection^.Positions) > 0) then
      FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(Effect.Selection^.ForegroundColor), nil,
        ID2D1SolidColorBrush(SelectionBrush));

    if Succeeded(TranslateHR) and (ColorEnumerator <> nil) then begin
      while (ColorEnumerator.MoveNext(@HasNextRun) = S_OK) and HasNextRun do begin
        ColorEnumerator.GetCurrentRun(ColorRun);

        if ColorRun^.paletteIndex <> $FFFF then begin
          LayerColor := ColorRun^.runColor;
          FRenderTarget.CreateSolidColorBrush(LayerColor, nil, ID2D1SolidColorBrush(LayerBrush));
        end else
          LayerBrush := GlyphBrush;

        if Assigned(Effect) then
          RenderRunSliced(ColorRun^.glyphRun, ColorRun^.baselineOriginX, ColorRun^.baselineOriginY,
            LayerBrush, ColorRun^.paletteIndex <> $FFFF)
        else
          FRenderTarget.DrawGlyphRun(
            Point2F(ColorRun^.baselineOriginX, ColorRun^.baselineOriginY),
            @ColorRun^.glyphRun, LayerBrush, measuringMode
          );
      end;
    end else if Assigned(Effect) then
      RenderRunSliced(glyphRun^, baselineOriginX, baselineOriginY, GlyphBrush, False)
    else
      FRenderTarget.DrawGlyphRun(
        Point2F(baselineOriginX, baselineOriginY),
        glyphRun,
        GlyphBrush,
        measuringMode
      );
  end;

begin
  GlyphBrush := FDefaultBrush;

  if Assigned(clientDrawingEffect) then
    clientDrawingEffect.QueryInterface(IWin32ElementTextEffect, Effect);

  TranslateHR := E_NOTIMPL;
  ColorEnumerator := nil;

  if Succeeded(FDWriteFactory.QueryInterface(IDWriteFactory2, DWriteFactory2)) then
    TranslateHR := DWriteFactory2.TranslateColorGlyphRun(
      baselineOriginX, baselineOriginY, glyphRun, glyphRunDescription,
      measuringMode, nil, 0, ColorEnumerator
    );

  if not Assigned(Effect) then begin
    DrawText;
    exit(S_OK);
  end;

  FRenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(Effect.Text^.Color), nil,
    ID2D1SolidColorBrush(GlyphBrush));

  for I := 0 to glyphRun^.glyphCount - 1 do
    RunWidth := RunWidth + glyphRun^.glyphAdvances[I];

  for D := 0 to High(Effect.Text^.Decoration) do begin
    IntervalCount := 0;
    SetLength(Intervals, 0);

    if Effect.Text^.Decoration[D].SkipInk then begin
      SetLength(GlyphMetrics, glyphRun^.glyphCount);
      SetLength(Intervals, glyphRun^.glyphCount);

      glyphRun^.fontFace.GetDesignGlyphMetrics(
        glyphRun^.glyphIndices, glyphRun^.glyphCount, @GlyphMetrics[0], False
      );
      glyphRun^.fontFace.GetMetrics(FontMetrics);

      ScaleFactor := glyphRun^.fontEmSize / FontMetrics.designUnitsPerEm;
      SafetyMargin := Effect.Text^.Decoration[D].Thickness + 0.5;

      CurrentGlyphX := baselineOriginX;
      for I := 0 to glyphRun^.glyphCount - 1 do begin
        GlyphX := CurrentGlyphX;

        if glyphRun^.glyphOffsets <> nil then
          GlyphX := GlyphX + glyphRun^.glyphOffsets[I].advanceOffset;

        if GlyphMetrics[I].bottomSideBearing < 0 then begin
          Intervals[IntervalCount].StartX := GlyphX - SafetyMargin;
          Intervals[IntervalCount].EndX := GlyphX + (GlyphMetrics[I].advanceWidth * ScaleFactor) +
            SafetyMargin;
          Inc(IntervalCount);
        end;

        CurrentGlyphX := CurrentGlyphX + glyphRun^.glyphAdvances[I];
      end;

      SortAndMergeIntervals(Intervals, IntervalCount);
    end;

    RenderSingleLineDecoration(
      Effect.Text^.Decoration[D],
      baselineOriginX,
      baselineOriginY + Effect.Text^.Decoration[D].Offset,
      RunWidth,
      Intervals,
      IntervalCount
    );
  end;

  DrawTextOutline;
  DrawText;

  if (Effect.Text^.Ruby.Content <> '') and
    ((Effect.Index >= Length(FRubyDrawn)) or not FRubyDrawn[Effect.Index]) then
    RenderRubyText(Effect, baselineOriginX, baselineOriginY, RunWidth);

  Result := S_OK;
end;

function TWin32ElementTextRenderer.DrawUnderline(clientDrawingContext: Pointer;
  baselineOriginX: single; baselineOriginY: single;
  underline: PDWRITE_UNDERLINE; clientDrawingEffect: IUnknown): HResult;
  stdcall;
begin
  Result := S_OK;
end;

function TWin32ElementTextRenderer.DrawStrikethrough(
  clientDrawingContext: Pointer; baselineOriginX: single;
  baselineOriginY: single; strikethrough: PDWRITE_STRIKETHROUGH;
  clientDrawingEffect: IUnknown): HResult; stdcall;
begin
  Result := S_OK;
end;

function TWin32ElementTextRenderer.DrawInlineObject(
  clientDrawingContext: Pointer; originX: single; originY: single;
  inlineObject: IDWriteInlineObject; isSideways: longbool;
  isRightToLeft: longbool; clientDrawingEffect: IUnknown): HResult; stdcall;
var
  Renderer: IDWriteTextRenderer;
begin
  if Assigned(inlineObject) then begin
    Renderer := TWin32ElementTextRenderer.Create(FD2DFactory, FDWriteFactory, FRenderTarget, FDefaultBrush);
    Result := inlineObject.Draw(clientDrawingContext, Renderer, originX, originY, isSideways, isRightToLeft,
      clientDrawingEffect);
  end else
    Result := S_OK;
end;

type

  { TWin32CustomTrimmingSign }

  TWin32CustomTrimmingSign = class(TInterfacedObject, IDWriteInlineObject)
  private
    FTextLayout: IDWriteTextLayout;
  public
    constructor Create(const AText: UnicodeString; AFormat: IDWriteTextFormat);

    function Draw(clientDrawingContext: Pointer; renderer: IDWriteTextRenderer; originX: single;
      originY: single;
        isSideways: longbool; isRightToLeft: longbool; clientDrawingEffect: IUnknown): HResult; stdcall;
    function GetMetrics(out metrics: TDWRITE_INLINE_OBJECT_METRICS): HResult; stdcall;
    function GetOverhangMetrics(out overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
    function GetBreakConditions(out breakConditionBefore: TDWRITE_BREAK_CONDITION;
        out breakConditionAfter: TDWRITE_BREAK_CONDITION): HResult; stdcall;
  end;

{ TWin32CustomTrimmingSign }

constructor TWin32CustomTrimmingSign.Create(const AText: UnicodeString;
  AFormat: IDWriteTextFormat);
begin
  inherited Create;

  GlobalD2DWriteFactory.CreateTextLayout(
    PWideChar(AText), Length(AText), AFormat, 4096.0, 1000.0, FTextLayout
  );
end;

function TWin32CustomTrimmingSign.Draw(clientDrawingContext: Pointer;
  renderer: IDWriteTextRenderer; originX: single; originY: single;
  isSideways: longbool; isRightToLeft: longbool; clientDrawingEffect: IUnknown
  ): HResult; stdcall;
begin
  Result := FTextLayout.Draw(clientDrawingContext, renderer, originX, originY);
end;

function TWin32CustomTrimmingSign.GetMetrics(out
  metrics: TDWRITE_INLINE_OBJECT_METRICS): HResult; stdcall;
var
  LayoutMetrics: TDWRITE_TEXT_METRICS;
  LineMetrics: TDWRITE_LINE_METRICS;
  LineCount: UINT32;
begin
  FillChar(LayoutMetrics, SizeOf(LayoutMetrics), 0);
  FillChar(LineMetrics, SizeOf(LineMetrics), 0);

  FTextLayout.GetMetrics(LayoutMetrics);
  FTextLayout.GetLineMetrics(@LineMetrics, 1, LineCount);

  metrics.width := LayoutMetrics.width;
  metrics.height := LayoutMetrics.height;
  metrics.baseline := LineMetrics.baseline;
  metrics.supportsSideways := False;

  Result := S_OK;
end;

function TWin32CustomTrimmingSign.GetOverhangMetrics(out
  overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
begin
  FillChar(overhangs, SizeOf(overhangs), 0);
  Result := S_OK;
end;

function TWin32CustomTrimmingSign.GetBreakConditions(out
  breakConditionBefore: TDWRITE_BREAK_CONDITION; out
  breakConditionAfter: TDWRITE_BREAK_CONDITION): HResult; stdcall;
begin
  breakConditionBefore := DWRITE_BREAK_CONDITION_NEUTRAL;
  breakConditionAfter := DWRITE_BREAK_CONDITION_NEUTRAL;
  Result := S_OK;
end;

type

  { TWin32ParagraphIndentSpacer }

  TWin32ParagraphIndentSpacer = class(TInterfacedObject, IDWriteInlineObject)
  private
    FWidth: Single;
  public
    constructor Create(AWidth: Single);

    function Draw(clientDrawingContext: Pointer; renderer: IDWriteTextRenderer; originX: single;
      originY: single;
        isSideways: longbool; isRightToLeft: longbool; clientDrawingEffect: IUnknown): HResult; stdcall;
    function GetMetrics(out metrics: TDWRITE_INLINE_OBJECT_METRICS): HResult; stdcall;
    function GetOverhangMetrics(out overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
    function GetBreakConditions(out breakConditionBefore: TDWRITE_BREAK_CONDITION;
        out breakConditionAfter: TDWRITE_BREAK_CONDITION): HResult; stdcall;
  end;

{ TWin32ParagraphIndentSpacer }

constructor TWin32ParagraphIndentSpacer.Create(AWidth: Single);
begin
  inherited Create;

  FWidth := AWidth;
end;

function TWin32ParagraphIndentSpacer.Draw(clientDrawingContext: Pointer;
  renderer: IDWriteTextRenderer; originX: single; originY: single;
  isSideways: longbool; isRightToLeft: longbool; clientDrawingEffect: IUnknown
  ): HResult; stdcall;
begin
  Result := S_OK;
end;

function TWin32ParagraphIndentSpacer.GetMetrics(out
  metrics: TDWRITE_INLINE_OBJECT_METRICS): HResult; stdcall;
begin
  metrics.width := FWidth;
  metrics.height := 0;
  metrics.baseline := 0;
  metrics.supportsSideways := False;

  Result := S_OK;
end;

function TWin32ParagraphIndentSpacer.GetOverhangMetrics(out
  overhangs: TDWRITE_OVERHANG_METRICS): HResult; stdcall;
begin
  FillChar(overhangs, SizeOf(overhangs), 0);
  Result := S_OK;
end;

function TWin32ParagraphIndentSpacer.GetBreakConditions(out
  breakConditionBefore: TDWRITE_BREAK_CONDITION; out
  breakConditionAfter: TDWRITE_BREAK_CONDITION): HResult; stdcall;
begin
  breakConditionBefore := DWRITE_BREAK_CONDITION_NEUTRAL;
  breakConditionAfter := DWRITE_BREAK_CONDITION_NEUTRAL;
  Result := S_OK;
end;

function MapTextAlign(APos: TTopazUIElementTextPosition): TDWRITE_TEXT_ALIGNMENT; inline;
begin
  case APos of
    tpStart:
      Result := DWRITE_TEXT_ALIGNMENT_LEADING;
    tpEnd:
      Result := DWRITE_TEXT_ALIGNMENT_TRAILING;
    tpCenter:
      Result := DWRITE_TEXT_ALIGNMENT_CENTER;
    tpJustify:
      Result := DWRITE_TEXT_ALIGNMENT_JUSTIFIED;
    else
      Result := DWRITE_TEXT_ALIGNMENT_LEADING;
  end;
end;

function MapParagraphAlign(APos: TTopazUIElementTextPosition): TDWRITE_PARAGRAPH_ALIGNMENT; inline;
begin
  case APos of
    tpStart:
      Result := DWRITE_PARAGRAPH_ALIGNMENT_NEAR;
    tpEnd:
      Result := DWRITE_PARAGRAPH_ALIGNMENT_FAR;
    tpCenter:
      Result := DWRITE_PARAGRAPH_ALIGNMENT_CENTER;
    else
      Result := DWRITE_PARAGRAPH_ALIGNMENT_NEAR;
  end;
end;

function MapFontStyle(AStyle: TTopazUIElementFontStyle): TDWRITE_FONT_STYLE; inline;
begin
  case AStyle of
    fsItalic:
      Result := DWRITE_FONT_STYLE_ITALIC;
    fsOblique:
      Result := DWRITE_FONT_STYLE_OBLIQUE;
  else
    Result := DWRITE_FONT_STYLE_NORMAL;
  end;
end;

function MapWrapping(AWrap: TTopazUIElementTextWrap): TDWRITE_WORD_WRAPPING; inline;
begin
  case AWrap of
    twNone:
      Result := DWRITE_WORD_WRAPPING_NO_WRAP;
    twStable:
      Result := DWRITE_WORD_WRAPPING_WRAP;
    twBalance:
      Result := DWRITE_WORD_WRAPPING_EMERGENCY_BREAK;
    twPretty:
      Result := DWRITE_WORD_WRAPPING_WHOLE_WORD;
  end;
end;

procedure ApplyOpenTypeFeatures(AFactory: IDWriteFactory; ALayout: IDWriteTextLayout;
  AVariants: TTopazUIElementFontVariants; ARange: TDWRITE_TEXT_RANGE);
const
  VARIANTS_CONV: array[TTopazUIElementFontVariant] of TDWRITE_FONT_FEATURE_TAG = (
    DWRITE_FONT_FEATURE_TAG_SMALL_CAPITALS,
    DWRITE_FONT_FEATURE_TAG_STANDARD_LIGATURES,
    DWRITE_FONT_FEATURE_TAG_OLD_STYLE_FIGURES,
    DWRITE_FONT_FEATURE_TAG_TABULAR_FIGURES,
    DWRITE_FONT_FEATURE_TAG_FRACTIONS,
    DWRITE_FONT_FEATURE_TAG_DISCRETIONARY_LIGATURES,
    DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_ALTERNATES
  );
var
  Typography: IDWriteTypography;
  Feature: TDWRITE_FONT_FEATURE;
  Variant: TTopazUIElementFontVariant;
begin
  if not Assigned(AFactory) or Failed(AFactory.CreateTypography(Typography)) then
    exit;

  for Variant := Low(TTopazUIElementFontVariant) to High(TTopazUIElementFontVariant) do begin
    if Variant = fvNoLigatures then
      continue;
    Feature.nameTag := VARIANTS_CONV[Variant];
    Feature.parameter := Ord(Variant in AVariants);
    Typography.AddFontFeature(Feature);
  end;
  if [fvLigatures, fvNoLigatures] * AVariants <> [] then begin
    Feature.parameter := Ord(not (fvNoLigatures in AVariants));
    Feature.nameTag := DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_ALTERNATES;
    Typography.AddFontFeature(Feature);
    Feature.nameTag := DWRITE_FONT_FEATURE_TAG_CONTEXTUAL_LIGATURES;
    Typography.AddFontFeature(Feature);
  end;

  ALayout.SetTypography(Typography, ARange);
end;

const
  WIN32_TEXT_CACHE_BUCKETS = 256;
  WIN32_TEXT_CACHE_WAYS = 4;
  WIN32_TEXT_CACHE_SIZE = WIN32_TEXT_CACHE_BUCKETS * WIN32_TEXT_CACHE_WAYS;

function Win32TextCacheBucket(const AContent, AFontName: UnicodeString): SizeInt;
var
  Hash: UInt32;
  I: SizeInt;
begin
  Hash := 2166136261;
  for I := 1 to Length(AContent) do
    Hash := UInt32((UInt64(Hash xor Ord(AContent[I])) * 16777619) and $FFFFFFFF);
  for I := 1 to Length(AFontName) do
    Hash := UInt32((UInt64(Hash xor Ord(AFontName[I])) * 16777619) and $FFFFFFFF);
  Result := Hash mod WIN32_TEXT_CACHE_BUCKETS;
end;

type

  { TTopazWin32TextLayoutEntry }

  TTopazWin32TextLayoutEntry = record
    Content, FontName: UnicodeString;
    FontSize, FontWidth, LetterSpacing, LineHeight: Double;
    FontWeight: UInt16;
    FontStyle: TTopazUIElementFontStyle;
    FontVariants: TTopazUIElementFontVariants;
    HorizontalPosition, VerticalPosition: TTopazUIElementTextPosition;
    Wrap: TTopazUIElementTextWrap;
    Overflow, Runs: UnicodeString;
    Layout: IDWriteTextLayout;
  end;

var
  Win32TextLayouts: array[0..WIN32_TEXT_CACHE_SIZE - 1] of TTopazWin32TextLayoutEntry;
  Win32NextTextLayout: array[0..WIN32_TEXT_CACHE_BUCKETS - 1] of Byte;

procedure Win32ClearTextLayouts;
var
  I: SizeInt;
begin
  for I := 0 to High(Win32TextLayouts) do
    Win32TextLayouts[I] := Default(TTopazWin32TextLayoutEntry);
  FillChar(Win32NextTextLayout, SizeOf(Win32NextTextLayout), 0);
end;

function Win32FindTextLayout(const APart: TTopazUIElementText;
  const AFontName, ARuns: UnicodeString; AFontSize: Double): IDWriteTextLayout;
var
  I, First: SizeInt;
begin
  Result := nil;
  First := Win32TextCacheBucket(APart.Content, AFontName) * WIN32_TEXT_CACHE_WAYS;
  for I := First to First + WIN32_TEXT_CACHE_WAYS - 1 do
    with Win32TextLayouts[I] do
      if (Content = APart.Content) and (FontName = AFontName) and
        (FontSize = AFontSize) and (FontWidth = APart.Font.Width) and
        (FontWeight = APart.Font.Weight) and (FontStyle = APart.Font.Style) and
        (FontVariants = APart.Font.Variants) and
        (LetterSpacing = APart.LetterSpacing) and (LineHeight = APart.LineHeight) and
        (HorizontalPosition = APart.HorizontalPosition) and
        (VerticalPosition = APart.VerticalPosition) and (Wrap = APart.Wrap) and
        (Overflow = APart.Overflow) and (Runs = ARuns) then
          exit(Layout);
end;

procedure Win32StoreTextLayout(const APart: TTopazUIElementText;
  const AFontName, ARuns: UnicodeString; AFontSize: Double; ALayout: IDWriteTextLayout);
var
  Bucket, Slot, I: SizeInt;
begin
  Bucket := Win32TextCacheBucket(APart.Content, AFontName);
  Slot := Bucket * WIN32_TEXT_CACHE_WAYS + Win32NextTextLayout[Bucket];
  for I := Bucket * WIN32_TEXT_CACHE_WAYS to
    (Bucket + 1) * WIN32_TEXT_CACHE_WAYS - 1 do
    if not Assigned(Win32TextLayouts[I].Layout) then begin
      Slot := I;
      break;
    end;
  with Win32TextLayouts[Slot] do begin
    Content := APart.Content;
    FontName := AFontName;
    FontSize := AFontSize;
    FontWidth := APart.Font.Width;
    FontWeight := APart.Font.Weight;
    FontStyle := APart.Font.Style;
    FontVariants := APart.Font.Variants;
    LetterSpacing := APart.LetterSpacing;
    LineHeight := APart.LineHeight;
    HorizontalPosition := APart.HorizontalPosition;
    VerticalPosition := APart.VerticalPosition;
    Wrap := APart.Wrap;
    Overflow := APart.Overflow;
    Runs := ARuns;
    Layout := ALayout;
  end;
  Win32NextTextLayout[Bucket] := (Slot + 1) mod WIN32_TEXT_CACHE_WAYS;
end;

function Win32TextRunKey(constref ATextBlock: TTopazUIElementTextBlock;
  const ARanges: array of TDWRITE_TEXT_RANGE; out AKey: UnicodeString): Boolean;
var
  I: SizeInt;
  Variant: TTopazUIElementFontVariant;
  Variants: LongWord;
begin
  AKey := '';
  Result := False;
  for I := 0 to High(ARanges) do begin
    if ARanges[I].length = 0 then
      continue;
    if ATextBlock.Parts[I].Ruby.Content <> '' then
      exit;
    Variants := 0;
    for Variant in ATextBlock.Parts[I].Font.Variants do
      Variants := Variants or (LongWord(1) shl Ord(Variant));
    AKey := AKey + System.WideChar(ARanges[I].length) +
      System.WideChar(Round(Win32FontSize(ATextBlock.Parts[I].Font) * 64) and $FFFF) +
      System.WideChar(ATextBlock.Parts[I].Font.Weight) +
      System.WideChar(Ord(ATextBlock.Parts[I].Font.Style) or (Variants shl 4)) +
      System.WideChar(Round(ATextBlock.Parts[I].Font.Width * 1000) and $FFFF) +
      System.WideChar(Round(ATextBlock.Parts[I].LetterSpacing * 256) and $FFFF) +
      Win32FontName(ATextBlock.Parts[I].Font) + #1;
  end;
  Result := True;
end;

procedure Win32DrawTextBlock(constref ATextBlock: TTopazUIElementTextBlock;
  ARenderTarget: ID2D1RenderTarget; const ABaseBrush: ID2D1Brush;
  ASnap: Boolean = False; APaintX: Single = 0; APaintY: Single = 0);
var
  FullContent: UnicodeString = '';
  TextFormat: IDWriteTextFormat;
  TextLayout: IDWriteTextLayout = nil;
  TextLayout1: IDWriteTextLayout1 = nil;
  TextLayout4: IDWriteTextLayout4 = nil;
  CustomRenderer: TWin32ElementTextRenderer;
  Renderer: IDWriteTextRenderer;
  DecorationEffect: TWin32ElementTextEffect;
  TrimmingOptions: TDWRITE_TRIMMING;
  CustomTrimmingObject: IDWriteInlineObject = nil;
  BlockWidth, BlockHeight: Single;
  CurrentPos: Cardinal;
  OldTransform, MatTransform: TD2D1_MATRIX_3X2_F;
  Ranges: array of TDWRITE_TEXT_RANGE = nil;
  AxisValues: array[0..1] of TDWRITE_FONT_AXIS_VALUE;
  IndentSpacer: IDWriteInlineObject;
  IndentRange: TDWRITE_TEXT_RANGE;
  I: Integer;
  BasePartIndex: Integer = -1;
  DrawX, DrawY: Single;
  ApplyIndent: Boolean;
  ClipRect: TD2D1_RECT_F;
  DpiX, DpiY: Single;
  ScaleX, ScaleY: Single;
  RubyOffset: Single = 0;
  SnapTransform, PixelTransform: TD2D1_MATRIX_3X2_F;
  PixelSpace: Boolean;
  WindowX, WindowY: Double;
  Cacheable, LayoutCached, DrawingEffects, RestoreTransform: Boolean;
  Selection: TTopazUIElementTextSelection;
  FontName: UnicodeString;
  FontSize: Double;
  KeyPart: TTopazUIElementText;
  RunKey: UnicodeString = '';
  AllText: TDWRITE_TEXT_RANGE;
  PlainColors: Boolean;
  RunBrush: ID2D1SolidColorBrush;
  RunColor: TTopazUIColor;
begin
  if Length(ATextBlock.Parts) = 0 then
    exit;

  for I := 0 to High(ATextBlock.Parts) do begin
    if ATextBlock.Parts[I].Visible then begin
      BasePartIndex := I;
      break;
    end;
  end;

  if BasePartIndex = -1 then
    exit;

  ARenderTarget.GetDpi(DpiX, DpiY);
  ScaleX := DpiX / 96.0;
  ScaleY := DpiY / 96.0;

  ApplyIndent := ATextBlock.Parts[BasePartIndex].Indent > 0;
  Selection := ATextBlock.Selection;
  if ApplyIndent then begin
    Selection.Positions := Copy(ATextBlock.Selection.Positions);
    for I := 0 to High(Selection.Positions) do begin
      Inc(Selection.Positions[I].From);
      Inc(Selection.Positions[I].&To);
    end;
  end;
  SetLength(Ranges, Length(ATextBlock.Parts));
  CurrentPos := IfThen(ApplyIndent, 1, 0);

  if ApplyIndent then
    FullContent := #$FFFC;

  for I := 0 to High(ATextBlock.Parts) do begin
    if not ATextBlock.Parts[i].Visible or (ATextBlock.Parts[i].Content = '') then begin
      Ranges[I].startPosition := 0;
      Ranges[I].length := 0;
      continue;
    end;

    Ranges[I].startPosition := CurrentPos;
    Ranges[I].length := Length(ATextBlock.Parts[I].Content);

    FullContent += ATextBlock.Parts[I].Content;
    Inc(CurrentPos, Ranges[I].length);
  end;

  if FullContent = '' then
    exit;

  BlockWidth := (ATextBlock.Bounds.Right - ATextBlock.Bounds.Left) / ScaleX;
  BlockHeight := (ATextBlock.Bounds.Bottom - ATextBlock.Bounds.Top) / ScaleY;

  FontName := Win32FontName(ATextBlock.Parts[BasePartIndex].Font);
  FontSize := Win32FontSize(ATextBlock.Parts[BasePartIndex].Font);
  Cacheable := (Length(ATextBlock.Parts) <= 64) and not ApplyIndent and
    (Length(ATextBlock.Parts[BasePartIndex].Overflow) <= 16) and
    (Length(FullContent) <= 4096) and (Length(FontName) <= 256);
  if Cacheable and (Length(ATextBlock.Parts) > 1) then
    Cacheable := Win32TextRunKey(ATextBlock, Ranges, RunKey);
  if Cacheable then begin
    KeyPart := ATextBlock.Parts[BasePartIndex];
    KeyPart.Content := FullContent;
    TextLayout := Win32FindTextLayout(KeyPart, FontName, RunKey, FontSize);
  end;
  LayoutCached := Assigned(TextLayout);
  if LayoutCached then begin
    if TextLayout.GetMaxWidth <> BlockWidth then
      OleCheck(TextLayout.SetMaxWidth(BlockWidth));
    if TextLayout.GetMaxHeight <> BlockHeight then
      OleCheck(TextLayout.SetMaxHeight(BlockHeight));
  end else begin
    OleCheck(GlobalD2DWriteFactory.CreateTextFormat(
      PWideChar(FontName), nil,
      DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
      FontSize, '', TextFormat
    ));

    OleCheck(TextFormat.SetTextAlignment(MapTextAlign(ATextBlock.Parts[BasePartIndex].HorizontalPosition)));
    OleCheck(TextFormat.SetParagraphAlignment(MapParagraphAlign(ATextBlock.Parts[
      BasePartIndex].VerticalPosition)));
    OleCheck(TextFormat.SetWordWrapping(MapWrapping(ATextBlock.Parts[BasePartIndex].Wrap)));

    if ATextBlock.Parts[BasePartIndex].LineHeight <> 0 then
      OleCheck(TextFormat.SetLineSpacing(
        DWRITE_LINE_SPACING_METHOD_UNIFORM,
        ATextBlock.Parts[BasePartIndex].LineHeight,
        ATextBlock.Parts[BasePartIndex].LineHeight * 0.8
      ));

    OleCheck(GlobalD2DWriteFactory.CreateTextLayout(
      PWideChar(FullContent), Length(FullContent), TextFormat,
      BlockWidth, BlockHeight, TextLayout
    ));

    if ATextBlock.Parts[BasePartIndex].Overflow <> '' then begin
      TrimmingOptions.granularity := DWRITE_TRIMMING_GRANULARITY_CHARACTER;
      TrimmingOptions.delimiter := 0;
      TrimmingOptions.delimiterCount := 0;

      CustomTrimmingObject := TWin32CustomTrimmingSign.Create(ATextBlock.Parts[BasePartIndex].Overflow,
        TextFormat);
      OleCheck(TextLayout.SetTrimming(@TrimmingOptions, CustomTrimmingObject));
    end;

    if ApplyIndent then begin
      IndentSpacer := TWin32ParagraphIndentSpacer.Create(ATextBlock.Parts[BasePartIndex].Indent);
      IndentRange.startPosition := 0;
      IndentRange.length := 1;
      OleCheck(TextLayout.SetInlineObject(IndentSpacer, IndentRange));
    end;

    TextLayout.QueryInterface(IDWriteTextLayout1, TextLayout1);
    TextLayout.QueryInterface(IDWriteTextLayout4, TextLayout4);

    for I := 0 to High(Ranges) do begin
      if Ranges[I].length = 0 then
        continue;

      OleCheck(TextLayout.SetFontFamilyName(PWideChar(Win32FontName(ATextBlock.Parts[I].Font)), Ranges[I]));
      OleCheck(TextLayout.SetFontSize(Win32FontSize(ATextBlock.Parts[I].Font), Ranges[I]));
      OleCheck(TextLayout.SetFontStyle(MapFontStyle(ATextBlock.Parts[I].Font.Style), Ranges[I]));

      ApplyOpenTypeFeatures(GlobalD2DWriteFactory, TextLayout, ATextBlock.Parts[I].Font.Variants, Ranges[I]);

      if (ATextBlock.Parts[I].LetterSpacing <> 0) and Assigned(TextLayout1) then
        OleCheck(TextLayout1.SetCharacterSpacing(ATextBlock.Parts[I].LetterSpacing, 0, 0, Ranges[I]));

      if Assigned(TextLayout4) then begin
        AxisValues[0].axisTag := DWRITE_FONT_AXIS_TAG_WEIGHT;
        AxisValues[0].value := ATextBlock.Parts[I].Font.Weight;

        AxisValues[1].axisTag := DWRITE_FONT_AXIS_TAG_WIDTH;
        AxisValues[1].value := ATextBlock.Parts[I].Font.Width * 100;

        OleCheck(TextLayout4.SetFontAxisValues(@AxisValues[0], 2, Ranges[I]));
      end else begin
        if ATextBlock.Parts[I].Font.Width <> 1 then
          raise EInvalidOperation.Create(
              TopazMessage(tmFontWidthRequiresDirectWriteTextLayoutVersion));
        {$R-}
        OleCheck(TextLayout.SetFontWeight(TDWRITE_FONT_WEIGHT(ATextBlock.Parts[I].Font.Weight), Ranges[I]));
        {$R+}
      end;
    end;
    if Cacheable then
      Win32StoreTextLayout(KeyPart, FontName, RunKey, FontSize, TextLayout);
  end;

  DrawingEffects := (Length(ATextBlock.Parts) <> 1) or
    (Length(ATextBlock.Selection.Positions) > 0) or
    (Length(ATextBlock.Parts[BasePartIndex].Decoration) > 0) or
    (ATextBlock.Parts[BasePartIndex].Outline.Size > 0) or
    (ATextBlock.Parts[BasePartIndex].Ruby.Content <> '');
  PlainColors := DrawingEffects and (Length(ATextBlock.Selection.Positions) = 0) and
    not ApplyIndent;
  if PlainColors then
    for I := 0 to High(Ranges) do
      if (Ranges[I].length > 0) and ((Length(ATextBlock.Parts[I].Decoration) > 0) or
        (ATextBlock.Parts[I].Outline.Size > 0) or
        (ATextBlock.Parts[I].Ruby.Content <> '')) then begin
        PlainColors := False;
        break;
      end;
  try
    if PlainColors then begin
      RunBrush := nil;
      for I := 0 to High(Ranges) do begin
        if Ranges[I].length = 0 then
          continue;
        if (RunBrush = nil) or (ATextBlock.Parts[I].Color <> RunColor) then begin
          RunColor := ATextBlock.Parts[I].Color;
          OleCheck(ARenderTarget.CreateSolidColorBrush(TopazColorToD2DColor(RunColor), nil, RunBrush));
        end;
        OleCheck(TextLayout.SetDrawingEffect(RunBrush, Ranges[I]));
      end;
    end else if DrawingEffects then
      for I := 0 to High(Ranges) do begin
        if Ranges[I].length = 0 then
          continue;
        DecorationEffect := TWin32ElementTextEffect.Create(@ATextBlock.Parts[I], I, @Selection);
        OleCheck(TextLayout.SetDrawingEffect(DecorationEffect, Ranges[I]));
      end;

    DrawX := (ATextBlock.Bounds.Left + ATextBlock.Parts[BasePartIndex].Offset.X) / ScaleX;
    DrawY := (ATextBlock.Bounds.Top + ATextBlock.Parts[BasePartIndex].Offset.Y) / ScaleY;
    PixelSpace := False;
    if ASnap and ((ScaleX <> 1) or (ScaleY <> 1)) and
      (ATextBlock.Parts[BasePartIndex].Angle = 0) then begin
      ARenderTarget.GetTransform(SnapTransform);
      if (Abs(SnapTransform._12) < 0.0001) and (Abs(SnapTransform._21) < 0.0001) and
        (SnapTransform._11 > 0) and (SnapTransform._22 > 0) then begin
        WindowX := (Double(DrawX) * SnapTransform._11 + SnapTransform._31 - APaintX) * ScaleX;
        WindowY := (Double(DrawY) * SnapTransform._22 + SnapTransform._32 - APaintY) * ScaleY;
        PixelTransform.Identity;
        PixelTransform._11 := SnapTransform._11 * ScaleX;
        PixelTransform._22 := SnapTransform._22 * ScaleY;
        PixelTransform._31 := Floor(WindowX + 0.4375) + Round(Double(APaintX) * ScaleX);
        PixelTransform._32 := Floor(WindowY + 0.4375) + Round(Double(APaintY) * ScaleY);
        PixelSpace := True;
      end;
    end;

    RubyOffset := FontSize * 0.45;

    ClipRect := TD2D1_RECT_F.Create(
      ATextBlock.Bounds.Left / ScaleX - RubyOffset,
      ATextBlock.Bounds.Top / ScaleY - RubyOffset,
      ATextBlock.Bounds.Right / ScaleX + RubyOffset,
      ATextBlock.Bounds.Bottom / ScaleY + RubyOffset
    );

    ARenderTarget.PushAxisAlignedClip(ClipRect, D2D1_ANTIALIAS_MODE_ALIASED);
    RestoreTransform := PixelSpace or (ATextBlock.Parts[BasePartIndex].Angle <> 0) or
      DrawingEffects or ApplyIndent or (ATextBlock.Parts[BasePartIndex].Overflow <> '');
    if RestoreTransform then
      ARenderTarget.GetTransform(OldTransform);
    try
      if PixelSpace then begin
        ARenderTarget.SetDpi(96, 96);
        ARenderTarget.SetTransform(PixelTransform);
        DrawX := 0;
        DrawY := 0;
      end;
      if ATextBlock.Parts[BasePartIndex].Angle <> 0 then begin
        MatTransform := OldTransform;
        MatTransform.Rotation(ATextBlock.Parts[BasePartIndex].Angle, Point2F(DrawX, DrawY));
        ARenderTarget.SetTransform(MatTransform);
      end;

      if (PlainColors or not DrawingEffects) and not ApplyIndent and
        (ATextBlock.Parts[BasePartIndex].Overflow = '') then
        ARenderTarget.DrawTextLayout(Point2F(DrawX, DrawY), TextLayout,
          ABaseBrush, D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT)
      else begin
        CustomRenderer := TWin32ElementTextRenderer.Create(
          GlobalD2DFactory, GlobalD2DWriteFactory, ARenderTarget, ABaseBrush
        );
        Renderer := CustomRenderer;
        CustomRenderer.RenderSelectionBackgrounds(TextLayout, Selection, DrawX, DrawY);
        OleCheck(TextLayout.Draw(ARenderTarget, Renderer, DrawX, DrawY));
      end;
    finally
      if PixelSpace then
        ARenderTarget.SetDpi(DpiX, DpiY);
      if RestoreTransform then
        ARenderTarget.SetTransform(OldTransform);
      ARenderTarget.PopAxisAlignedClip();
    end;
  finally
    if Cacheable and DrawingEffects then begin
      AllText.startPosition := 0;
      AllText.length := Length(FullContent);
      OleCheck(TextLayout.SetDrawingEffect(nil, AllText));
    end;
  end;
end;

type

  tagMonitorInfo = record
    cbSize: DWord;
    rcMonitor: TRect;
    rcWork: TRect;
    dwFlags: DWord;
  end;

  PMonitorInfo = ^TMonitorInfo;
  TMonitorInfo = tagMonitorInfo;

  tagMonitorInfoExW = record
    cbSize: DWord;
    rcMonitor: TRect;
    rcWork: TRect;
    dwFlags: DWord;
    szDevice: array[0..CCHDEVICENAME - 1] of WideChar;
  end;

  PMonitorInfoExW = ^TMonitorInfoExW;
  TMonitorInfoExW = tagMonitorInfoExW;

  { TOUCHINPUT }

  TOUCHINPUT = record
    x: Integer;
    y: Integer;
    hSource: THandle;
    dwID: DWORD;
    dwFlags: DWORD;
    dwMask: DWORD;
    dwTime: DWORD;
    dwExtraInfo: ULONG_PTR;
    cxContact: DWORD;
    cyContact: DWORD;
  end;

  PTOUCHINPUT = ^TOUCHINPUT;

  { TPOINTER_INFO }

  TPOINTER_INFO = record
    pointerType: UINT;
    pointerId: UINT32;
    frameId: UINT32;
    pointerFlags: UINT;
    sourceDevice: THandle;
    hwndTarget: HWND;
    ptPixelLocation: TPoint;
    ptHimetricLocation: TPoint;
    ptPixelLocationRaw: TPoint;
    ptHimetricLocationRaw: TPoint;
    dwTime: DWORD;
    historyCount: UINT32;
    inputData: INT32;
    dwKeyStates: DWORD;
    PerformanceCount: UINT64;
    ButtonChangeType: UINT;
  end;

  PPOINTER_INFO = ^TPOINTER_INFO;

  { TPOINTER_TOUCH_INFO }

  TPOINTER_TOUCH_INFO = record
    pointerInfo: TPOINTER_INFO;
    touchFlags: UINT;
    touchMask: UINT;
    rcContact: TRect;
    rcContactRaw: TRect;
    orientation: UINT32;
    pressure: UINT32;
  end;

  PPOINTER_TOUCH_INFO = ^TPOINTER_TOUCH_INFO;

  GESTUREINFO = record
    cbSize: UINT;
    dwFlags: DWORD;
    dwID: DWORD;
    hwndTarget: HWND;
    ptsLocation: POINTS;
    dwInstanceID: DWORD;
    dwSequenceID: DWORD;
    ullArguments: ULONGLONG;
    cbExtraArgs: UINT;
  end;

  PGESTUREINFO = ^GESTUREINFO;

  GESTURECONFIG = record
    dwID: DWORD;
    dwWant: DWORD;
    dwBlock: DWORD;
  end;

  PGESTURECONFIG = ^GESTURECONFIG;

  DPI_AWARENESS_CONTEXT = HANDLE;

var
  GetDpiForWindow: function (AHandle: HWND): UINT; stdcall;
  SetThreadDpiAwarenessContext: function (AValue: DPI_AWARENESS_CONTEXT): DPI_AWARENESS_CONTEXT; stdcall;
  GetThreadDpiAwarenessContext: function: DPI_AWARENESS_CONTEXT; stdcall;
  MonitorFromWindow: function (AHandle: HWND; AFlags: DWORD): HMONITOR; stdcall;
  MonitorFromPoint: function (APoint: TPoint; AFlags: DWORD): HMONITOR; stdcall;
  SetWindowCompositionAttribute: function (AHandle: HWND; AData: Pointer): BOOL; stdcall;
  GetMonitorInfo: function (AMonitor: HMONITOR; AInfo: Pointer): BOOL; stdcall;
  IsTouchWindow: function (AHandle: HWND; AFlags: PULONG): BOOL; stdcall;
  RegisterTouchWindow: function (AHandle: HWND; AFlags: ULONG): BOOL; stdcall;
  UnregisterTouchWindow: function (AHandle: HWND): BOOL; stdcall;
  GetTouchInputInfo: function (hTouchInput: THandle; cInputs: UINT; pInputs: PTOUCHINPUT;
    cbSize: Integer): BOOL; stdcall;
  CloseTouchInputHandle: function (hTouchInput: THandle): BOOL; stdcall;
  GetPointerFrameTouchInfo: function (pointerId: UINT32; var pointerCount: UINT32;
    touchInfo: PPOINTER_TOUCH_INFO): BOOL; stdcall;
  GetGestureInfo: function (hGestureInfo: THandle; var pGestureInfo: GESTUREINFO): BOOL; stdcall;
  CloseGestureInfoHandle: function (hGestureInfo: THandle): BOOL; stdcall;
  SetGestureConfig: function (AHandle: HWND; dwReserved: DWORD; cIDs: UINT; var pGestureConfig: GESTURECONFIG;
    cbSize: UINT): BOOL; stdcall;

type

  TTopazWin32UIElementDataType = (
    edtContainer, edtLabel, edtButton
  );

  { TTopazWin32UIElementData }

  TTopazWin32UIElementData = record
  public
    IsSystemNative: Boolean;
    DataType: TTopazWin32UIElementDataType;
  end;

  PTopazWin32UIElementData = ^TTopazWin32UIElementData;

const
  TOPAZ_PRIORITY_PAINT_MESSAGE = WM_APP + 119;

type

  PTopazWin32SolidBrushCache = ^TTopazWin32SolidBrushCache;

  { TTopazWin32SolidBrushCache }

  TTopazWin32SolidBrushCache = record
    Brushes: array[0..31] of ID2D1SolidColorBrush;
    Colors: array[0..31] of TTopazUIColor;
    Count, Next: SizeInt;
  end;

  { TTopazWin32DXContext }

  PTopazWin32DXContext = ^TTopazWin32DXContext;

  { TTopazWin32DXContext }

  TTopazWin32DXContext = record
  public
    WindowHandle: THandle;
    WindowData: PTopazUIWindow;
    D2DContext: ID2D1DeviceContext;
    Surface: IDCompositionVirtualSurface;
    DCompTarget: IDCompositionTarget;
    DCompVisual: IDCompositionVisual2;
    DCompParent: IDCompositionVisual2;
    D2DTarget: ID2D1Bitmap1;
    SolidBrushCache: TTopazWin32SolidBrushCache;
    BufferWidth, BufferHeight: SizeInt;
    PaintRect: TRect;
    PendingRect: TRect;
    PaintPending: Boolean;
    PaintPosted: Boolean;
    PaintStarted: Int64;
    PaintCost: Int64;
    Monitor: HMONITOR;
    FramePeriod: Int64;
    PaintTransform: TD2D1_MATRIX_3X2_F;
    Painting: Boolean;
    PreviousPainter: PTopazWin32DXContext;
    InteractiveResize: Boolean;
    Frame: ID2D1Bitmap1;
    FrameWidth, FrameHeight: SizeInt;
    SurfaceOffset: TPoint;
    Sizing, Replayed, Refreshing: Boolean;
  public
    procedure KeepFrame;
    procedure Init(const AHWND: THandle; const AParent: IDCompositionVisual2 = nil);
    procedure Done;

    procedure Resize(AWidth, AHeight: SizeInt);
    procedure Invalidate(const ARect: TRect; AErase: Boolean = False);
    function BeginPaint(const ADirty: TRect; AFullPaint: Boolean): Boolean;
    procedure EndPaint;
  end;

var
  ActiveCompositionPainter: PTopazWin32DXContext = nil;

{ TTopazWin32DXContext }

procedure TTopazWin32DXContext.Init(const AHWND: THandle; const AParent: IDCompositionVisual2);
var
  WRect: TRect;
  Dpi: Single;
begin
  WindowHandle := AHWND;
  WindowData := TopazApplication^.FindWindow(AHWND);

  if not GetClientRect(WindowHandle, WRect{%H-}) then
    RaiseLastOSError;

  OleCheck(GlobalDCompositionDevice.CreateVirtualSurface(
    Math.Max(1, WRect.Width), Math.Max(1, WRect.Height),
    DXGI_FORMAT_B8G8R8A8_UNORM, DXGI_ALPHA_MODE_PREMULTIPLIED, Surface));
  OleCheck(GlobalD2DDevice.CreateDeviceContext(
    D2D1_DEVICE_CONTEXT_OPTIONS_NONE, D2DContext));
  Dpi := GetDpiForWindow(WindowHandle);
  D2DContext.SetDpi(Dpi, Dpi);

  OleCheck(GlobalDCompositionDevice.CreateVisual(DCompVisual));

  OleCheck(DCompVisual.SetContent(Surface));
  DCompParent := AParent;
  if Assigned(DCompParent) then
    OleCheck(DCompParent.AddVisual(DCompVisual, True, nil))
  else begin
    OleCheck(GlobalDCompositionDevice.CreateTargetForHwnd(WindowHandle, True, DCompTarget));
    OleCheck(DCompTarget.SetRoot(DCompVisual));
  end;

  Resize(WRect.Width, WRect.Height);
  if not Assigned(ActiveCompositionPainter) then
    OleCheck(GlobalDCompositionDevice.Commit);
end;

procedure TTopazWin32DXContext.Done;
begin
  if Assigned(DCompParent) then begin
    OleCheck(DCompParent.RemoveVisual(DCompVisual));
    DCompParent := nil;
    if not Assigned(ActiveCompositionPainter) then
      OleCheck(GlobalDCompositionDevice.Commit);
  end;

  WindowHandle := 0;
  WindowData := nil;

  if Assigned(D2DContext) then
    D2DContext.SetTarget(nil);

  Surface := nil;
  DCompTarget := nil;
  DCompVisual := nil;
  D2DTarget := nil;
  Frame := nil;
  FrameWidth := 0;
  FrameHeight := 0;
  Sizing := False;
  Refreshing := False;
  SolidBrushCache := Default(TTopazWin32SolidBrushCache);
  D2DContext := nil;
  BufferWidth := 0;
  BufferHeight := 0;
  Painting := False;
  PaintPending := False;
  PaintPosted := False;
  InteractiveResize := False;
end;

procedure TTopazWin32DXContext.Resize(AWidth, AHeight: SizeInt);
begin
  if (AWidth <= 0) or (AHeight <= 0) or not Assigned(Surface) then
    exit;

  if (BufferWidth = AWidth) and (BufferHeight = AHeight) then
    exit;

  OleCheck(Surface.Resize(AWidth, AHeight));
  BufferWidth := AWidth;
  BufferHeight := AHeight;
end;

procedure TTopazWin32DXContext.Invalidate(const ARect: TRect; AErase: Boolean);
var
  Client, Damage: TRect;
begin
  if not GetClientRect(WindowHandle, Client) then
    RaiseLastOSError;
  if not IntersectRect(Damage, ARect, Client) then
    exit;

  if PaintPending then
    UnionRect(PendingRect, PendingRect, Damage)
  else
    PendingRect := Damage;

  PaintPending := True;

  if not InvalidateRect(WindowHandle, @Damage, AErase) then
    RaiseLastOSError;

  if Assigned(WindowData) and not Painting and not PaintPosted and
    IsWindowVisible(WindowHandle) then begin
    if not PostMessageW(WindowHandle, TOPAZ_PRIORITY_PAINT_MESSAGE, 0, LPARAM(@Self)) then
      RaiseLastOSError;
    PaintPosted := True;
  end;
end;

function TTopazWin32DXContext.BeginPaint(const ADirty: TRect;
  AFullPaint: Boolean): Boolean;
var
  Client: TRect;
  DpiX, DpiY: Single;
  Clip: TD2D1_RECT_F;
  DrawSurface: IDXGISurface;
  Offset: TPoint;
  BProps: TD2D1_BITMAP_PROPERTIES1;
begin
  QueryPerformanceCounter(PaintStarted);
  Result := False;
  if Painting then
    exit;

  if not GetClientRect(WindowHandle, Client) then
    RaiseLastOSError;
  if IsRectEmpty(Client) then
    exit;
  AFullPaint := AFullPaint or (BufferWidth <> Client.Width) or
    (BufferHeight <> Client.Height);
  Resize(Client.Width, Client.Height);
  if AFullPaint then
    PaintRect := Client
  else if not IntersectRect(PaintRect, ADirty, Client) then
    exit;

  PreviousPainter := ActiveCompositionPainter;
  if Assigned(PreviousPainter) then
    OleCheck(PreviousPainter^.Surface.SuspendDraw);
  try
    OleCheck(Surface.BeginDraw(@PaintRect, IDXGISurface, DrawSurface, @Offset));
    try
      D2DContext.GetDpi(DpiX, DpiY);
      FillChar(BProps{%H-}, SizeOf(BProps), 0);
      BProps.bitmapOptions := D2D1_BITMAP_OPTIONS_TARGET_CANNOT_DRAW;
      BProps.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
      BProps.pixelFormat.alphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
      BProps.dpiX := DpiX;
      BProps.dpiY := DpiY;
      OleCheck(D2DContext.CreateBitmapFromDxgiSurface(DrawSurface, BProps, D2DTarget));
      D2DContext.SetTarget(D2DTarget);
    except
      D2DContext.SetTarget(nil);
      D2DTarget := nil;
      OleCheck(Surface.EndDraw);
      raise;
    end;
  except
    if Assigned(PreviousPainter) then
      OleCheck(PreviousPainter^.Surface.ResumeDraw);
    PreviousPainter := nil;
    raise;
  end;

  ActiveCompositionPainter := @Self;
  PaintTransform.Identity;
  PaintTransform._31 := (Offset.X - PaintRect.Left) * 96 / DpiX;
  PaintTransform._32 := (Offset.Y - PaintRect.Top) * 96 / DpiY;
  D2DContext.SetTransform(PaintTransform);
  D2DContext.BeginDraw();
  Clip := TD2D1_RECT_F.Create(PaintRect.Left * 96 / DpiX,
    PaintRect.Top * 96 / DpiY, PaintRect.Right * 96 / DpiX,
    PaintRect.Bottom * 96 / DpiY);
  D2DContext.PushAxisAlignedClip(Clip, D2D1_ANTIALIAS_MODE_ALIASED);
  if Assigned(WindowData) then
    D2DContext.Clear(TopazColorToD2DColor(WindowData^.Color))
  else
    D2DContext.Clear(ColorF(0, 0, 0, 0));
  SurfaceOffset := Offset;
  Replayed := False;
  Painting := True;
  Result := True;
end;

{ A copy of what is on screen, so that components can be shown from it while their size is being dragged. }
procedure TTopazWin32DXContext.KeepFrame;
var
  Props: TD2D1_BITMAP_PROPERTIES1;
  Size: TD2D1_SIZE_U;
  DpiX, DpiY: Single;
  Source: TD2D1_RECT_U;
  Point: TD2D1_POINT_2U;
begin
  if Assigned(DCompParent) then
    exit;
  if (FrameWidth <> BufferWidth) or (FrameHeight <> BufferHeight) then begin
    if (PaintRect.Width < BufferWidth) or (PaintRect.Height < BufferHeight) then
      exit;
    FillChar(Props{%H-}, SizeOf(Props), 0);
    D2DContext.GetDpi(DpiX, DpiY);
    Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
    Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
    Props.dpiX := DpiX;
    Props.dpiY := DpiY;
    Size.width := BufferWidth;
    Size.height := BufferHeight;
    Frame := nil;
    FrameWidth := 0;
    FrameHeight := 0;
    if Failed(D2DContext.CreateBitmap(Size, nil, 0, @Props, Frame)) then
      exit;
    FrameWidth := BufferWidth;
    FrameHeight := BufferHeight;
  end;
  Point.x := PaintRect.Left;
  Point.y := PaintRect.Top;
  Source.left := SurfaceOffset.X;
  Source.top := SurfaceOffset.Y;
  Source.right := SurfaceOffset.X + PaintRect.Width;
  Source.bottom := SurfaceOffset.Y + PaintRect.Height;
  if Failed(Frame.CopyFromRenderTarget(Point, D2DContext, Source)) then
    Frame := nil;
  if not Assigned(Frame) then begin
    FrameWidth := 0;
    FrameHeight := 0;
  end;
end;

procedure TTopazWin32DXContext.EndPaint;
var
  DrawResult, SurfaceResult, ResumeResult: HRESULT;
  Finished: Int64;
begin
  if not Painting then
    exit;

  D2DContext.PopAxisAlignedClip;
  if not Replayed then
    KeepFrame;
  Refreshing := False;
  DrawResult := D2DContext.EndDraw();
  D2DContext.SetTarget(nil);
  D2DTarget := nil;
  SurfaceResult := Surface.EndDraw();
  Painting := False;
  QueryPerformanceCounter(Finished);
  PaintCost := Finished - PaintStarted;
  ActiveCompositionPainter := PreviousPainter;
  PreviousPainter := nil;
  ResumeResult := S_OK;

  if Assigned(ActiveCompositionPainter) then
    ResumeResult := ActiveCompositionPainter^.Surface.ResumeDraw();

  OleCheck(DrawResult);
  OleCheck(SurfaceResult);
  OleCheck(ResumeResult);

  if not Assigned(ActiveCompositionPainter) then
    OleCheck(GlobalDCompositionDevice.Commit);
end;

const
  WIN_CLICK_TIMER_ID = $CC0CC0CC;
  WIN_SCROLL_TIMER_ID = $CC0CC0CD;
  WIN_SCROLLBAR_TIMER_ID = $CC0CC0CE;
  WIN_POPUP_FADE_TIMER_ID = $CC0CC0CF;
  WIN_POPUP_WATCH_TIMER_ID = $CC0CC0D1;
  WIN_ANIMATION_FRAME_TIMER_ID = $CC0CC0D0;
  WIN_DELAYED_FRAME_TIMER_ID = $CC0CC0D2;
  WIN_MODAL_LOOP_TIMER_ID = $CC0CC0D3;
  WIN_SIZING_TIMER_ID = $CC0CC0D4;
  WIN_SIZING_PAUSE = 100;

  MONITOR_DEFAULTTONULL = 0;
  MONITOR_DEFAULTTOPRIMARY = 1;
  MONITOR_DEFAULTTONEAREST = 2;

  WM_TOUCH = $0240;
  WM_POINTERCAPTURECHANGED = $024C;
  WM_POINTERDOWN = $0246;
  WM_POINTERUPDATE = $0245;
  WM_POINTERUP = $0247;
  WM_POINTERENTER = $0249;
  WM_POINTERLEAVE = $024A;
  WM_TABLET_QUERYSYSTEMGESTURESTATUS = $02CC;

  TOUCHEVENTF_MOVE = $0001;
  TOUCHEVENTF_DOWN = $0002;
  TOUCHEVENTF_UP = $0004;

  PT_POINTER = 1;
  PT_TOUCH = 2;
  PT_PEN = 3;

  POINTER_FLAG_DOWN = $00010000;
  POINTER_FLAG_UPDATE = $00020000;
  POINTER_FLAG_UP = $00040000;
  POINTER_FLAG_CANCELED = $000008000;

  TABLET_ROTATE_GESTURE_ENABLE = $02000000;
  GC_ALLGESTURES = $00000001;

  GID_BEGIN = 1;
  GID_END = 2;
  GID_ZOOM = 3;
  GID_PAN = 4;
  GID_ROTATE = 5;
  GID_TWOFINGERTAP = 6;
  GID_PRESSANDTAP = 7;

  DPI_AWARENESS_CONTEXT_UNAWARE = DPI_AWARENESS_CONTEXT(-1);
  DPI_AWARENESS_CONTEXT_SYSTEM_AWARE = DPI_AWARENESS_CONTEXT(-2);
  DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE = DPI_AWARENESS_CONTEXT(-3);
  DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = DPI_AWARENESS_CONTEXT(-4);

  WM_GETDPISCALEDSIZE = $02E4;

  TOPAZ_WND_CLASS_NAME: PWideChar = 'TopazWindowClass';

  TOPAZ_WND_BORDER_STYLE_BASE = WS_CLIPCHILDREN or WS_CLIPSIBLINGS;
  TOPAZ_WND_BORDER_STYLES_MASK = WS_OVERLAPPED or WS_THICKFRAME or WS_CAPTION or WS_POPUP or WS_BORDER;
  TOPAZ_WND_BORDER_STYLES: array[TTopazUIWindowBorderStyle] of DWORD = (
    WS_OVERLAPPED or WS_THICKFRAME or WS_CAPTION,
    WS_POPUP or WS_BORDER or WS_CAPTION,
    WS_OVERLAPPED or WS_BORDER or WS_CAPTION,
    WS_POPUP
  );
  TOPAZ_WND_BORDER_EX_STYLE_BASE = 0;
  TOPAZ_WND_BORDER_EX_STYLES_MASK = WS_EX_DLGMODALFRAME or WS_EX_WINDOWEDGE or WS_EX_TOOLWINDOW;
  TOPAZ_WND_BORDER_EX_STYLES: array[TTopazUIWindowBorderStyle] of DWORD = (
    0,
    WS_EX_DLGMODALFRAME or WS_EX_WINDOWEDGE,
    WS_EX_TOOLWINDOW,
    0
  );

function TopazToColorRef(AColor: TTopazUIColor): TCOLORREF; inline;
begin
  AColor := AColor shr 8;
  Result := (AColor shr 16) or (AColor and $FF00) or ((AColor and $FF) shl 16);
end;

function DescaleValue(AHandle: HWND; AValue: Double): Double; overload;
begin
  Result := AValue;

  if Assigned(GetDpiForWindow) then
    Result := 96 / GetDpiForWindow(AHandle) * AValue;
end;

function DescaleValue(AHandle: HWND; AValue: Int64): Int64; overload;
begin
  Result := Round(DescaleValue(AHandle, Double(AValue)));
end;

function IsWindowMaximized(AHandle: HWND): Boolean;
var
  Plc: WINDOWPLACEMENT;
begin
  FillChar(Plc{%H-}, SizeOf(Plc), 0);
  Plc.length := SizeOf(Plc);

  Result := GetWindowPlacement(AHandle, Plc) and (Plc.showCmd = SW_SHOWMAXIMIZED);
end;

function Win32CaptionHit(AWindow: PTopazUIWindow): LRESULT;
var
  I: SizeInt;
  X: Integer;
begin
  Result := HTCLIENT;
  if AWindow^.Titlebar.Visible or (AWindow^.TitlebarSpan <= 0) then
    exit;
  if AWindow^.MousePosition.Y >= AWindow^.ScaleValue(AWindow^.TitlebarSpan) then
    exit;
  X := AWindow^.MousePosition.X;
  if (AWindow^.MaxButtonRight > AWindow^.MaxButtonLeft) and
    (X >= AWindow^.ScaleValue(AWindow^.MaxButtonLeft)) and (X < AWindow^.ScaleValue(AWindow^.MaxButtonRight)) and
    (AWindow^.MousePosition.Y > 0) then
      exit(HTMAXBUTTON);
  I := 0;
  while I < Length(AWindow^.CaptionAreas) do begin
    if (X >= AWindow^.ScaleValue(AWindow^.CaptionAreas[I])) and
      (X < AWindow^.ScaleValue(AWindow^.CaptionAreas[I + 1])) then
        exit(HTCAPTION);
    Inc(I, 2);
  end;
end;

procedure WindowFrameChanged(AHandle: HWND);
var
  WRect: TRect;
begin
  GetWindowRect(AHandle, WRect{%H-});
  SetWindowPos(AHandle, 0, WRect.Left, WRect.Top,
    WRect.Right - WRect.Left, WRect.Bottom - WRect.Top,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

procedure UpdateWindowStyle(AHandle: HWND; AStyle, AStyleMask: LONG_PTR);
var
  CurrentStyle,
  NewStyle: LONG_PTR;
begin
  CurrentStyle := GetWindowLongPtrW(AHandle, GWL_STYLE);
  NewStyle := (AStyle and AStyleMask) or (CurrentStyle and (not AStyleMask));
  SetWindowLongPtrW(AHandle, GWL_STYLE, NewStyle);
end;

procedure UpdateWindowExStyle(AHandle: HWND; AStyle, AStyleMask: LONG_PTR);
var
  CurrentStyle,
  NewStyle: LONG_PTR;
begin
  CurrentStyle := GetWindowLongPtrW(AHandle, GWL_EXSTYLE);
  NewStyle := (AStyle and AStyleMask) or (CurrentStyle and (not AStyleMask));
  SetWindowLongPtrW(AHandle, GWL_EXSTYLE, NewStyle);
end;

type

  { TTopazWin32GestureState }

  TTopazWin32GestureState = record
  public
    ZoomStartDistance: UINT;
    LastZoomDistance: UINT;
    RotationStartAngle: Double;
    LastRotationAngle: Double;
  end;

  { TTopazWin32WindowMetadata }

  TTopazWin32WindowMetadata = packed record
  public
    DXContext: TTopazWin32DXContext;
    GestureState: TTopazWin32GestureState;
    ClickCount: UInt16;
    LayoutPending: Boolean;
    ScrollPending: Boolean;
    CompositionPending: Boolean;
    PaintInProgress: Boolean;
    AnimationFramePending: Boolean;
    ScrollFramePending: Boolean;
    DelayedFrameDue: QWord;
    FadeStarted: QWord;
    FadeDuration: Integer;
    FadeEffect: IDCompositionEffectGroup;
    FadeVisual: IDCompositionVisual3;
    FadeTargetX, FadeTargetY, FadeSlideOffset: LongInt;
    WatchRect: TRect;
    PopupSlideDirection: LongInt;
    PopupMode: Boolean;
    RenderedBeforeShow: Boolean;
    TaskIDs: array of PtrUInt;
    ElementsChanged, HasNativeControls, HasScrollbars: Boolean;
    ScrollAnimations, ScrollbarAnimations: TTopazUIElements;
    FullScreenApplied: Boolean;
    FullScreenStyle: LONG_PTR;
    FullScreenPlacement: WINDOWPLACEMENT;
  public
    procedure Init;
    procedure Done;
  end;

  PTopazWin32WindowMetadata = ^TTopazWin32WindowMetadata;

{ TTopazWin32WindowMetadata }

procedure TTopazWin32WindowMetadata.Init;
begin
  FillChar(DXContext, SizeOf(DXContext), 0);
  FillChar(GestureState, SizeOf(GestureState), 0);
  ClickCount := 0;
  LayoutPending := False;
  ElementsChanged := True;
  HasNativeControls := False;
  HasScrollbars := False;
  FullScreenApplied := False;
  ScrollAnimations := nil;
  ScrollbarAnimations := nil;
  ScrollPending := False;
  CompositionPending := False;
  PaintInProgress := False;
  AnimationFramePending := False;
  ScrollFramePending := False;
  DelayedFrameDue := 0;
  FadeStarted := 0;
  FadeDuration := 0;
  FadeEffect := nil;
  FadeVisual := nil;
  FadeTargetX := 0;
  FadeTargetY := 0;
  FadeSlideOffset := 0;
  PopupSlideDirection := -1;
  PopupMode := False;
  RenderedBeforeShow := False;
  TaskIDs := nil;
end;

procedure TTopazWin32WindowMetadata.Done;
begin
  FadeEffect := nil;
  FadeVisual := nil;
  TaskIDs := nil;
  DXContext.Done;
end;

procedure Win32SetFadeOpacity(AWindow: PTopazUIWindow; AOpacity: Single);
var
  Meta: PTopazWin32WindowMetadata;
  QueryResult: HRESULT;
begin
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  if not Assigned(Meta^.FadeVisual) and not Assigned(Meta^.FadeEffect) then begin
    QueryResult := Meta^.DXContext.DCompVisual.QueryInterface(IDCompositionVisual3,
      Meta^.FadeVisual);
    if QueryResult = LongInt(E_NOINTERFACE) then begin
      OleCheck(GlobalDCompositionDevice.CreateEffectGroup(Meta^.FadeEffect));
      OleCheck(Meta^.DXContext.DCompVisual.SetEffect(Meta^.FadeEffect));
    end else
      OleCheck(QueryResult);
  end;
  if Assigned(Meta^.FadeVisual) then
    OleCheck(Meta^.FadeVisual.SetOpacityValue(AOpacity))
  else
    OleCheck(Meta^.FadeEffect.SetOpacityValue(AOpacity));
  if not Assigned(ActiveCompositionPainter) then
    OleCheck(GlobalDCompositionDevice.Commit);
end;

procedure Win32ResetFadeOffset(AWindow: PTopazUIWindow);
var
  Meta: PTopazWin32WindowMetadata;
begin
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  if Assigned(Meta) and Assigned(Meta^.DXContext.DCompVisual) then
    OleCheck(Meta^.DXContext.DCompVisual.SetOffsetY(Single(0)));
end;

function Win32CubicAnimation(AStart, AEnd: Single; ADuration: Double;
  out AAnimation: IDCompositionAnimation): Boolean;
var
  Delta: Double;
begin
  Result := False;
  AAnimation := nil;
  if not Assigned(GlobalDCompositionDevice) or (ADuration <= 0) then
    exit;
  if Failed(GlobalDCompositionDevice.CreateAnimation(AAnimation)) then
    exit;
  Delta := AEnd - AStart;
  OleCheck(AAnimation.AddCubic(0, AStart, 3 * Delta / ADuration,
    -3 * Delta / Sqr(ADuration), Delta / (Sqr(ADuration) * ADuration)));
  OleCheck(AAnimation._End(ADuration, AEnd));
  Result := True;
end;

const
  TOPAZ_ANIMATION_FRAME_MESSAGE = WM_APP + 120;

var
  Win32FrameLock: TRTLCriticalSection;
  Win32FrameWindows: array of HWND;
  Win32FrameEvent: THandle = 0;
  Win32FrameThread: TThreadID = 0;
  Win32FrameStopping: LongInt = 0;

function Win32FrameClock(AData: Pointer): PtrInt;
var
  Targets: array of HWND;
  I: SizeInt;
  Started, Finished, Frequency: Int64;
begin
  Result := 0;
  QueryPerformanceFrequency(Frequency);
  while WaitForSingleObject(Win32FrameEvent, INFINITE) = WAIT_OBJECT_0 do begin
    if InterlockedExchangeAdd(Win32FrameStopping, 0) <> 0 then
      break;
    QueryPerformanceCounter(Started);
    if not Assigned(DwmFlush) or Failed(DwmFlush()) then
      Sleep(15)
    else begin
      QueryPerformanceCounter(Finished);
      if (Finished - Started) * 1000 < Frequency * 2 then
        Sleep(1);
    end;
    if InterlockedExchangeAdd(Win32FrameStopping, 0) <> 0 then
      break;
    EnterCriticalSection(Win32FrameLock);
    try
      Targets := Win32FrameWindows;
      Win32FrameWindows := nil;
    finally
      LeaveCriticalSection(Win32FrameLock);
    end;
    for I := 0 to High(Targets) do
      PostMessageW(Targets[I], TOPAZ_ANIMATION_FRAME_MESSAGE, 0, 0);
    Targets := nil;
  end;
end;

function Win32RequestFrame(AHandle: HWND): Boolean;
var
  I: SizeInt;
  Queued: Boolean;
begin
  if Win32FrameThread = 0 then begin
    InitCriticalSection(Win32FrameLock);
    Win32FrameEvent := CreateEventW(nil, False, False, nil);
    if Win32FrameEvent = 0 then begin
      DoneCriticalSection(Win32FrameLock);
      exit(False);
    end;
    Win32FrameStopping := 0;
    Win32FrameThread := BeginThread(@Win32FrameClock, nil);
    if Win32FrameThread = 0 then begin
      CloseHandle(Win32FrameEvent);
      Win32FrameEvent := 0;
      DoneCriticalSection(Win32FrameLock);
      exit(False);
    end;
  end;
  EnterCriticalSection(Win32FrameLock);
  try
    Queued := False;
    for I := 0 to High(Win32FrameWindows) do
      if Win32FrameWindows[I] = AHandle then
        Queued := True;
    if not Queued then
      Insert(AHandle, Win32FrameWindows, Length(Win32FrameWindows));
  finally
    LeaveCriticalSection(Win32FrameLock);
  end;
  SetEvent(Win32FrameEvent);
  Result := True;
end;

procedure Win32StopFrameClock;
begin
  if Win32FrameThread = 0 then
    exit;
  InterlockedExchange(Win32FrameStopping, 1);
  SetEvent(Win32FrameEvent);
  WaitForThreadTerminate(Win32FrameThread, 1000);
  CloseThread(Win32FrameThread);
  Win32FrameThread := 0;
  CloseHandle(Win32FrameEvent);
  Win32FrameEvent := 0;
  Win32FrameWindows := nil;
  DoneCriticalSection(Win32FrameLock);
end;

procedure Win32SetFadePosition(AWindow: PTopazUIWindow; ARemaining: Double);
var
  Meta: PTopazWin32WindowMetadata;
begin
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  if Meta^.FadeSlideOffset = 0 then
    exit;
  if not SetWindowPos(AWindow^.Base.Handle, 0, Meta^.FadeTargetX,
    Meta^.FadeTargetY + Round(Meta^.FadeSlideOffset * ARemaining), 0, 0,
    SWP_NOZORDER or SWP_NOSIZE or SWP_NOACTIVATE) then
    RaiseLastOSError;
end;

const
  TOPAZ_WH_MOUSE_LL = 14;
  TOPAZ_POPUP_DISMISS_MESSAGE = WM_APP + 118;

var
  CapturedPopup: PTopazUIWindow = nil;
  PopupMouseHook: HHOOK = 0;
  PopupHookWindow: Pointer = nil;
  PopupHookThread: THandle = 0;
  PopupHookThreadID: DWORD = 0;
  PopupHookReady: THandle = 0;
  PopupHookStop: THandle = 0;
  PopupHookError: LongInt = 0;
  PopupHookGeneration: LongInt = 0;

function Win32PopupMouseHook(ACode: LongInt; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT; stdcall;
var
  Bounds: TRect;
  PopupHandle: HWND;
  Generation: LongInt;
begin
  Result := CallNextHookEx(PopupMouseHook, ACode, AWParam, ALParam);
  if (ACode <> HC_ACTION) or
    ((AWParam <> WM_LBUTTONDOWN) and (AWParam <> WM_RBUTTONDOWN) and
     (AWParam <> WM_MBUTTONDOWN) and (AWParam <> WM_XBUTTONDOWN)) then
    exit;

  Generation := InterlockedExchangeAdd(PopupHookGeneration, 0);
  PopupHandle := HWND(PtrUInt(InterlockedCompareExchangePointer(
    PopupHookWindow, nil, nil)));
  if PopupHandle <> 0 then begin
    if not GetWindowRect(PopupHandle, Bounds) or
      not PtInRect(Bounds, PPoint(ALParam)^) then begin
      if Generation = InterlockedExchangeAdd(PopupHookGeneration, 0) then begin
        if not PostMessageW(PopupHandle, TOPAZ_POPUP_DISMISS_MESSAGE,
          WPARAM(DWORD(Generation)),
          MAKELPARAM(PPoint(ALParam)^.X, PPoint(ALParam)^.Y)) then
          InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
      end;
    end;
  end;
end;

function Win32PopupHookThread(AParameter: Pointer): DWORD; stdcall;
var
  Msg: TMsg;
  WaitResult: DWORD;
begin
  if Assigned(SetThreadDpiAwarenessContext) and
    (SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) = 0) and
    (SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE) = 0) then begin
    if GetLastError = 0 then
      SetLastError(ERROR_INVALID_PARAMETER);
    InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
    if not SetEvent(PopupHookReady) then
      InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
    exit(0);
  end;
  PeekMessageW(Msg, 0, WM_USER, WM_USER, PM_NOREMOVE);
  PopupMouseHook := SetWindowsHookExW(TOPAZ_WH_MOUSE_LL,
    @Win32PopupMouseHook, HINSTANCE, 0);
  if PopupMouseHook = 0 then
    InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
  if not SetEvent(PopupHookReady) then
    InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0)
  else if PopupMouseHook <> 0 then begin
    while True do begin
      WaitResult := MsgWaitForMultipleObjects(1, PopupHookStop, False,
        INFINITE, QS_ALLINPUT);
      if WaitResult = WAIT_OBJECT_0 then
        break;
      if WaitResult <> WAIT_OBJECT_0 + 1 then begin
        InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
        break;
      end;
      while PeekMessageW(Msg, 0, 0, 0, PM_REMOVE) do begin
        TranslateMessage(Msg);
        DispatchMessageW(Msg);
      end;
    end;
  end;
  if PopupMouseHook <> 0 then begin
    if not UnhookWindowsHookEx(PopupMouseHook) then
      InterlockedCompareExchange(PopupHookError, LongInt(GetLastError), 0);
    PopupMouseHook := 0;
  end;
  Result := 0;
end;

procedure Win32RemovePopupHook; forward;

procedure Win32StartPopupHook;
var
  ErrorCode: DWORD;
  WaitResult: DWORD;
  WaitHandles: TWOHandleArray;
begin
  if PopupHookThread <> 0 then begin
    WaitResult := WaitForSingleObject(PopupHookThread, 0);
    if WaitResult = WAIT_TIMEOUT then
      exit;
    if WaitResult = WAIT_FAILED then
      RaiseLastOSError;
    Win32RemovePopupHook;
    raise EInvalidOperation.Create(TopazMessage(tmPopupMouseHookThreadStoppedUnexpectedly));
  end;
  PopupHookError := 0;
  PopupHookReady := CreateEvent(nil, True, False, nil);
  if PopupHookReady = 0 then
    RaiseLastOSError;
  PopupHookStop := CreateEvent(nil, True, False, nil);
  if PopupHookStop = 0 then begin
    ErrorCode := GetLastError;
    CloseHandle(PopupHookReady);
    PopupHookReady := 0;
    RaiseLastOSError(ErrorCode);
  end;
  PopupHookThread := CreateThread(nil, 0, @Win32PopupHookThread, nil, 0,
    PopupHookThreadID);
  if PopupHookThread = 0 then begin
    ErrorCode := GetLastError;
    CloseHandle(PopupHookReady);
    CloseHandle(PopupHookStop);
    PopupHookReady := 0;
    PopupHookStop := 0;
    RaiseLastOSError(ErrorCode);
  end;
  WaitHandles[0] := PopupHookReady;
  WaitHandles[1] := PopupHookThread;
  WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, INFINITE);
  if WaitResult <> WAIT_OBJECT_0 then begin
    if WaitResult = WAIT_FAILED then begin
      ErrorCode := GetLastError;
      Win32RemovePopupHook;
      RaiseLastOSError(ErrorCode);
    end;
    Win32RemovePopupHook;
    raise EInvalidOperation.Create(
        TopazMessage(tmPopupMouseHookThreadStoppedDuringStartup));
  end;
  if PopupMouseHook = 0 then begin
    Win32RemovePopupHook;
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotInstallPopupMouseHook));
  end;
end;

procedure Win32RemovePopupHook;
var
  ErrorCode: DWORD;
begin
  System.InterlockedExchange(PopupHookWindow, nil);
  if PopupHookThread = 0 then
    exit;
  if not SetEvent(PopupHookStop) then
    RaiseLastOSError;
  if WaitForSingleObject(PopupHookThread, INFINITE) <> WAIT_OBJECT_0 then
    RaiseLastOSError;
  ErrorCode := DWORD(InterlockedExchangeAdd(PopupHookError, 0));
  CloseHandle(PopupHookThread);
  CloseHandle(PopupHookReady);
  CloseHandle(PopupHookStop);
  PopupHookThread := 0;
  PopupHookReady := 0;
  PopupHookStop := 0;
  PopupHookThreadID := 0;
  if ErrorCode <> 0 then
    RaiseLastOSError(ErrorCode);
end;

procedure Win32CapturePopup(AWindow: PTopazUIWindow);
var
  PreviousPopup: PTopazUIWindow;
begin
  PreviousPopup := CapturedPopup;
  Win32StartPopupHook;
  System.InterlockedExchange(PopupHookWindow, nil);
  InterlockedIncrement(PopupHookGeneration);
  CapturedPopup := AWindow;
  System.InterlockedExchange(PopupHookWindow, Pointer(PtrUInt(AWindow^.Base.Handle)));
  SetCapture(AWindow^.Base.Handle);
  if GetCapture <> AWindow^.Base.Handle then begin
    if Assigned(PreviousPopup) and (GetCapture = PreviousPopup^.Base.Handle) then begin
      CapturedPopup := PreviousPopup;
      System.InterlockedExchange(PopupHookWindow, Pointer(PtrUInt(PreviousPopup^.Base.Handle)));
    end else begin
      CapturedPopup := nil;
      Win32RemovePopupHook;
    end;
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotCapturePopupMouseInput));
  end;
end;

procedure Win32ForgetAnimations(AElement: PTopazUIElement); forward;
procedure Win32TrackAnimation(var AList: TTopazUIElements; AElement: PTopazUIElement); forward;

{$i topaz.ui.windows.elements.inc}
{$i topaz.ui.windows.menus.inc}
{$i topaz.ui.windows.tray.inc}
{$i topaz.ui.windows.toast.inc}

function Win32PopupParentAtPoint(AWindow: PTopazUIWindow;
  const APoint: TPoint; AIncludeOwner: Boolean = False): PTopazUIWindow;
var
  Bounds: TRect;
begin
  Result := nil;
  if not GetWindowRect(AWindow^.Base.Handle, Bounds) then
    RaiseLastOSError;
  if PtInRect(Bounds, APoint) then
    exit;
  Result := AWindow^.Parent;
  while Assigned(Result) and Assigned(Result^.Base.Metadata) and
    PTopazWin32WindowMetadata(Result^.Base.Metadata)^.PopupMode do begin
    if IsWindowVisible(Result^.Base.Handle) then begin
      if not GetWindowRect(Result^.Base.Handle, Bounds) then
        RaiseLastOSError;
      if PtInRect(Bounds, APoint) then
        exit;
    end;
    Result := Result^.Parent;
  end;
  if AIncludeOwner and Assigned(Result) and IsWindowVisible(Result^.Base.Handle) then begin
    if not GetWindowRect(Result^.Base.Handle, Bounds) then
      RaiseLastOSError;
    if PtInRect(Bounds, APoint) then
      exit;
  end;
  Result := nil;
end;

procedure Win32RoutePopupOwnerHover(AOwner: PTopazUIWindow; const AScreenPoint: TPoint);
var
  P: TPoint;
  Scale: Double;
  Element: PTopazUIElement;
  Origin: TPointF;
  Event: TTopazUIEvent;
begin
  P := AScreenPoint;
  if not ScreenToClient(AOwner^.Base.Handle, P) then
    RaiseLastOSError;
  Scale := AOwner^.PPI / 96;
  if Scale <= 0 then
    Scale := 1;
  Element := AOwner^.HitTestElements(P.X / Scale, P.Y / Scale);
  while Assigned(Element) do begin
    if Element^.Base.Handlers.Has('popuphover') then begin
      Origin := Element^.AbsoluteOrigin;
      Event := TTopazUIEvent.Create(uieMouseMove, Element);
      Event.LocalPosition := Point(Round(P.X / Scale - Origin.X),
        Round(P.Y / Scale - Origin.Y));
      Event.GlobalPosition := AScreenPoint;
      Element^.Base.Handlers.Fire('popuphover', @Event);
      exit;
    end;
    if Element^.ParentType <> eptElement then
      exit;
    Element := Element^.ParentElement;
  end;
end;

const
  TOPAZ_SYSTEM_TASK_FIRST = $1000;
  TOPAZ_SYSTEM_TASK_LIMIT = $F000;
  TOPAZ_SYSTEM_TASK_SEPARATOR = $0FF0;
  TOPAZ_SYSTEM_TASK_CAPACITY = (TOPAZ_SYSTEM_TASK_LIMIT - TOPAZ_SYSTEM_TASK_FIRST) div $10;

procedure Win32PublishWindowTasks(AWindow: PTopazUIWindow);
var
  Menu: HMENU;
  Data: PTopazWin32WindowMetadata;
  I: SizeInt;
  Info: TMENUITEMINFOW;
  Task: TTopazUIAppTask;
  Caption: UnicodeString;
begin
  if not Assigned(AWindow^.Application) or not AWindow^.Base.Initialized then
    exit;
  Menu := GetSystemMenu(AWindow^.Base.Handle, False);
  if Menu = 0 then
    exit;
  Data := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  for I := GetMenuItemCount(Menu) - 1 downto 0 do begin
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    Info.fMask := MIIM_ID;
    if not GetMenuItemInfoW(Menu, I, True, @Info) then
      RaiseLastOSError;
    if (Info.wID = TOPAZ_SYSTEM_TASK_SEPARATOR) or
      ((Info.wID >= TOPAZ_SYSTEM_TASK_FIRST) and
       (Info.wID < TOPAZ_SYSTEM_TASK_FIRST + Length(Data^.TaskIDs) * $10) and
       ((Info.wID - TOPAZ_SYSTEM_TASK_FIRST) mod $10 = 0)) then
        if not DeleteMenu(Menu, I, MF_BYPOSITION) then
          RaiseLastOSError;
  end;
  Data^.TaskIDs := nil;
  if AWindow^.Application^.TaskCount = 0 then
    exit;

  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  Info.fMask := MIIM_ID or MIIM_FTYPE;
  Info.wID := TOPAZ_SYSTEM_TASK_SEPARATOR;
  Info.fType := MFT_SEPARATOR;
  if not InsertMenuItemW(Menu, GetMenuItemCount(Menu), True, @Info) then
    RaiseLastOSError;
  SetLength(Data^.TaskIDs, AWindow^.Application^.TaskCount);
  for I := 0 to High(Data^.TaskIDs) do begin
    Task := AWindow^.Application^.Task(I);
    Caption := Win32MenuEscape(Task.Text);
    if not AppendMenuW(Menu, MF_STRING, TOPAZ_SYSTEM_TASK_FIRST + I * $10,
      PWideChar(Caption)) then
        RaiseLastOSError;
    Data^.TaskIDs[I] := Task.ID;
  end;
end;

procedure Win32TrackAnimation(var AList: TTopazUIElements; AElement: PTopazUIElement);
var
  I: SizeInt;
begin
  for I := 0 to High(AList) do
    if AList[I] = AElement then
      exit;
  Insert(AElement, AList, Length(AList));
end;

procedure Win32ForgetAnimations(AElement: PTopazUIElement);
var
  Data: PTopazWin32WindowMetadata;
  I: SizeInt;
begin
  if not Assigned(AElement^.Window) or not Assigned(AElement^.Window^.Base.Metadata) then
    exit;
  Data := PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata);
  for I := High(Data^.ScrollAnimations) downto 0 do
    if Data^.ScrollAnimations[I] = AElement then
      Delete(Data^.ScrollAnimations, I, 1);
  for I := High(Data^.ScrollbarAnimations) downto 0 do
    if Data^.ScrollbarAnimations[I] = AElement then
      Delete(Data^.ScrollbarAnimations, I, 1);
end;

procedure Win32FlushWindowLayout(AWindow: PTopazUIWindow);
begin
  AWindow^.FlushLayout;
  if PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.LayoutPending then begin
    PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.LayoutPending := False;
    PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollPending := False;
    AWindow^.LayoutElements(True);
  end else if PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollPending then begin
    PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollPending := False;
    Win32SyncNativeLayout(AWindow, True);
  end;
end;

procedure Win32QueueScroll(AWindow: PTopazUIWindow; AElement: PTopazUIElement);
begin
  if not AWindow^.Base.Initialized or not Assigned(AWindow^.Base.Metadata) then
    exit;
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollPending := True;
  if Assigned(AElement) then
    InvalidateWindowRect(AWindow, AElement^.AbsoluteBounds.Inflate(2, 2))
  else
    AWindow^.InvalidateElements;
end;

procedure PlatformAnimateScrollbar(AElement: PTopazUIElement);
var
  Track, Thumb: TTopazUIRect;
begin
  if not Assigned(AElement^.Window) then
    exit;
  if not ElementScrollBar(AElement, True, Track, Thumb) and
    not ElementScrollBar(AElement, False, Track, Thumb) then
      exit;

  AElement^.Properties.ScrollAnimation.Reveal;
  Win32TrackAnimation(
    PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata)^.ScrollbarAnimations, AElement);

  if SetTimer(AElement^.Window^.Base.Handle, WIN_SCROLLBAR_TIMER_ID, 16, nil) = 0 then
    RaiseLastOSError;
end;

procedure Win32AdvanceScrollbars(AWindow: PTopazUIWindow);
var
  Active, Changed: Boolean;
  I: SizeInt;
  Mouse: TPoint;
  X, Y: Double;
  List: ^TTopazUIElements;

  function Step(E: PTopazUIElement): Boolean;
  var
    Origin: TPointF;
    Track, Thumb: TTopazUIRect;
    OldOpacity, OldExpansion: Double;
  begin
    if E^.Properties.ScrollHoverAxis <> 0 then begin
      Origin := E^.AbsoluteOrigin;

      if not ElementScrollBar(E, E^.Properties.ScrollHoverAxis = 1, Track, Thumb) or
        not Track.Contains(X - Origin.X, Y - Origin.Y) then
          E^.Properties.ScrollHoverAxis := 0;
    end;

    OldOpacity := E^.Properties.ScrollAnimation.Opacity;
    OldExpansion := E^.Properties.ScrollAnimation.Expansion;

    Result := E^.Properties.ScrollAnimation.Advance(
      E^.Properties.ScrollHoverAxis <> 0, E^.Properties.ScrollDragAxis <> 0,
      weNoAnimations in AWindow^.Effects);

    Changed := Changed or (OldOpacity <> E^.Properties.ScrollAnimation.Opacity) or
      (OldExpansion <> E^.Properties.ScrollAnimation.Expansion);
    Result := Result or (E^.Properties.ScrollHoverAxis <> 0) or
      (E^.Properties.ScrollDragAxis <> 0);
  end;
begin
  if not GetCursorPos(Mouse) or not ScreenToClient(AWindow^.Base.Handle, Mouse) then
    RaiseLastOSError;

  X := Mouse.X * 96 / AWindow^.PPI;
  Y := Mouse.Y * 96 / AWindow^.PPI;
  Active := False;
  Changed := False;

  List := @PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollbarAnimations;
  for I := High(List^) downto 0 do
    if Step(List^[I]) then
      Active := True
    else
      Delete(List^, I, 1);
  if Changed then
    Win32SyncScrollbarOverlays(AWindow);
  if not Active then
    KillTimer(AWindow^.Base.Handle, WIN_SCROLLBAR_TIMER_ID);
end;

function Win32Microseconds: QWord;
var
  Frequency, Counter: Int64;
begin
  Frequency := 0;
  Counter := 0;
  QueryPerformanceFrequency(Frequency);
  QueryPerformanceCounter(Counter);
  Result := QWord(Counter div Frequency) * 1000000 +
    QWord((Counter mod Frequency) * 1000000 div Frequency);
end;

procedure Win32RequestScrollFrame(AWindow: PTopazUIWindow);
var
  Meta: PTopazWin32WindowMetadata;
begin
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  if Meta^.ScrollFramePending then
    exit;
  if Win32RequestFrame(AWindow^.Base.Handle) then
    Meta^.ScrollFramePending := True
  else if SetTimer(AWindow^.Base.Handle, WIN_SCROLL_TIMER_ID, 15, nil) = 0 then
    RaiseLastOSError;
end;

procedure Win32AnimateScroll(AElement: PTopazUIElement; ADeltaX, ADeltaY: Double);
var
  TargetX, TargetY, MaxX, MaxY: Double;
begin
  if not Assigned(AElement^.Window) then
    exit;

  with AElement^.Properties do begin
    MaxX := Math.Max(0, ContentWidth - AElement^.Base.Box.Width);

    if Control = ckListBox then
      MaxY := Math.Max(0, Length(Items) * LISTBOX_ROW_HEIGHT + 4 - AElement^.Base.Box.Height)
    else
      MaxY := Math.Max(0, ContentHeight - AElement^.Base.Box.Height);

    if ScrollAnimating then begin
      TargetX := ScrollTargetX;
      TargetY := ScrollTargetY;
      if ADeltaX * (TargetX - ScrollX) > 0 then
        TargetX := ScrollX;
      if ADeltaY * (TargetY - ScrollY) > 0 then
        TargetY := ScrollY;
    end else begin
      TargetX := ScrollX;
      TargetY := ScrollY;
    end;

    TargetX := Math.Max(0, Math.Min(MaxX, TargetX - ADeltaX));
    TargetY := Math.Max(0, Math.Min(MaxY, TargetY - ADeltaY));

    Win32RequestScrollFrame(AElement^.Window);

    ScrollStartX := ScrollX;
    ScrollStartY := ScrollY;
    ScrollTargetX := TargetX;
    ScrollTargetY := TargetY;
    if not ScrollAnimating then
      ScrollStarted := Win32Microseconds - 12000;
    ScrollAnimating := True;
    Win32TrackAnimation(
      PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata)^.ScrollAnimations, AElement);
    PlatformAnimateScrollbar(AElement);
  end;
end;

procedure Win32AdvanceScroll(AWindow: PTopazUIWindow);
var
  Now: QWord;
  Active: Boolean;
  I: SizeInt;
  List: ^TTopazUIElements;

  procedure Walk(E: PTopazUIElement);
  var
    Elapsed, Weight, MaxY: Double;
  begin
    with E^.Properties do
      if ScrollAnimating then begin
        if not Visible or (Style.Display = udNone) or
          ((Style.Overflow <> ovScroll) and (Control <> ckListBox)) then
          ScrollAnimating := False
        else begin
          Elapsed := Math.Min(50, (Now - ScrollStarted) / 1000);
          Weight := 1 - Exp(-Elapsed / 45);
          ScrollStarted := Now;
          ScrollTargetX := Math.Max(0, Math.Min(ScrollTargetX,
            Math.Max(0, ContentWidth - E^.Base.Box.Width)));
          if Control = ckListBox then
            MaxY := Length(Items) * LISTBOX_ROW_HEIGHT + 4 - E^.Base.Box.Height
          else
            MaxY := ContentHeight - E^.Base.Box.Height;
          ScrollTargetY := Math.Max(0, Math.Min(ScrollTargetY, Math.Max(0, MaxY)));
          ScrollX := ScrollX + (ScrollTargetX - ScrollX) * Weight;
          ScrollY := ScrollY + (ScrollTargetY - ScrollY) * Weight;
          ScrollAnimating := (Abs(ScrollTargetX - ScrollX) >= 0.5) or
            (Abs(ScrollTargetY - ScrollY) >= 0.5);
          if not ScrollAnimating then begin
            ScrollX := ScrollTargetX;
            ScrollY := ScrollTargetY;
          end;
          Win32QueueScroll(AWindow, E);
          Active := Active or ScrollAnimating;
        end;
      end;
  end;
begin
  Now := Win32Microseconds;
  Active := False;
  List := @PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ScrollAnimations;
  for I := High(List^) downto 0 do begin
    Walk(List^[I]);
    if not List^[I]^.Properties.ScrollAnimating then
      Delete(List^, I, 1);
  end;
  if Active then
    Win32RequestScrollFrame(AWindow);
end;

function Win32WheelStep(ASetting: UINT): Double;
var
  Count: UINT;
begin
  Count := 3;
  if not SystemParametersInfoW(ASetting, 0, @Count, 0) then
    Count := 3;
  if Count > 10 then
    Count := 10;
  Result := Count * 40;
end;

function Win32SignedWord(AValue: Word): Integer; inline;
begin
  Result := Integer(AValue);
  if Result >= $8000 then
    Dec(Result, $10000);
end;

procedure Win32SyncModal(AWindow: PTopazUIWindow; ALeaving: Boolean); forward;
procedure Win32LimitMinimumSize(AWindow: PTopazUIWindow; AInfo: PMinMaxInfo); forward;

function Win32FrameMetric(AHandle: HWND; AIndex: Integer): Integer;
begin
  if Assigned(GetDpiForWindow) then
    Result := TopazGetSystemMetricsForDpi(AIndex, GetDpiForWindow(AHandle))
  else
    Result := GetSystemMetrics(AIndex);
end;

const
  WIN_DISMISS_POPUP_MESSAGE = WM_APP + 71;

function Win32DismissPopup(AWnd: HWND; AParam: LPARAM): BOOL; stdcall;
begin
  SendMessageW(AWnd, WIN_DISMISS_POPUP_MESSAGE, 0, AParam);
  Result := True;
end;

function Win32DispatchPopupKey(AApplication: PTopazUIApplication;
  const AMessage: TMSG): Boolean; forward;

procedure Win32DispatchPendingInput(AApplication: PTopazUIApplication);
const
  TOPAZ_PM_INPUT = UINT($1C07) shl 16;
  MostAtOnce = 64;
var
  Message: TMSG;
  Count: Integer;

  procedure Deliver;
  begin
    TranslateMessage(Message);
    if not Win32DispatchPopupKey(AApplication, Message) then
      DispatchMessageW(Message);
  end;

begin
  Count := 0;
  while (Count < MostAtOnce) and
    PeekMessageW(Message{%H-}, 0, 0, 0, PM_REMOVE or TOPAZ_PM_INPUT) do begin
    Deliver;
    while PeekMessageW(Message, 0, WM_CHAR, WM_DEADCHAR, PM_REMOVE) or
      PeekMessageW(Message, 0, WM_SYSCHAR, WM_SYSDEADCHAR, PM_REMOVE) do
      Deliver;
    Inc(Count);
  end;
end;

function Win32TypingAhead: Boolean;
var
  Message: TMSG;
begin
  Result := PeekMessageW(Message{%H-}, 0, WM_KEYDOWN, WM_KEYDOWN, PM_NOREMOVE or PM_NOYIELD) or
    PeekMessageW(Message, 0, WM_CHAR, WM_CHAR, PM_NOREMOVE or PM_NOYIELD);
end;

function Win32FramePeriod(AMonitor: HMONITOR): Int64;
var
  Info: TMonitorInfoExW;
  Mode: TDeviceModeW;
  Frequency: Int64;
  Rate: DWORD;
begin
  Rate := 60;
  FillChar(Info{%H-}, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  FillChar(Mode{%H-}, SizeOf(Mode), 0);
  Mode.dmSize := SizeOf(Mode);
  if Assigned(GetMonitorInfo) and GetMonitorInfo(AMonitor, @Info) and
    EnumDisplaySettingsW(@Info.szDevice[0], ENUM_CURRENT_SETTINGS, Mode) and (Mode.dmDisplayFrequency > 1) then
    Rate := Mode.dmDisplayFrequency;
  QueryPerformanceFrequency(Frequency);
  Result := Frequency div Rate;
end;

function Win32FrameDue(AHandle: HWND; var AContext: TTopazWin32DXContext): Boolean;
var
  Current: HMONITOR = 0;
  Now_, Wait: Int64;
begin
  if Assigned(MonitorFromWindow) then
    Current := MonitorFromWindow(AHandle, MONITOR_DEFAULTTONEAREST);
  if (AContext.FramePeriod = 0) or (Current <> AContext.Monitor) then begin
    AContext.Monitor := Current;
    AContext.FramePeriod := Win32FramePeriod(Current);
  end;
  Wait := AContext.FramePeriod;
  if AContext.PaintCost * 2 > Wait then
    Wait := AContext.PaintCost * 2;
  QueryPerformanceCounter(Now_);
  Result := Now_ - AContext.PaintStarted >= Wait;
end;

function Win32TypedChar(ACode: WPARAM; out AChar: WideChar): Boolean;
var
  Command: Boolean;
begin
  AChar := WideChar(ACode);
  Command := (GetKeyState(VK_CONTROL) < 0) and (GetKeyState(VK_MENU) >= 0);
  if not Command then
    exit(ACode >= 32);
  Result := (ACode >= 1) and (ACode <= 26) and (ACode <> 8) and (ACode <> 10) and (ACode <> 13);
  if (ACode = 26) and (GetKeyState(VK_SHIFT) < 0) then
    AChar := WideChar(25);
end;

function TopazWindowCallbackInner(AHandle: HWND; AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM):
  LRESULT; stdcall;
const
  DC_BRUSH = 18;
  DC_PEN = 19;
var
  TypedChar: WideChar;
  Self: PTopazUIWindow = nil;
  i: SizeInt;
  PStruct: TPAINTSTRUCT;
  HD: HDC;
  BgBrush: HBRUSH;
  Padding: LongInt;
  NcParams: PNCCALCSIZEPARAMS;
  SystemMenu: HMENU;
  MonitorInfo: TMonitorInfo;
  NcTrack: TTrackMouseEvent;
  SFrame: TSize;
  WRect: TRect;
  WPoint: TPoint;
  EventEx: TTopazUIEvent;
  CanClose: Boolean;
  CompositionNeeded: Boolean;
  FadeElapsed: QWord;
  Damage: TRect;
  GsInfo: GESTUREINFO;
  ParentHWND: HWND;
  PopupParent: PTopazUIWindow;
  TiPointersCount: UINT32 = 100;
  TiInputs: array of TOUCHINPUT = nil;
  TiPointers: array[0..99] of TPOINTER_TOUCH_INFO;

  procedure UpdateEventMousePosition;
  begin
    if GetCursorPos(EventEx.GlobalPosition) then begin
      Self^.MousePosition := EventEx.GlobalPosition;
      ScreenToClient(AHandle, Self^.MousePosition);
    end else begin
      Self^.MousePosition := TPoint.Create(-1, -1);
      EventEx.GlobalPosition := Self^.MousePosition;
    end;
    EventEx.LocalPosition := Self^.MousePosition;
  end;

begin
  if AMessage = WM_CREATE then begin
    Self := {%H-}PCREATESTRUCT(ALParam)^.lpCreateParams;
    SetWindowLongPtrW(AHandle, GWLP_USERDATA, {%H-}LONG_PTR(Self));
  end else
    Self := {%H-}PTopazUIWindow(GetWindowLongPtrW(AHandle, GWLP_USERDATA));

  if (AMessage = TOPAZ_ANIMATION_FRAME_MESSAGE) and Assigned(Self) and
    Assigned(Self^.Base.Metadata) then begin
    Win32DispatchPendingInput(Self^.Application);
    if not IsWindow(AHandle) then
      exit(0);
    Self := {%H-}PTopazUIWindow(GetWindowLongPtrW(AHandle, GWLP_USERDATA));
    if not Assigned(Self) or not Assigned(Self^.Base.Metadata) then
      exit(0);
    if PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ScrollFramePending then begin
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ScrollFramePending := False;
      Win32AdvanceScroll(Self);
    end;
    if PTopazWin32WindowMetadata(Self^.Base.Metadata)^.AnimationFramePending then begin
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.AnimationFramePending := False;
      Self^.DispatchAnimationFrame;
    end;
    exit(0);
  end;

  if (AMessage = TOPAZ_PRIORITY_PAINT_MESSAGE) and Assigned(Self) and
    Assigned(Self^.Base.Metadata) and
    (ALParam = LPARAM(@PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext)) and
    PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.PaintPosted then begin
    PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.PaintPosted := False;
    if not PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PaintInProgress and
      IsWindowVisible(AHandle) and GetUpdateRect(AHandle, @WRect, False) and
      (not Win32TypingAhead or
      Win32FrameDue(AHandle, PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext)) then
      if not UpdateWindow(AHandle) then
        RaiseLastOSError;
    exit(0);
  end;

  if Assigned(Self) and Self^.Base.Handlers.Has('nativemessage') then begin
    EventEx := TTopazUIEvent.Create(uieNativeMessage, Self);
    EventEx.Native.Message := AMessage;
    EventEx.Native.Param1 := Int64(AWParam);
    EventEx.Native.Param2 := Int64(ALParam);

    if Self^.Base.Handlers.Fire('nativemessage', @EventEx) then
      exit(LRESULT(EventEx.Native.ReturnValue));
  end;

  if Assigned(Self) and (CapturedPopup = Self) and
    ((AMessage = WM_LBUTTONDOWN) or (AMessage = WM_LBUTTONUP) or
     (AMessage = WM_RBUTTONDOWN) or (AMessage = WM_RBUTTONUP)) then begin
    WPoint := Point(Win32SignedWord(ALParam and $FFFF),
      Win32SignedWord((ALParam shr 16) and $FFFF));
    if not ClientToScreen(AHandle, WPoint) then
      RaiseLastOSError;
    PopupParent := Win32PopupParentAtPoint(Self, WPoint);
    if Assigned(PopupParent) then begin
      if not ScreenToClient(PopupParent^.Base.Handle, WPoint) then
        RaiseLastOSError;
      case AMessage of
        WM_LBUTTONDOWN: Win32RouteMouse(PopupParent, uieMouseDown, 1, 1, WPoint.X, WPoint.Y);
        WM_LBUTTONUP: Win32RouteMouse(PopupParent, uieMouseUp, 1, 1, WPoint.X, WPoint.Y);
        WM_RBUTTONDOWN: Win32RouteMouse(PopupParent, uieMouseDown, 2, 1, WPoint.X, WPoint.Y);
        WM_RBUTTONUP: begin
          Win32RouteMouse(PopupParent, uieMouseUp, 2, 1, WPoint.X, WPoint.Y);
          Win32RouteMouse(PopupParent, uieContextMenu, 2, 1, WPoint.X, WPoint.Y);
        end;
      end;
      exit(0);
    end;
  end;

  if Assigned(Self) and (not Self^.Titlebar.Visible) and (Self^.Border.Style <> wbsPlain) and
    Self^.Color.HasTransparency and (not Self^.OwnCaptionButtons) and Assigned(DwmDefWindowProc) and
    ((AMessage = WM_NCHITTEST) or (AMessage = WM_NCMOUSEMOVE) or (AMessage = WM_NCLBUTTONDOWN) or
     (AMessage = WM_NCLBUTTONUP) or (AMessage = WM_NCMOUSELEAVE)) and
    DwmDefWindowProc(AHandle, AMessage, AWParam, ALParam, Result) then
      exit;



  case AMessage of
    TOPAZ_POPUP_DISMISS_MESSAGE:
      if Assigned(Self) and (CapturedPopup = Self) and
        (DWORD(AWParam) = DWORD(InterlockedExchangeAdd(PopupHookGeneration, 0))) then begin
        WPoint := Point(Win32SignedWord(ALParam and $FFFF),
          Win32SignedWord((ALParam shr 16) and $FFFF));
        if not GetWindowRect(Self^.Base.Handle, WRect) then
          RaiseLastOSError;
        if PtInRect(WRect, WPoint) then
          exit(0);
        if Assigned(Win32PopupParentAtPoint(Self, WPoint)) then
          exit(0);
        Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
        exit(0);
      end;
    WM_CREATE: begin
      Self^.Base.SendEvent(TTopazUIEvent.Create(uieCreate, Self));
      WindowFrameChanged(AHandle);
    end;
    WM_DESTROY: begin
      Self^.Base.SendEvent(TTopazUIEvent.Create(uieDestroy, Self));
      exit(0);
    end;
    WM_CLOSE: begin
      CanClose := True;
      Self^.Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, Self, @CanClose));
      if not CanClose then
        exit(0);

      Win32SyncModal(Self, True);
      ShowWindow(AHandle, SW_HIDE);

      if Assigned(Self^.Application) and not Self^.PassivePopup then
        InterlockedDecrement(Self^.Application^.VisibleWindows);

      exit(0);
    end;
    WM_SHOWWINDOW: if Assigned(Self) then begin
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext.SetDpi(Self^.PPI, Self^.PPI);
      if (AWParam <> 0) and PTopazWin32WindowMetadata(Self^.Base.Metadata)^.RenderedBeforeShow then
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.RenderedBeforeShow := False
      else
        InvalidateRect(AHandle, nil, False);

      if Assigned(Self^.Application) and (AWParam = 1) and not Self^.PassivePopup then
        InterlockedIncrement(Self^.Application^.VisibleWindows);
    end;
    WM_ERASEBKGND: begin
      if Assigned(Self) then
        Win32EraseBackground(Self, HDC(AWParam));

      exit(1);
    end;
    WM_FONTCHANGE, WM_SETTINGCHANGE: if Assigned(Self) then begin
      Win32SystemFontValid := False;
      Win32ClearTextMeasurements;
      Win32ClearTextLayouts;
      Self^.LayoutElements;
    end;
    WM_MEASUREITEM:
      if Win32MeasureMenu(ALParam) then
        exit(1)
      else if (ALParam <> 0) and (PMeasureItemStruct(ALParam)^.CtlType = ODT_COMBOBOX) then begin
        PMeasureItemStruct(ALParam)^.itemHeight := GetSystemMetrics(SM_CYMENUSIZE);
        exit(1);
      end;
    WM_DRAWITEM:
      if Win32DrawMenu(ALParam) or Win32DrawComboItem(ALParam) then
        exit(1);
    WM_PRINTCLIENT: if Assigned(Self) and (Win32CaptureBackground >= 0) then begin
      Win32EraseBackground(Self, HDC(AWParam));
      exit(0);
    end;
    WM_NOTIFY: if Assigned(Self) then begin
      if Win32ElementNotifyHeader(Self, ALParam) then
        if Win32NotificationCode(PNMHDR(ALParam)^.code) = UDN_DELTAPOS then
          exit(1)
        else
          exit(0);
    end;
    WM_COMMAND: if Assigned(Self) then begin
      if ALParam <> 0 then
        Win32ElementNotify(Self, AWParam, ALParam)
      else
        Win32MainMenuCommand(Self, LOWORD(AWParam));

      exit(0);
    end;
    WM_INITMENUPOPUP: if Assigned(Self) and
      (HMENU(AWParam) = GetSystemMenu(AHandle, False)) then
        Win32PublishWindowTasks(Self);
    WM_SYSCOMMAND: if Assigned(Self) and Assigned(Self^.Application) and
      ((AWParam and $FFF0) >= TOPAZ_SYSTEM_TASK_FIRST) and
      ((AWParam and $FFF0) < TOPAZ_SYSTEM_TASK_LIMIT) then begin
      i := ((AWParam and $FFF0) - TOPAZ_SYSTEM_TASK_FIRST) div $10;
      if i < Length(PTopazWin32WindowMetadata(Self^.Base.Metadata)^.TaskIDs) then begin
        try
          Self^.Application^.ExecuteTask(
            PTopazWin32WindowMetadata(Self^.Base.Metadata)^.TaskIDs[i]);
        except
          on E: Exception do
            if not Self^.Application^.ReportError(TopazUTF8Decode(E.Message),
              'Application task', TopazUTF8Decode(E.ClassName)) then
              MessageBoxW(AHandle, PWideChar(TopazUTF8Decode(E.Message)),
                'Topaz application task', MB_OK or MB_ICONERROR);
        end;
        exit(0);
      end;
    end;
    WM_HSCROLL, WM_VSCROLL: if Assigned(Self) then begin
      Win32ElementScroll(Self, ALParam);
      exit(0);
    end;
    WM_CTLCOLORSTATIC, WM_CTLCOLORBTN: if Assigned(Self) then
      exit(Win32ControlColor(Self, HDC(AWParam), HWND(ALParam)));
    WM_CTLCOLOREDIT, WM_CTLCOLORLISTBOX, WM_CTLCOLORSCROLLBAR:
      if Assigned(Self) and (AMessage = WM_CTLCOLOREDIT) and
        Win32EditStyleColor(Self, HDC(AWParam), HWND(ALParam), Result) then
        exit(Result)
      else if Assigned(Self) and (weDark in Self^.Effects) then
        exit(Win32ControlColor(Self, HDC(AWParam), HWND(ALParam)));
    WM_KEYDOWN, WM_SYSKEYDOWN: if Assigned(Self) then begin
      if Win32MenuShortcut(Self, AWParam) then
        exit(0);

      if Win32RouteKey(Self, uieKeyDown, AWParam, Win32KeyText(AWParam)) then
        exit(0);
    end;
    WM_KEYUP, WM_SYSKEYUP: if Assigned(Self) then begin
      if Win32RouteKey(Self, uieKeyUp, AWParam, '') then
        exit(0);
    end;
    WM_CHAR: if Assigned(Self) and Win32TypedChar(AWParam, TypedChar) then begin
      if Win32RouteKey(Self, uieChar, Ord(TypedChar), UnicodeString(TypedChar)) then
        exit(0);
    end;
    WM_RBUTTONDOWN: if Assigned(Self) then begin
      if CapturedPopup = Self then begin
        if not GetClientRect(AHandle, WRect) then
          RaiseLastOSError;
        WPoint := Point(Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and $FFFF));
        if not PtInRect(WRect, WPoint) then begin
          Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
          exit(0);
        end;
      end;
      if Self^.Focusable then
        SetFocus(AHandle);
      Win32RouteMouse(Self, uieMouseDown, 2, 1, Win32SignedWord(ALParam and $FFFF),
        Win32SignedWord((ALParam shr 16) and $FFFF));
    end;
    WM_RBUTTONUP: if Assigned(Self) then begin
      Win32RouteMouse(Self, uieMouseUp, 2, 1, Win32SignedWord(ALParam and $FFFF),
        Win32SignedWord((ALParam shr 16) and $FFFF));
      Win32RouteMouse(Self, uieContextMenu, 2, 1, Win32SignedWord(ALParam and $FFFF),
        Win32SignedWord((ALParam shr 16) and $FFFF));
    end;
    WM_MBUTTONDOWN, WM_XBUTTONDOWN:
      if Assigned(Self) and (CapturedPopup = Self) then begin
        if not GetClientRect(AHandle, WRect) then
          RaiseLastOSError;
        WPoint := Point(Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and $FFFF));
        if not PtInRect(WRect, WPoint) then begin
          Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
          exit(0);
        end;
      end;
    WM_LBUTTONUP: if Assigned(Self) then begin
      if (GetCapture = AHandle) and (CapturedPopup <> Self) then
        ReleaseCapture;

      Win32RouteMouse(Self, uieMouseUp, 1, 1, Win32SignedWord(ALParam and $FFFF),
        Win32SignedWord((ALParam shr 16) and $FFFF));
    end;
    WM_MOUSEWHEEL, WM_MOUSEHWHEEL: if Assigned(Self) then begin
      WPoint := TPoint.Create(Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and
        $FFFF));
      ScreenToClient(AHandle, WPoint);

      if AMessage = WM_MOUSEWHEEL then
        Win32RouteMouse(Self, uieMouseWheel, 0, 0, WPoint.X, WPoint.Y, 0,
          Win32SignedWord((AWParam shr 16) and $FFFF) / 120 * Win32WheelStep($68))
      else
        Win32RouteMouse(Self, uieMouseWheel, 0, 0, WPoint.X, WPoint.Y,
          -(Win32SignedWord((AWParam shr 16) and $FFFF) / 120 * Win32WheelStep($6C)), 0);
    end;
    WM_PAINT: if Assigned(Self) then begin
      if PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PaintInProgress then
        exit(0);
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PaintInProgress := True;
      try
        CompositionNeeded := PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ScrollPending;
        Win32FlushWindowLayout(Self);
        CompositionNeeded := CompositionNeeded or
          PTopazWin32WindowMetadata(Self^.Base.Metadata)^.CompositionPending;
        HD := BeginPaint(AHandle, PStruct{%H-});
        try
          if IsRectEmpty(PStruct.rcPaint) and not CompositionNeeded and
            not PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.PaintPending then
            exit(0);
          PTopazWin32WindowMetadata(Self^.Base.Metadata)^.CompositionPending := False;
          Win32PaintScrolledControls(Self);
          Damage := PStruct.rcPaint;
          with PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext do begin
            if PaintPending then begin
              UnionRect(Damage, Damage, PendingRect);
              PaintPending := False;
            end;
          end;
          if PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.BeginPaint(
            Damage, CompositionNeeded and IsRectEmpty(Damage)) then begin
            try
              Self^.Base.SendEvent(TTopazUIEvent.Create(uiePaint, Self));
              Win32PaintElements(Self);
            finally
              PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.EndPaint;
            end;
          end;
        finally
          EndPaint(AHandle, PStruct);
        end;
      finally
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PaintInProgress := False;
      end;

      exit(0);
    end;
    WM_NCRBUTTONUP: if Assigned(Self) and (AWParam = HTCAPTION) and (Self^.Border.Style <> wbsPlain) and
      (not Self^.Titlebar.Visible) then begin
      SystemMenu := GetSystemMenu(AHandle, False);
      if SystemMenu <> 0 then begin
        SetForegroundWindow(AHandle);
        Padding := LongInt(TrackPopupMenu(SystemMenu, TPM_RETURNCMD or TPM_RIGHTBUTTON, GET_X_LPARAM(ALParam),
          GET_Y_LPARAM(ALParam), 0, AHandle, nil));
        if Padding <> 0 then
          PostMessageW(AHandle, WM_SYSCOMMAND, WPARAM(Padding), 0);
        exit(0);
      end;
    end;
    WM_NCCALCSIZE:
    if (AWParam <> 0) and Assigned(Self) and (Self^.Border.Style <> wbsPlain) and
      (not Self^.Titlebar.Visible) and (not Self^.FullScreen) then begin
      Padding := 1;
      NcParams := {%H-}PNCCALCSIZEPARAMS(ALParam);

      if IsWindowMaximized(AHandle) then begin
        Padding := Win32FrameMetric(AHandle, SM_CXFRAME) + Win32FrameMetric(AHandle, SM_CXPADDEDBORDER);
        NcParams^.rgrc[0].Right -= Padding;
        NcParams^.rgrc[0].Left += Padding;
        NcParams^.rgrc[0].Bottom -= Padding;
      end else begin
        NcParams^.rgrc[0].Right -= Padding;
        NcParams^.rgrc[0].Left += Padding;
        NcParams^.rgrc[0].Bottom -= Padding;
      end;

      exit(0);
    end;
    WM_NCHITTEST: if Assigned(Self) then begin
      if Self^.PassivePopup and not Self^.PassiveClickable then
        exit(HTTRANSPARENT);
      Padding := Win32FrameMetric(AHandle, SM_CXPADDEDBORDER);
      Self^.MousePosition := TPoint.Create(GET_X_LPARAM(ALParam), GET_Y_LPARAM(ALParam));
      ScreenToClient(AHandle, Self^.MousePosition);

      if Self^.FullScreen then
        exit(HTCLIENT);

      if Self^.Base.SendEvent(TTopazUIEvent.Create(uieHitTest, Self, @Result)) then
        exit;

      if (Self^.Border.Style = wbsPlain) or not Self^.Resizeable then
        exit(Win32CaptionHit(Self))
      else if IsWindowMaximized(AHandle) and not Self^.Titlebar.Visible then
        exit(Win32CaptionHit(Self))
      else if Self^.Titlebar.Visible then begin
        if (Self^.Base.Box.Padding.Top > 0) and (Self^.MousePosition.Y < Self^.Base.Box.Padding.Top) and
          (Self^.MousePosition.Y > 0) then
          exit(HTCAPTION)
        else
          exit(DefWindowProcW(AHandle, AMessage, AWParam, ALParam));
      end;

      GetClientRect(AHandle, WRect{%H-});
      WRect.Left += Round(Self^.ScaleValue(Self^.Base.Box.Padding.Left)) + Win32FrameMetric(AHandle, SM_CXFRAME);
      WRect.Top += Round(Self^.ScaleValue(Self^.Base.Box.Padding.Top)) + Win32FrameMetric(AHandle, SM_CYFRAME);
      WRect.Right -= Round(Self^.ScaleValue(Self^.Base.Box.Padding.Right)) + Win32FrameMetric(AHandle, SM_CXFRAME);
      WRect.Bottom -= Round(Self^.ScaleValue(Self^.Base.Box.Padding.Bottom)) + Win32FrameMetric(AHandle, SM_CYFRAME);
      WRect.Inflate(-Padding, -Padding);

      if Self^.MousePosition.X < WRect.Left then begin
        if Self^.MousePosition.Y < WRect.Top then
          exit(HTTOPLEFT)
        else if Self^.MousePosition.Y > WRect.Bottom then
          exit(HTBOTTOMLEFT)
        else
          exit(HTLEFT);
      end else if Self^.MousePosition.X > WRect.Right then begin
        if Self^.MousePosition.Y < WRect.Top then
          exit(HTTOPRIGHT)
        else if Self^.MousePosition.Y > WRect.Bottom then
          exit(HTBOTTOMRIGHT)
        else
          exit(HTRIGHT);
      end else if Self^.MousePosition.Y < WRect.Top then
        exit(HTTOP)
      else if Self^.MousePosition.Y > WRect.Bottom then
        exit(HTBOTTOM)
      else
        exit(Win32CaptionHit(Self));
    end;
    WM_NCMOUSEMOVE, WM_MOUSEMOVE: if Assigned(Self) then begin
      EventEx := TTopazUIEvent.Create(uieMouseMove, Self);
      UpdateEventMousePosition;
      Self^.Base.SendEvent(EventEx);

      if (AMessage = WM_NCMOUSEMOVE) and (Self^.MaxButtonRight > Self^.MaxButtonLeft) and
        (AWParam = HTMAXBUTTON) then begin
        WPoint := Point(GET_X_LPARAM(ALParam), GET_Y_LPARAM(ALParam));
        ScreenToClient(AHandle, WPoint);
        Win32RouteMouse(Self, uieMouseMove, 0, 0, WPoint.X, WPoint.Y);
        FillChar(NcTrack, SizeOf(NcTrack), 0);
        NcTrack.cbSize := SizeOf(NcTrack);
        NcTrack.dwFlags := TME_LEAVE or TME_NONCLIENT;
        NcTrack.hwndTrack := AHandle;
        TopazTrackMouseEvent(NcTrack);
      end;

      if AMessage = WM_MOUSEMOVE then begin
        Win32RouteMouse(Self, uieMouseMove,
          UInt8(Ord((AWParam and MK_LBUTTON) <> 0) or (Ord((AWParam and MK_RBUTTON) <> 0) shl 1) or
            (Ord((AWParam and MK_MBUTTON) <> 0) shl 2)), 0,
          Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and $FFFF));
        if CapturedPopup = Self then begin
          WPoint := Point(Win32SignedWord(ALParam and $FFFF),
            Win32SignedWord((ALParam shr 16) and $FFFF));
          if not (GetClientRect(AHandle, WRect) and PtInRect(WRect, WPoint) and
            Win32ApplyElementCursor(Self)) then
            SetCursor(LoadCursor(0, IDC_ARROW));
          if not ClientToScreen(AHandle, WPoint) then
            RaiseLastOSError;
          PopupParent := Win32PopupParentAtPoint(Self, WPoint, True);
          if Assigned(PopupParent) then begin
            if PTopazWin32WindowMetadata(PopupParent^.Base.Metadata)^.PopupMode then begin
              if not ScreenToClient(PopupParent^.Base.Handle, WPoint) then
                RaiseLastOSError;
              Win32RouteMouse(PopupParent, uieMouseMove, 0, 0, WPoint.X, WPoint.Y);
            end else
              Win32RoutePopupOwnerHover(PopupParent, WPoint);
          end;
        end;
      end;
    end;
    WM_NCLBUTTONDOWN, WM_NCLBUTTONUP: if Assigned(Self) and (AWParam = HTMAXBUTTON) and
      (Self^.MaxButtonRight > Self^.MaxButtonLeft) and not Self^.Titlebar.Visible then begin
      if AMessage = WM_NCLBUTTONUP then
        PostMessageW(AHandle, WM_SYSCOMMAND, specialize IfThen<WPARAM>(IsWindowMaximized(AHandle), SC_RESTORE, SC_MAXIMIZE), 0);
      exit(0);
    end;
    WM_NCMOUSELEAVE: if Assigned(Self) and (Self^.MaxButtonRight > Self^.MaxButtonLeft) then
      Win32RouteMouse(Self, uieMouseMove, 0, 0, -1, -1);
    WM_NCACTIVATE: begin
      if Assigned(Self) and not Self^.Focusable then
        exit(DefWindowProc(AHandle, AMessage, 1, ALParam));
    end;
    WM_MOUSEACTIVATE:
      if Assigned(Self) and PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PopupMode then
        exit(MA_NOACTIVATE);
    WM_CAPTURECHANGED:
      if Assigned(Self) and (CapturedPopup = Self) and (HWND(ALParam) <> AHandle) then begin
        CapturedPopup := nil;
        Win32RemovePopupHook;
        Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
      end;
    WM_ACTIVATE: if Assigned(Self) then begin
      if (AWParam and $FFFF) = WA_INACTIVE then
        Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
      if not Self^.Focusable and (AWParam <> WA_INACTIVE) then begin
        if Assigned(Self^.Parent) then
          ParentHWND := Self^.Parent^.Base.Handle
        else
          ParentHWND := TopazApplication^.Handle;

        SendMessageW(ParentHWND, WM_NCACTIVATE, WPARAM(True), -1);
      end;

    end;
    WM_SETCURSOR: begin
      if Assigned(Self) and ((ALParam and $FFFF) = HTCLIENT) and
        Win32ApplyElementCursor(Self) then
        exit(1);
      SetCursor(LoadCursor(0, IDC_ARROW));

    end;
    WM_MOVE, WM_MOVING: begin
      GetWindowRect(AHandle, WRect);

      Self^.Base.Box.Left := Round(DescaleValue(Self^.Base.Handle, WRect.Left));
      Self^.Base.Box.Top := Round(DescaleValue(Self^.Base.Handle, WRect.Top));

      EventEx := TTopazUIEvent.Create(specialize IfThen<TTopazUIEventType>(AMessage = WM_MOVE, uieMoved,
        uieMoving), Self);
      EventEx.GlobalOrigin := TPoint.Create(Self^.Base.Box.Left, Self^.Base.Box.Top);
      EventEx.LocalOrigin := EventEx.GlobalOrigin;
      Self^.Base.SendEvent(EventEx);
    end;
    WM_ENTERSIZEMOVE: if Assigned(Self) then begin
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.InteractiveResize := True;
      SetTimer(AHandle, WIN_MODAL_LOOP_TIMER_ID, 16, nil);
    end;
    WM_EXITSIZEMOVE: if Assigned(Self) then begin
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.InteractiveResize := False;
      KillTimer(AHandle, WIN_MODAL_LOOP_TIMER_ID);
      KillTimer(AHandle, WIN_SIZING_TIMER_ID);
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.Sizing := False;
      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.Refreshing := True;
      Win32FlushWindowLayout(Self);
      InvalidateRect(AHandle, nil, False);
    end;
    WM_ENABLE, WM_ACTIVATEAPP: if Assigned(Self) and (AWParam = 0) then
      EnumThreadWindows(GetCurrentThreadId, @Win32DismissPopup, 0);
    WIN_DISMISS_POPUP_MESSAGE: if Assigned(Self) and Self^.PassivePopup and IsWindowVisible(AHandle) then
      ShowWindow(AHandle, SW_HIDE);
    WM_ENTERMENULOOP: SetTimer(AHandle, WIN_MODAL_LOOP_TIMER_ID, 16, nil);
    WM_EXITMENULOOP: KillTimer(AHandle, WIN_MODAL_LOOP_TIMER_ID);
    WM_SIZING: if Assigned(Self) then begin
      EventEx := TTopazUIEvent.Create(uieResizing, Self);
      EventEx.Dimensions := TPoint.Create(Self^.Base.Box.Width, Self^.Base.Box.Height);
      Self^.Base.SendEvent(EventEx);
    end;
    WM_SIZE: if Assigned(Self) and (AWParam <> SIZE_MINIMIZED) then begin
      if Assigned(GetDpiForWindow) and (GetDpiForWindow(AHandle) <> Self^.PPI) then begin
        Self^.PPI := GetDpiForWindow(AHandle);
        if Assigned(PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext) then
          PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext.SetDpi(Self^.PPI, Self^.PPI);
      end;
      GetClientRect(AHandle, WRect);

      InvalidateRect(AHandle, nil, False);

      Self^.Base.Box.Width := Round(DescaleValue(Self^.Base.Handle, WRect.Width));
      Self^.Base.Box.Height := Round(DescaleValue(Self^.Base.Handle, WRect.Height));

      EventEx := TTopazUIEvent.Create(uieResized, Self);
      EventEx.Dimensions := TPoint.Create(Self^.Base.Box.Width, Self^.Base.Box.Height);
      Self^.Base.SendEvent(EventEx);
      if PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.InteractiveResize then
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.LayoutPending := True
      else
        Self^.LayoutElements(True);
      if IsWindowVisible(AHandle) and
        not PTopazWin32WindowMetadata(Self^.Base.Metadata)^.PaintInProgress then
        RedrawWindow(AHandle, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
    end;
    WM_LBUTTONDOWN: begin
      if Assigned(Self) then begin
        if CapturedPopup = Self then begin
          if not GetClientRect(AHandle, WRect) then
            RaiseLastOSError;
          WPoint := Point(Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and $FFFF));
          if not PtInRect(WRect, WPoint) then begin
            Self^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Self));
            exit(0);
          end;
        end;
        Inc(PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount);
        KillTimer(AHandle, WIN_CLICK_TIMER_ID);
        SetTimer(AHandle, WIN_CLICK_TIMER_ID, GetDoubleClickTime, nil);

        SetCapture(AHandle);
        EventEx := TTopazUIEvent.Create(uieClick, Self);
        EventEx.MouseClicks := PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount;
        UpdateEventMousePosition;
        Self^.Base.SendEvent(EventEx);

        if Assigned(CapturedPopup) and (CapturedPopup <> Self) then
          exit(0);
        if Self^.Focusable then
          SetFocus(AHandle);
        Win32RouteMouse(Self, uieMouseDown, 1, PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount,
          Win32SignedWord(ALParam and $FFFF), Win32SignedWord((ALParam shr 16) and $FFFF));
      end;

    end;
    WM_TIMER: begin
      if (AWParam = WIN_MODAL_LOOP_TIMER_ID) and Assigned(Self) then begin
        if Assigned(Self^.Application) then
          Self^.Application^.Animations.Update;
        exit(0);
      end;
      if (AWParam = WIN_SIZING_TIMER_ID) and Assigned(Self) then begin
        KillTimer(AHandle, WIN_SIZING_TIMER_ID);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.Sizing := False;
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.Refreshing := True;
        GetClientRect(AHandle, WRect);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.Invalidate(WRect);
        exit(0);
      end;
      if (AWParam = WIN_DELAYED_FRAME_TIMER_ID) and Assigned(Self) then begin
        KillTimer(AHandle, WIN_DELAYED_FRAME_TIMER_ID);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DelayedFrameDue := 0;
        Self^.DispatchAnimationFrame;
        exit(0);
      end;
      if (AWParam = WIN_ANIMATION_FRAME_TIMER_ID) and Assigned(Self) then begin
        KillTimer(AHandle, WIN_ANIMATION_FRAME_TIMER_ID);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.AnimationFramePending := False;
        Self^.DispatchAnimationFrame;
        exit(0);
      end;
      if (AWParam = WIN_POPUP_WATCH_TIMER_ID) and Assigned(Self) then begin
        if Assigned(Self^.Parent) and Self^.PassivePopup then begin
          if not GetWindowRect(Self^.Parent^.Base.Handle, WRect) or IsIconic(Self^.Parent^.Base.Handle) or
             not IsWindowVisible(Self^.Parent^.Base.Handle) or
             not CompareMem(@WRect, @PTopazWin32WindowMetadata(Self^.Base.Metadata)^.WatchRect,
             SizeOf(TRect)) then
            Self^.Hide;
        end else
          KillTimer(AHandle, WIN_POPUP_WATCH_TIMER_ID);
        exit(0);
      end;
      if (AWParam = WIN_POPUP_FADE_TIMER_ID) and Assigned(Self) then begin
        with PTopazWin32WindowMetadata(Self^.Base.Metadata)^ do begin
          FadeElapsed := GetTickCount64 - FadeStarted;
          if FadeElapsed >= QWord(FadeDuration) then begin
            KillTimer(AHandle, WIN_POPUP_FADE_TIMER_ID);
            Win32SetFadePosition(Self, 0);
            FadeSlideOffset := 0;
            Win32SetFadeOpacity(Self, 1);
          end else begin
            Win32SetFadePosition(Self, Sqr(1 - FadeElapsed / FadeDuration));
            Win32SetFadeOpacity(Self, FadeElapsed / FadeDuration);
          end;
        end;
        exit(0);
      end;
      if (AWParam = WIN_SCROLLBAR_TIMER_ID) and Assigned(Self) then begin
        Win32AdvanceScrollbars(Self);
        exit(0);
      end;
      if (AWParam = WIN_SCROLL_TIMER_ID) and Assigned(Self) then begin
        KillTimer(AHandle, WIN_SCROLL_TIMER_ID);
        Win32AdvanceScroll(Self);
        exit(0);
      end;
      if AWParam = WIN_CLICK_TIMER_ID then begin
        KillTimer(AHandle, WIN_CLICK_TIMER_ID);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount := 0;
      end;

    end;
    WM_TOUCH:
    if Assigned(Self) and (Self^.Base.TouchMode = etmAdvanced) then begin
      EventEx := TTopazUIEvent.Create(uieTouch, Self);
      SetLength(TiInputs, AWParam);

      if GetTouchInputInfo(ALParam, AWParam, @TiInputs[0], SizeOf(TOUCHINPUT)) then
      try
        SetLength(EventEx.Touches, AWParam);

        for i := 0 to AWParam - 1 do
        with TiInputs[i] do begin
          if (dwFlags and TOUCHEVENTF_DOWN) <> 0 then
            EventEx.Touches[i].&Type := ettBegin
          else if (dwFlags and TOUCHEVENTF_MOVE) <> 0 then
            EventEx.Touches[i].&Type := ettUpdate
          else if (dwFlags and TOUCHEVENTF_UP) <> 0 then
            EventEx.Touches[i].&Type := ettEnd
          else
            EventEx.Touches[i].&Type := ettNone;

          { TOUCHINPUT reports hundredths of a pixel. }
          EventEx.Touches[i].ScreenOrigin := TPoint.Create(x div 100, y div 100);
        end;
      finally
        CloseTouchInputHandle(ALParam);
      end;

      if (Length(EventEx.Touches) = AWParam) and Self^.Base.SendEvent(EventEx) then
        exit(0);
    end;
    WM_POINTERDOWN, WM_POINTERUPDATE, WM_POINTERUP:
    if Assigned(Self) and (Self^.Base.TouchMode = etmAdvanced)
      and Assigned(GetPointerFrameTouchInfo)
      and GetPointerFrameTouchInfo(AWParam and $FFFF, TiPointersCount, @TiPointers[0]) then begin

      EventEx := TTopazUIEvent.Create(uieTouch, Self);
      TiPointersCount := Min(Length(TiPointers), TiPointersCount);
      SetLength(EventEx.Touches, TiPointersCount);

      for i := 0 to TiPointersCount-1 do
      with EventEx.Touches[i] do begin
        if (TiPointers[i].pointerInfo.pointerFlags and POINTER_FLAG_DOWN) <> 0 then
          &Type := ettBegin
        else if (TiPointers[i].pointerInfo.pointerFlags and POINTER_FLAG_UP) <> 0 then
          &Type := ettEnd
        else if (TiPointers[i].pointerInfo.pointerFlags and POINTER_FLAG_UPDATE) <> 0 then
          &Type := ettUpdate
        else if (TiPointers[i].pointerInfo.pointerFlags and POINTER_FLAG_CANCELED) <> 0 then
          &Type := ettCancel
        else
          &Type := ettNone;

        ScreenOrigin := TiPointers[i].pointerInfo.ptPixelLocation;
        Radius := TPointF.Create(TiPointers[i].rcContact.Width / 2, TiPointers[i].rcContact.Height / 2);
        Rotation := TiPointers[i].orientation;
        Force := TiPointers[i].pressure / 1024;
      end;

      Self^.Base.SendEvent(EventEx);
    end;
    WM_POINTERENTER, WM_POINTERLEAVE:
      exit(0);
    WM_TABLET_QUERYSYSTEMGESTURESTATUS:
      exit(TABLET_ROTATE_GESTURE_ENABLE);
    WM_GESTURE:
    if Assigned(Self) and (Self^.Base.TouchMode = etmSimple) then begin
      EventEx := TTopazUIEvent.Create(uieGesture, Self);
      ZeroMemory(@GsInfo, SizeOf(GESTUREINFO));
      GsInfo.cbSize := SizeOf(GESTUREINFO);

      if GetGestureInfo(ALParam, GsInfo) then
      try
        EventEx.GlobalPosition := TPoint.Create(GsInfo.ptsLocation.x, GsInfo.ptsLocation.y);
        EventEx.LocalPosition := EventEx.GlobalPosition;
        if ScreenToClient(AHandle, EventEx.LocalPosition) then;
        case GsInfo.dwID of
          GID_BEGIN:
            EventEx.Gesture.&Type := egStart;
          GID_END:
            EventEx.Gesture.&Type := egEnd;
          GID_ZOOM: begin
            EventEx.Gesture.&Type := egZoom;
            EventEx.Gesture.Scale := UINT(GsInfo.ullArguments) / 100;
          end;
          GID_PAN:
            EventEx.Gesture.&Type := egPan;
          GID_ROTATE: begin
            EventEx.Gesture.&Type := egRotate;
            EventEx.Gesture.Rotation := RadToDeg(SmallInt(GsInfo.ullArguments and $FFFF) / 65536);
          end;
          GID_TWOFINGERTAP:
            EventEx.Gesture.&Type := egDoubleTap;
          GID_PRESSANDTAP:
            EventEx.Gesture.&Type := egPressedTap;
        end;
      finally
        CloseGestureInfoHandle(ALParam);
      end;

      if Self^.Base.SendEvent(EventEx) then
        exit(0);
    end;
    WM_GETMINMAXINFO: if Assigned(Self) and ((Self^.MinWidth > 0) or (Self^.MinHeight > 0)) then begin
      Win32LimitMinimumSize(Self, {%H-}PMinMaxInfo(ALParam));
      exit(0);
    end;
    WM_DPICHANGED: if Assigned(Self) then begin
      Self^.PPI := LOWORD(AWParam);

      PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext.SetDpi(Self^.PPI, Self^.PPI);

      if (ALParam <> 0) and not IsIconic(AHandle) and not IsZoomed(AHandle) then begin
        WRect := PRect(ALParam)^;
        if not SetWindowPos(AHandle, 0, WRect.Left, WRect.Top,
          WRect.Right - WRect.Left, WRect.Bottom - WRect.Top,
          SWP_NOZORDER or SWP_NOACTIVATE) then
          RaiseLastOSError;
      end;
      GetClientRect(AHandle, WRect);
      InvalidateRect(AHandle, WRect, True);

      Self^.Base.SendEvent(TTopazUIEvent.Create(uieDPIChanged, Self));
      Self^.LayoutElements;
    end;
    WM_WINDOWPOSCHANGED: begin
      if Assigned(Self) and Self^.Base.Initialized then begin
        Padding := 0;
        if (Self^.Border.Style <> wbsPlain) and (not Self^.Titlebar.Visible) and IsWindowMaximized(AHandle) then
          Padding := Round((Win32FrameMetric(AHandle, SM_CXFRAME) + Win32FrameMetric(AHandle, SM_CXPADDEDBORDER)) *
            96 / Self^.PPI);
        if Self^.ZoomInset <> Padding then begin
          Self^.ZoomInset := Padding;
          Self^.RequestLayout(nil);
        end;
        if (PWindowPos(ALParam)^.flags and SWP_NOSIZE) = 0 then begin
          if Assigned(PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext) then
            PTopazWin32WindowMetadata(Self^.Base.Metadata)^.DXContext.D2DContext.SetDpi(Self^.PPI, Self^.PPI);
          InvalidateRect(AHandle, nil, False);
        end;
        if (PWindowPos(ALParam)^.flags and (SWP_SHOWWINDOW or SWP_HIDEWINDOW)) <> 0 then
          Win32SyncScrollbarOverlays(Self);
      end;
    end;

  end;

  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

const
  TOPAZ_TASK_WINDOW_CLASS: PWideChar = 'TopazTaskEndpoint';
  TOPAZ_TASK_MESSAGE = WM_APP + 117;

function TopazTaskWindowCallback(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  App: PTopazUIApplication;
begin
  if AMessage = WM_CREATE then
    SetWindowLongPtrW(AHandle, GWLP_USERDATA,
      LONG_PTR(PCREATESTRUCT(ALParam)^.lpCreateParams));
  if AMessage = TOPAZ_TASK_MESSAGE then begin
    App := PTopazUIApplication(GetWindowLongPtrW(AHandle, GWLP_USERDATA));
    if Assigned(App) then
      try
        App^.ExecuteTask(AWParam);
      except
        on E: Exception do
          if not App^.ReportError(TopazUTF8Decode(E.Message),
            'Application task', TopazUTF8Decode(E.ClassName)) then
            MessageBoxW(AHandle, PWideChar(TopazUTF8Decode(E.Message)),
              'Topaz application task', MB_OK or MB_ICONERROR);
      end;
    exit(0);
  end;
  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

function TopazUIHandleTaskCommandLine: Boolean;
var
  Target: HWND;
  ID: QWord;
begin
  Result := (ParamCount > 0) and (ParamStr(1) = '--topaz-gui-task');

  if not Result then
    exit;
  if (ParamCount <> 3) or not TryStrToQWord(ParamStr(3), ID) or
    (ID = 0) or (ID > High(PtrUInt)) then
      raise EArgumentException.Create(TopazMessage(tmInvalidTopazApplicationTaskCommand));

  Target := FindWindowW(TOPAZ_TASK_WINDOW_CLASS, PWideChar(TopazUTF8Decode(ParamStr(2))));
  if Target = 0 then
    raise EInvalidOperation.Create(TopazMessage(tmTheTopazApplicationIsNoLongerRunning));
  if not PostMessageW(Target, TOPAZ_TASK_MESSAGE, WPARAM(ID), 0) then
    RaiseLastOSError;
end;

function TopazWindowCallback(AHandle: HWND; AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM):
  LRESULT; stdcall;
begin
  try
    Result := TopazWindowCallbackInner(AHandle, AMessage, AWParam, ALParam);
  except
    on E: Exception do begin
      Result := 0;
      if AMessage = WM_PAINT then
        ValidateRect(AHandle, nil);
      if Assigned(TopazApplication) then
        TopazApplication^.ReportError(TopazUTF8Decode(E.Message), 'Window', TopazUTF8Decode(E.ClassName));
    end;
  end;
end;

procedure EnsureDirectX;
  const
  DriverTypes: array of TD3D_DRIVER_TYPE = (
    D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP
  );
  var
  i: SizeInt;
  Video: Boolean;
  Flags: LongWord;
  begin
  if GlobalDirectXReady then
    exit;
  GlobalDirectXReady := True;

  for i := Low(DriverTypes) to High(DriverTypes) do begin
    for Video := True downto False do begin
      Flags := Ord(D3D11_CREATE_DEVICE_BGRA_SUPPORT);
      if Video then
        Flags := Flags or Ord(D3D11_CREATE_DEVICE_VIDEO_SUPPORT);
      if Succeeded(D3D11CreateDevice(nil, DriverTypes[i], 0, Flags, nil, 0, D3D11_SDK_VERSION,
        GlobalD3D11DeviceRaw, @GlobalD3D11FeatureLevelSupported, GlobalD3D11DeviceContextRaw)) then
          break;
    end;
    if Assigned(GlobalD3D11DeviceRaw) then
      break;
  end;

  if not Assigned(GlobalD3D11DeviceRaw) then
    exit;

  if not Succeeded(GlobalD3D11DeviceRaw.QueryInterface(IDXGIDevice, GlobalDXGIDeviceRaw)) then
    exit;

  if not Succeeded(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, ID2D1Factory1, nil,
    GlobalD2DFactoryRaw)) then
    exit;

  if not Succeeded(GlobalD2DFactoryRaw.CreateDevice(GlobalDXGIDeviceRaw, GlobalD2DDeviceRaw)) then
    exit;

  DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, IDWriteFactory, IUnknown(GlobalD2DWriteFactoryRaw));
  CreateDXGIFactory2(0, IDXGIFactory7, GlobalDXGIFactoryRaw);
  DCompositionCreateDevice2(GlobalDXGIDeviceRaw, IDCompositionDesktopDevice, GlobalDCompositionDeviceRaw);
  end;

procedure InitializeUI;

  procedure InitCC; inline;
  var
    icc: TINITCOMMONCONTROLSEX;
  begin
    FillChar(icc{%H-}, SizeOf(icc), 0);
    icc.dwSize := SizeOf(icc);
    icc.dwICC := ICC_LISTVIEW_CLASSES or ICC_TREEVIEW_CLASSES or ICC_BAR_CLASSES
      or ICC_TAB_CLASSES or ICC_UPDOWN_CLASS or ICC_PROGRESS_CLASS
      or ICC_HOTKEY_CLASS or ICC_ANIMATE_CLASS or ICC_DATE_CLASSES
      or ICC_USEREX_CLASSES or ICC_COOL_CLASSES or ICC_INTERNET_CLASSES
      or ICC_PAGESCROLLER_CLASS or ICC_NATIVEFNTCTL_CLASS or ICC_STANDARD_CLASSES
      or ICC_LINK_CLASS;
    InitCommonControlsEx(icc);
  end;

  procedure InitWNDCLS; inline;
  var
    wndcls: WNDCLASSEXW;
  begin
    FillChar(wndcls{%H-}, SizeOf(WNDCLASSEXW), 0);
    wndcls.cbSize := SizeOf(WNDCLASSEXW);
    wndcls.lpszClassName := TOPAZ_WND_CLASS_NAME;
    wndcls.style := CS_HREDRAW or CS_VREDRAW;
    wndcls.hbrBackground := GetStockObject(WHITE_BRUSH);
    wndcls.lpfnWndProc := @TopazWindowCallback;
    RegisterClassExW(wndcls);
    wndcls.lpszClassName := TOPAZ_TASK_WINDOW_CLASS;
    wndcls.hInstance := HINSTANCE;
    wndcls.lpfnWndProc := @TopazTaskWindowCallback;
    if RegisterClassExW(wndcls) = 0 then
      RaiseLastOSError;
  end;

  procedure InitUSER32; inline;
  var
    LibH: TLibHandle = NilHandle;
  begin
    LibH := GetModuleHandleW(user32);

    if LibH <> NilHandle then begin
      Pointer(GetDpiForWindow) := GetProcAddress(LibH, 'GetDpiForWindow');
      Pointer(SetThreadDpiAwarenessContext) := GetProcAddress(LibH, 'SetThreadDpiAwarenessContext');
      Pointer(GetThreadDpiAwarenessContext) := GetProcAddress(LibH, 'GetThreadDpiAwarenessContext');
      Pointer(MonitorFromWindow) := GetProcAddress(LibH, 'MonitorFromWindow');
      Pointer(MonitorFromPoint) := GetProcAddress(LibH, 'MonitorFromPoint');
      Pointer(SetWindowCompositionAttribute) := GetProcAddress(LibH, 'SetWindowCompositionAttribute');
      Pointer(GetMonitorInfo) := GetProcAddress(LibH, 'GetMonitorInfoW');
      Pointer(IsTouchWindow) := GetProcAddress(LibH, 'IsTouchWindow');
      Pointer(RegisterTouchWindow) := GetProcAddress(LibH, 'RegisterTouchWindow');
      Pointer(UnregisterTouchWindow) := GetProcAddress(LibH, 'UnregisterTouchWindow');
      Pointer(GetTouchInputInfo) := GetProcAddress(LibH, 'GetTouchInputInfo');
      Pointer(CloseTouchInputHandle) := GetProcAddress(LibH, 'CloseTouchInputHandle');
      Pointer(GetPointerFrameTouchInfo) := GetProcAddress(LibH, 'GetPointerFrameTouchInfo');
      Pointer(GetGestureInfo) := GetProcAddress(LibH, 'GetGestureInfo');
      Pointer(CloseGestureInfoHandle) := GetProcAddress(LibH, 'CloseGestureInfoHandle');
      Pointer(SetGestureConfig) := GetProcAddress(LibH, 'SetGestureConfig');

      if Assigned(SetThreadDpiAwarenessContext) then
        SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    end else begin
      GetDpiForWindow := nil;
      MonitorFromWindow := nil;
      MonitorFromPoint := nil;
      SetWindowCompositionAttribute := nil;
      GetMonitorInfo := nil;
      IsTouchWindow := nil;
      RegisterTouchWindow := nil;
      UnregisterTouchWindow := nil;
      GetTouchInputInfo := nil;
      CloseTouchInputHandle := nil;
      GetPointerFrameTouchInfo := nil;
      GetGestureInfo := nil;
      CloseGestureInfoHandle := nil;
      SetGestureConfig := nil;
    end;
  end;

begin
  CoInitialize(nil);

  InitUSER32;
  InitDwmLibrary;
  OleCheck(TopazBufferedPaintInit);
  InitCC;
  InitWNDCLS;
end;

procedure FinalizeUI;
begin
  Win32SystemFontName := '';
  Win32SystemFontValid := False;
  Win32ClearTextMeasurements;
  Win32ClearTextLayouts;
  Win32WICFactory := nil;
  if Win32CtlBrush <> 0 then begin
    DeleteObject(Win32CtlBrush);
    Win32CtlBrush := 0;
  end;
  Win32StopFrameClock;
  GlobalD3D11DeviceRaw := nil;
  GlobalD3D11DeviceContextRaw := nil;
  GlobalDXGIDeviceRaw := nil;
  GlobalDXGIFactoryRaw := nil;
  GlobalD2DFactoryRaw := nil;
  GlobalD2DDeviceRaw := nil;
  GlobalD2DWriteFactoryRaw := nil;
  GlobalDCompositionDeviceRaw := nil;

  UnregisterClassW(TOPAZ_WND_CLASS_NAME, HINSTANCE);
  UnregisterClassW(TOPAZ_TASK_WINDOW_CLASS, HINSTANCE);

  TopazBufferedPaintUnInit;
  CoUninitialize;
end;

{ TTopazUIWindow }

procedure Win32ApplyWindowLanguage(AWindow: PTopazUIWindow);
const
  Commands: array[0..5] of UINT = (
    SC_RESTORE, SC_MOVE, SC_SIZE, SC_MINIMIZE, SC_MAXIMIZE, SC_CLOSE
  );
  Texts: array[0..5] of TTopazUIText = (
    uitRestore, uitMove, uitSize, uitMinimize, uitMaximize, uitClose
  );
var
  Menu: HMENU;
  Info: TMENUITEMINFOW;
  Caption: UnicodeString;
  I: SizeInt;
begin
  Menu := GetSystemMenu(AWindow^.Base.Handle, False);
  if (Menu = 0) or not Assigned(AWindow^.Application) then
    exit;

  for I := Low(Commands) to High(Commands) do begin
    if GetMenuState(Menu, Commands[I], MF_BYCOMMAND) = UINT(-1) then
      continue;

    Caption := TopazUIText(Texts[I], AWindow^.Application^.Language);

    if Commands[I] = SC_CLOSE then
      Caption := Caption + #9'Alt+F4';

    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    Info.fMask := MIIM_STRING;
    Info.dwTypeData := PWideChar(Caption);

    if not SetMenuItemInfoW(Menu, Commands[I], False, @Info) then
      RaiseLastOSError;
  end;
  DrawMenuBar(AWindow^.Base.Handle);
end;

procedure Win32ApplyApplicationIcon(AHandle: HWND; AIcon: HICON);
begin
  SendMessageW(AHandle, WM_SETICON, ICON_BIG, LPARAM(AIcon));
  SendMessageW(AHandle, WM_SETICON, ICON_SMALL, LPARAM(AIcon));
end;

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow;
  AApplication: PTopazUIApplication; AParent: PTopazUIWindow);
var
  HParent: HWND = 0;
begin
  if not Assigned(ASelf) then
    exit;

  Application := AApplication;
  Parent := AParent;
  PPI := 96;

  if Assigned(Application) then
    Insert(ASelf, Application^.Windows, Length(Application^.Windows));

  Base.Reset;
  InitElements(ASelf);
  Base.Box.Padding := TTopazUIBoxPart.Create(0);
  Base.Box.Margins := TTopazUIBoxPart.Create(0);
  Base.Box.Left := 0;
  Base.Box.Top := 0;
  Base.Box.Width := TOPAZ_WINDOW_WIDTH_DEF;
  Base.Box.Height := TOPAZ_WINDOW_HEIGHT_DEF;

  New(PTopazWin32WindowMetadata(Base.Metadata));
  PTopazWin32WindowMetadata(Base.Metadata)^.Init;

  Titlebar.Title := TOPAZ_WINDOW_TITLE;
  if Assigned(Application) then
    Titlebar.Title := TopazUIText(uitWindow, Application^.Language);
  Titlebar.Buttons := [wtbMinimize, wtbZoom, wtbClose];
  Titlebar.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Titlebar.Visible := True;

  Border.Style := wbsNormal;
  Border.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Border.Visible := True;

  Resizeable := True;
  MinWidth := 0;
  MinHeight := 0;
  Focusable := True;
  PassivePopup := False;
  Modal := False;
  ModalStamp := 0;
  ModalHeld := False;
  PassiveClickable := False;
  Topmost := False;
  FullScreen := False;
  Color := TOPAZ_WINDOW_COLOR;
  MousePosition := TPoint.Zero;
  Effects := [];
  Opacity := 255;

  if Assigned(Parent) then
    HParent := Parent^.Base.Handle
  else if Assigned(AApplication) then
    HParent := AApplication^.Handle;

  Base.Handle := CreateWindowExW(
    TOPAZ_WND_BORDER_EX_STYLE_BASE or TOPAZ_WND_BORDER_EX_STYLES[Border.Style], TOPAZ_WND_CLASS_NAME,
    PWideChar(Titlebar.Title), TOPAZ_WND_BORDER_STYLE_BASE or TOPAZ_WND_BORDER_STYLES[Border.Style] or
    WS_SIZEBOX or WS_SYSMENU or WS_MAXIMIZEBOX or WS_MINIMIZEBOX, 0, 0, ScaleValue(Base.Box.Width),
    ScaleValue(Base.Box.Height), HParent, 0, HINSTANCE, ASelf
  );
  if Base.Handle = 0 then
    RaiseLastOSError;

  PTopazWin32WindowMetadata(Base.Metadata)^.DXContext.Init(Base.Handle);

  Update([wupBoxPadding, wupTouchMode, wupTitlebarColor, wupBorderColor]);

  PPI := GetDpiForWindow(Base.Handle);
  Win32ApplyWindowLanguage(ASelf);
  if Assigned(Application) then begin
    Win32PublishWindowTasks(ASelf);
    Win32ApplyApplicationIcon(Base.Handle, HICON(PtrUInt(Application^.FIconHandle)));
  end;
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;

  Win32SyncModal(@Self, True);

  if CapturedPopup = @Self then begin
    CapturedPopup := nil;
    if GetCapture = Base.Handle then
      ReleaseCapture;
    Win32RemovePopupHook;
  end;
  Base.Handlers.Clear;
  DoneElements;

  if Assigned(UnregisterTouchWindow) and Assigned(IsTouchWindow) and IsTouchWindow(Base.Handle, nil) then
    UnregisterTouchWindow(Base.Handle);

  DestroyWindow(Base.Handle);
  Base.Handle := 0;

  if IconHandle <> nil then
    DestroyIcon(HICON(PtrUInt(IconHandle)));
  IconHandle := nil;

  if IconImage <> nil then
    IconImage.ReleaseReference;
  IconImage := nil;

  PTopazWin32WindowMetadata(Base.Metadata)^.Done;
  Dispose(PTopazWin32WindowMetadata(Base.Metadata));
  Base.Metadata := nil;
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);
var
  FrameDirty, Visible: Boolean;

  procedure UpdateTitlebarAndBorders; inline;
  var
    TitlebarBtns: LongInt = 0;
    MenuHandle: HMENU;
    BStyle: TTopazUIWindowBorderStyle;
  begin
    if (Border.Style = wbsUtility) and Resizeable then
      BStyle := wbsNormal
    else
      BStyle := Border.Style;

    if Titlebar.Buttons <> [] then begin
      TitlebarBtns := WS_SYSMENU;

      if wtbMinimize in Titlebar.Buttons then
        TitlebarBtns += WS_MINIMIZEBOX;
      if wtbZoom in Titlebar.Buttons then
        TitlebarBtns += WS_MAXIMIZEBOX;
    end;

    UpdateWindowStyle(Base.Handle, TOPAZ_WND_BORDER_STYLES[BStyle], LONG_PTR(TOPAZ_WND_BORDER_STYLES_MASK));
    UpdateWindowStyle(Base.Handle, TitlebarBtns, WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX);
    UpdateWindowExStyle(Base.Handle, TOPAZ_WND_BORDER_EX_STYLES[Border.Style],
      TOPAZ_WND_BORDER_EX_STYLES_MASK);
    if Visible then
      RedrawWindow(Base.Handle, nil, 0, RDW_FRAME or RDW_ERASE or RDW_INVALIDATE or RDW_NOCHILDREN);

    if Titlebar.Buttons <> [] then begin
      MenuHandle := GetSystemMenu(Base.Handle, False);

      if wtbClose in Titlebar.Buttons then
        EnableMenuItem(MenuHandle, SC_CLOSE, MF_ENABLED)
      else
        EnableMenuItem(MenuHandle, SC_CLOSE, MF_GRAYED);
    end;
  end;

  procedure UpdateBoxBounds; inline;
  var
    R: TRect;
    Style, ExStyle: DWORD;
    RawStyle: LongInt;
  begin
    R.Left := 0;
    R.Top := 0;
    R.Right := ScaleValue(Base.Box.Width);
    R.Bottom := ScaleValue(Base.Box.Height);

    RawStyle := GetWindowLong(Base.Handle, GWL_STYLE);
    Move(RawStyle, Style, SizeOf(Style));
    RawStyle := GetWindowLong(Base.Handle, GWL_EXSTYLE);
    Move(RawStyle, ExStyle, SizeOf(ExStyle));

    AdjustWindowRectEx(R, Style, False, ExStyle);

    SetWindowPos(
      Base.Handle, 0,
      ScaleValue(Base.Box.Left), ScaleValue(Base.Box.Top),
      R.Right - R.Left,
      R.Bottom - R.Top,
      SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOCOPYBITS
    );
  end;

  procedure UpdateBoxPadding; inline;
  var
    Padding: MARGINS;
  begin
    if (Border.Style = wbsPlain) or not Assigned(DwmExtendFrameIntoClientArea) or
      not Assigned(Application) then
      exit;

    Padding.cxLeftWidth := ScaleValue(Base.Box.Padding.Left);
    Padding.cyTopHeight := ScaleValue(Base.Box.Padding.Top);
    Padding.cxRightWidth := ScaleValue(Base.Box.Padding.Right);
    Padding.cyBottomHeight := ScaleValue(Base.Box.Padding.Bottom);

    DwmExtendFrameIntoClientArea(Base.Handle, @Padding);
    FrameDirty := True;
  end;

  procedure UpdateTitle; inline;
  begin
    SetWindowTextW(Base.Handle, PWideChar(Titlebar.Title));
  end;

  procedure UpdateTitlebarColor; inline;
  const
    DWMWA_BORDER_COLOR = 34;
    DWMWA_CAPTION_COLOR = 35;
  var
    TbColor: TCOLORREF;
  begin
    if not Assigned(DwmSetWindowAttribute) then
      exit;

    if (weBlur in Effects) or (weBackdrop in Effects) or (weDark in Effects) or Titlebar.Color.IsTransparent then
      TbColor := $FFFFFFFF
    else
      TbColor := TopazToColorRef(Titlebar.Color);

    DwmSetWindowAttribute(Base.Handle, DWMWA_CAPTION_COLOR, @TbColor, SizeOf(TbColor));

    if not Border.Visible then
      TbColor := $FFFFFFFE
    else if Border.Color.IsTransparent then
      TbColor := $FFFFFFFF
    else
      TbColor := TopazToColorRef(Border.Color);

    DwmSetWindowAttribute(Base.Handle, DWMWA_BORDER_COLOR, @TbColor, SizeOf(TbColor));
  end;

  procedure UpdateTopmost; inline;
  begin
    if ((GetWindowLongPtrW(Base.Handle, GWL_EXSTYLE) and WS_EX_TOPMOST) <> 0) = Topmost then
      exit;
    SetWindowPos(Base.Handle, specialize IfThen<HWND>(Topmost, HWND_TOPMOST, HWND_NOTOPMOST), 0, 0, 0, 0,
      SWP_NOMOVE or SWP_NOSIZE);
  end;

  procedure UpdateEffects; inline;
  const
    DWMWA_USE_HOSTBACKDROPBRUSH = 17;
    DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
    DWMWA_WINDOW_CORNER_PREFERENCE = 33;
    DWMWA_SYSTEMBACKDROP_TYPE = 38;
    CS_DROPSHADOW = $00020000;
    DWMWCP_ROUND: DWORD = 2;
    WCA_ACCENT_POLICY = 19;
    ACCENT_DISABLED = 0;
    ACCENT_ENABLE_ACRYLICBLURBEHIND = 4;
  type
    TAccentPolicy = record
      State, Flags, Gradient, Animation: DWORD;
    end;
    TCompositionData = record
      Attribute: DWORD;
      Data: Pointer;
      Size: SIZE_T;
    end;
  const
    FullMargins: TMargins = (cxLeftWidth: -1; cxRightWidth: -1;
      cyTopHeight: -1; cyBottomHeight: -1);
  var
    BackdropValue: DWORD;
    DarkMode, NoAnimations, HostBrush: BOOL;
    Margins: TMargins;
    ShadowClsl, ExStyle, NewExStyle: LONG_PTR;
    Acrylic: Boolean;
    Accent: TAccentPolicy;
    Composition: TCompositionData;
  begin
    if not Assigned(DwmSetWindowAttribute) then
      exit;

    DarkMode := weDark in Effects;
    DwmSetWindowAttribute(Base.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @DarkMode, SizeOf(DarkMode));

    HostBrush := (weBlur in Effects) or (weBackdrop in Effects);
    DwmSetWindowAttribute(Base.Handle, DWMWA_USE_HOSTBACKDROPBRUSH, @HostBrush, SizeOf(HostBrush));

    BackdropValue := 1;
    if HostBrush then begin
      BackdropValue := 4;
      if weBackdrop in Effects then
        BackdropValue := 3;
    end;
    Acrylic := HostBrush and not Focusable and Assigned(SetWindowCompositionAttribute);
    if Acrylic then
      BackdropValue := 1;
    Margins.cxLeftWidth := ScaleValue(Base.Box.Padding.Left);
    Margins.cyTopHeight := ScaleValue(Base.Box.Padding.Top);
    Margins.cxRightWidth := ScaleValue(Base.Box.Padding.Right);
    Margins.cyBottomHeight := ScaleValue(Base.Box.Padding.Bottom);
    if Win32WindowUsesGlass(@Self) then
      Margins := FullMargins;
    DwmSetWindowAttribute(Base.Handle, DWMWA_SYSTEMBACKDROP_TYPE, @BackdropValue, SizeOf(BackdropValue));
    if Assigned(DwmExtendFrameIntoClientArea) then
      DwmExtendFrameIntoClientArea(Base.Handle, @Margins);

    DwmSetWindowAttribute(Base.Handle, DWMWA_WINDOW_CORNER_PREFERENCE, @DWMWCP_ROUND, SizeOf(DWMWCP_ROUND));

    if not Focusable and Assigned(SetWindowCompositionAttribute) then begin
      FillChar(Accent{%H-}, SizeOf(Accent), 0);
      Accent.State := ACCENT_DISABLED;
      if Acrylic then begin
        Accent.State := ACCENT_ENABLE_ACRYLICBLURBEHIND;
        Accent.Gradient := $01808080;
      end;
      Composition.Attribute := WCA_ACCENT_POLICY;
      Composition.Data := @Accent;
      Composition.Size := SizeOf(Accent);
      SetWindowCompositionAttribute(Base.Handle, @Composition);
    end;

    NoAnimations := weNoAnimations in Effects;
    DwmSetWindowAttribute(Base.Handle, DWMWA_TRANSITIONS_FORCEDISABLED, @NoAnimations, SizeOf(NoAnimations));

    ShadowClsl := GetClassLongPtrW(Base.Handle, GCL_STYLE);
    if (weShadow in Effects) and (Border.Style = wbsPlain) then begin
      if (ShadowClsl and CS_DROPSHADOW) = 0 then
        SetClassLongPtrW(Base.Handle, GCL_STYLE, ShadowClsl or CS_DROPSHADOW);
    end
    else if (ShadowClsl and CS_DROPSHADOW) <> 0 then
      SetClassLongPtrW(Base.Handle, GCL_STYLE, ShadowClsl and not CS_DROPSHADOW);

    ExStyle := GetWindowLongPtrW(Base.Handle, GWL_EXSTYLE);
    if weTaskbarInvisible in Effects then
      NewExStyle := (ExStyle and not WS_EX_APPWINDOW) or WS_EX_TOOLWINDOW
    else
      NewExStyle := (ExStyle and not WS_EX_TOOLWINDOW) or WS_EX_APPWINDOW or
        (TOPAZ_WND_BORDER_EX_STYLES[Border.Style] and WS_EX_TOOLWINDOW);
    if weNoIcon in Effects then
      NewExStyle := NewExStyle or WS_EX_DLGMODALFRAME;
    if NewExStyle <> ExStyle then
      SetWindowLongPtrW(Base.Handle, GWL_EXSTYLE, NewExStyle);
    if weNoIcon in Effects then
      Win32ApplyApplicationIcon(Base.Handle, 0);

    FrameDirty := True;
  end;

  procedure UpdateOpacity; inline;
  var
    ExStyle: DWORD;
  begin
    ExStyle := GetWindowLong(Base.Handle, GWL_EXSTYLE);

    if Opacity = 255 then begin
      if (ExStyle and WS_EX_LAYERED) <> 0 then begin
        SetWindowLong(Base.Handle, GWL_EXSTYLE, ExStyle and not WS_EX_LAYERED);
        RedrawWindow(Base.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_FRAME or RDW_ALLCHILDREN);
      end;
    end else begin
      if (ExStyle and WS_EX_LAYERED) = 0 then
        SetWindowLong(Base.Handle, GWL_EXSTYLE, ExStyle or WS_EX_LAYERED);
      SetLayeredWindowAttributes(Base.Handle, 0, Opacity, LWA_ALPHA);
    end;
  end;

  procedure UpdateTouchMode; inline;
  const
    GConfig: GESTURECONFIG = (dwID: 0; dwWant: GC_ALLGESTURES; dwBlock: 0);
  begin
    case Base.TouchMode of
      etmSimple: begin
        if Assigned(UnregisterTouchWindow) and Assigned(IsTouchWindow) and
          IsTouchWindow(Base.Handle, nil) then
          UnregisterTouchWindow(Base.Handle);

        if Assigned(SetGestureConfig) then
          SetGestureConfig(Base.Handle, 0, 1, GConfig, SizeOf(GESTURECONFIG));
      end;
      etmAdvanced:
        if Assigned(RegisterTouchWindow) and Assigned(IsTouchWindow) and
          not IsTouchWindow(Base.Handle, nil) then
          RegisterTouchWindow(Base.Handle, 0);
    end;
  end;

begin
  if not Base.Initialized then
    exit;

  FrameDirty := False;
  Visible := IsWindowVisible(Base.Handle);

  if [wupBorderStyle, wupTitlebarButtons, wupResizeable, wupTitlebarVisibility] * AParts <> [] then
    UpdateTitlebarAndBorders;

  if wupBoxBounds in AParts then
    UpdateBoxBounds;

  if wupBoxPadding in AParts then
    UpdateBoxPadding;

  if wupTitle in AParts then
    UpdateTitle;

  if [wupTitlebarColor, wupBorderColor, wupBorderVisibility] * AParts <> [] then
    UpdateTitlebarColor;

  if wupTopmost in AParts then
    UpdateTopmost;

  if [wupEffects, wupColor, wupBorderStyle, wupBoxPadding] * AParts <> [] then begin
    UpdateEffects;
    UpdateTitlebarColor;
    if wupEffects in AParts then begin
      Win32RefreshNativeFonts(@Self);
      Win32RefreshNativeThemes(@Self);
      MainMenu.Rebuild;
    end;
    if Visible and not RedrawWindow(Base.Handle, nil, 0,
      RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN) then
      RaiseLastOSError;
  end;

  if wupOpacity in AParts then
    UpdateOpacity;

  if wupTitlebarVisibility in AParts then begin
    FrameDirty := True;
    MainMenu.Rebuild;
  end;

  if wupTouchMode in AParts then
    UpdateTouchMode;

  if FrameDirty then
    WindowFrameChanged(Base.Handle);
end;

procedure TTopazUIWindow.Center(ARelativeToParent: Boolean);
var
  ParentWndRect, ChildWndRect: TRect;
  MHandle: HMONITOR;
  MInfo: TMonitorInfo;
  NewPos: TPoint;
begin
  if not GetWindowRect(Base.Handle, ChildWndRect{%H-}) then
    exit;

  if ARelativeToParent and Assigned(Parent) then begin
    if not GetWindowRect(Parent^.Base.Handle, ParentWndRect{%H-}) then
      exit;
  end else if Assigned(MonitorFromWindow) and Assigned(GetMonitorInfo) then begin
    MHandle := MonitorFromWindow(Base.Handle, MONITOR_DEFAULTTONEAREST);
    MInfo.cbSize := SizeOf(TMonitorInfo);

    if GetMonitorInfo(MHandle, @MInfo) then
      ParentWndRect := MInfo.rcMonitor
    else
      exit;
  end else
    exit;

  NewPos := TPoint.Create(
    ParentWndRect.Left + (ParentWndRect.Width - ChildWndRect.Width) div 2,
    ParentWndRect.Top + (ParentWndRect.Height - ChildWndRect.Height) div 2
  );
  SetWindowPos(Base.Handle, 0, NewPos.X, NewPos.Y, 0, 0, SWP_NOZORDER or SWP_NOSIZE);

  Base.Box.Left := DescaleValue(Base.Handle, NewPos.X);
  Base.Box.Top := DescaleValue(Base.Handle, NewPos.Y);
  Base.Box.Width := DescaleValue(Base.Handle, ChildWndRect.Width);
  Base.Box.Height := DescaleValue(Base.Handle, ChildWndRect.Height);
end;

procedure TTopazUIWindow.CenterOnMonitor(AMode: Integer);
var
  ChildWndRect: TRect;
  MHandle: HMONITOR;
  MInfo: TMonitorInfo;
  Mouse: TPoint;
  Foreground: HWND;
  NewPos: TPoint;
  Origin: TPoint;
begin
  if not GetWindowRect(Base.Handle, ChildWndRect{%H-}) then
    exit;
  if not Assigned(MonitorFromWindow) or not Assigned(MonitorFromPoint) or
    not Assigned(GetMonitorInfo) then begin
    Center(False);
    exit;
  end;

  case AMode of
    1: begin
      Foreground := GetForegroundWindow;
      if (Foreground <> 0) and (Foreground <> Base.Handle) then
        MHandle := MonitorFromWindow(Foreground, MONITOR_DEFAULTTOPRIMARY)
      else begin
        Mouse := TPoint.Create(0, 0);
        GetCursorPos(Mouse);
        MHandle := MonitorFromPoint(Mouse, MONITOR_DEFAULTTOPRIMARY);
      end;
    end;
    2: begin
      Mouse := TPoint.Create(0, 0);
      GetCursorPos(Mouse);
      MHandle := MonitorFromPoint(Mouse, MONITOR_DEFAULTTOPRIMARY);
    end;
  else
    Origin := TPoint.Create(0, 0);
    MHandle := MonitorFromPoint(Origin, MONITOR_DEFAULTTOPRIMARY);
  end;

  MInfo.cbSize := SizeOf(TMonitorInfo);
  if not GetMonitorInfo(MHandle, @MInfo) then
    exit;

  NewPos := TPoint.Create(
    MInfo.rcWork.Left + (MInfo.rcWork.Width - ChildWndRect.Width) div 2,
    MInfo.rcWork.Top + (MInfo.rcWork.Height - ChildWndRect.Height) div 2
  );
  SetWindowPos(Base.Handle, 0, NewPos.X, NewPos.Y, 0, 0, SWP_NOZORDER or SWP_NOSIZE);

  Base.Box.Left := DescaleValue(Base.Handle, NewPos.X);
  Base.Box.Top := DescaleValue(Base.Handle, NewPos.Y);
  Base.Box.Width := DescaleValue(Base.Handle, ChildWndRect.Width);
  Base.Box.Height := DescaleValue(Base.Handle, ChildWndRect.Height);
end;

procedure Win32RenderBeforeShow(AWindow: PTopazUIWindow);
var
  Meta: PTopazWin32WindowMetadata;
  Client: TRect;
begin
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  if Meta^.PaintInProgress or Assigned(ActiveCompositionPainter) or
    IsWindowVisible(AWindow^.Base.Handle) then
    exit;
  if not GetClientRect(AWindow^.Base.Handle, Client) or IsRectEmpty(Client) then
    exit;
  Meta^.PaintInProgress := True;
  try
    Win32FlushWindowLayout(AWindow);
    Meta^.CompositionPending := False;
    Meta^.DXContext.PaintPending := False;
    if Meta^.DXContext.BeginPaint(Client, True) then begin
      try
        AWindow^.Base.SendEvent(TTopazUIEvent.Create(uiePaint, AWindow));
        Win32PaintElements(AWindow);
      finally
        Meta^.DXContext.EndPaint;
      end;
      ValidateRect(AWindow^.Base.Handle, nil);
      Meta^.RenderedBeforeShow := True;
    end;
  finally
    Meta^.PaintInProgress := False;
  end;
end;

procedure Win32SyncModal(AWindow: PTopazUIWindow; ALeaving: Boolean);
var
  App: PTopazUIApplication;
  Candidate, Top: PTopazUIWindow;
  I: SizeInt;
  Floating, Blocked: Boolean;
begin
  App := AWindow^.Application;
  if not Assigned(App) then
    exit;
  Top := nil;
  for I := 0 to High(App^.Windows) do begin
    Candidate := App^.Windows[I];
    if not Assigned(Candidate) or not Candidate^.Modal or not Candidate^.Base.Initialized or
      (ALeaving and (Candidate = AWindow)) or not IsWindowVisible(Candidate^.Base.Handle) then
      continue;
    if not Assigned(Top) or (Candidate^.ModalStamp > Top^.ModalStamp) then
      Top := Candidate;
  end;
  for I := 0 to High(App^.Windows) do begin
    Candidate := App^.Windows[I];
    if not Assigned(Candidate) or not Candidate^.Base.Initialized then
      continue;
    Floating := Candidate^.PassivePopup or (Assigned(Candidate^.Base.Metadata) and
      PTopazWin32WindowMetadata(Candidate^.Base.Metadata)^.PopupMode);
    Blocked := TopazModalBlocks(Top, Candidate, Floating);
    if Blocked and IsWindowEnabled(Candidate^.Base.Handle) then begin
      EnableWindow(Candidate^.Base.Handle, False);
      Candidate^.ModalHeld := True;
    end else if not Blocked and Candidate^.ModalHeld then begin
      EnableWindow(Candidate^.Base.Handle, True);
      Candidate^.ModalHeld := False;
    end;
  end;
end;

// The smallest size never asks for more room than the monitor has to give.
procedure Win32LimitMinimumSize(AWindow: PTopazUIWindow; AInfo: PMinMaxInfo);
var
  MonitorInfo: TMonitorInfo;
  Smallest: TPoint;
begin
  Smallest := Point(Round(AWindow^.ScaleValue(Double(AWindow^.MinWidth))),
    Round(AWindow^.ScaleValue(Double(AWindow^.MinHeight))));
  if Assigned(MonitorFromWindow) and Assigned(GetMonitorInfo) then begin
    MonitorInfo.cbSize := SizeOf(MonitorInfo);
    if GetMonitorInfo(MonitorFromWindow(AWindow^.Base.Handle, MONITOR_DEFAULTTONEAREST),
      @MonitorInfo) then begin
      Smallest.X := Min(Smallest.X, MonitorInfo.rcWork.Right - MonitorInfo.rcWork.Left);
      Smallest.Y := Min(Smallest.Y, MonitorInfo.rcWork.Bottom - MonitorInfo.rcWork.Top);
    end;
  end;
  AInfo^.ptMinTrackSize := Smallest;
end;

// A modal window nobody owns is put over the window in use, so that it cannot get lost behind it.
procedure Win32OwnByActiveWindow(AWindow: PTopazUIWindow);
var
  Candidate: PTopazUIWindow;
  Active: HWND;
  I: SizeInt;
begin
  if not AWindow^.Modal or Assigned(AWindow^.Parent) or
    not Assigned(AWindow^.Application) then
    exit;
  Active := GetActiveWindow;
  for I := 0 to High(AWindow^.Application^.Windows) do begin
    Candidate := AWindow^.Application^.Windows[I];
    if Assigned(Candidate) and (Candidate <> AWindow) and
      Candidate^.Base.Initialized and (HWND(Candidate^.Base.Handle) = Active) then begin
      SetWindowLongPtrW(AWindow^.Base.Handle, GWLP_HWNDPARENT, LONG_PTR(Active));
      exit;
    end;
  end;
end;

procedure Win32ApplyFullScreen(AWindow: PTopazUIWindow); forward;

procedure TTopazUIWindow.Show;
begin
  if not IsWindowVisible(Base.Handle) then begin
    TopazStampModal(@Self);
    Win32OwnByActiveWindow(@Self);
  end;
  if PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode then begin
    LayoutElements;
    Win32RenderBeforeShow(@Self);
    ShowWindow(Base.Handle, SW_SHOWNOACTIVATE);
  end else begin
    ShowWindow(Base.Handle, SW_SHOW);
    LayoutElements;
  end;
  Win32ApplyFullScreen(@Self);
  Win32SyncModal(@Self, False);
  if PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode and not PassivePopup then
    Win32CapturePopup(@Self);
end;

procedure Win32FitPopup(AWindow: PTopazUIWindow; AWidth, AHeight: Int64;
  const APosition, AAlternate: TPoint; AHasAlternate: Boolean);
var
  WindowRect, ClientRect, WorkArea: TRect;
  Position: TPoint;
  MonitorInfo: TMonitorInfo;
  Monitor: HMONITOR;
  Width, Height: LongInt;
begin
  if not GetWindowRect(AWindow^.Base.Handle, WindowRect) or
    not GetClientRect(AWindow^.Base.Handle, ClientRect) then
    RaiseLastOSError;
  Width := Round(AWindow^.ScaleValue(AWidth)) + WindowRect.Width - ClientRect.Width;
  Height := Round(AWindow^.ScaleValue(AHeight)) + WindowRect.Height - ClientRect.Height;
  Position := APosition;
  if Assigned(MonitorFromPoint) and Assigned(GetMonitorInfo) then begin
    Monitor := MonitorFromPoint(Position, MONITOR_DEFAULTTONEAREST);
    MonitorInfo.cbSize := SizeOf(MonitorInfo);
    if not GetMonitorInfo(Monitor, @MonitorInfo) then
      RaiseLastOSError;
    WorkArea := MonitorInfo.rcWork;
    if AHasAlternate and (Position.X + Width > WorkArea.Right) then
      Position.X := AAlternate.X;
    if AHasAlternate and (Position.Y + Height > WorkArea.Bottom) then
      Position.Y := AAlternate.Y;
    Position.X := Max(WorkArea.Left, Min(Position.X, WorkArea.Right - Width));
    Position.Y := Max(WorkArea.Top, Min(Position.Y, WorkArea.Bottom - Height));
  end;
  if not SetWindowPos(AWindow^.Base.Handle, 0, Position.X, Position.Y,
    Width, Height, SWP_NOZORDER or SWP_NOACTIVATE) then
    RaiseLastOSError;
end;

procedure TTopazUIWindow.ShowRelative(AAnchor: PTopazUIElement;
  X, Y, AlternateX, AlternateY: Double);
var
  Origin: TPointF;
  Position, Primary, Alternate: TPoint;
  Bounds: TRect;
  MonitorInfo: TMonitorInfo;
  Monitor: HMONITOR;
  W, H: LongInt;
  ClientWidth, ClientHeight: Int64;
begin
  if not Assigned(AAnchor) or not Assigned(AAnchor^.Window) or
    not AAnchor^.Window^.Base.Initialized then
    raise EInvalidOperation.Create(TopazMessage(tmPopupAnchorMustBeAttachedToA));
  if AAnchor^.Window = @Self then
    raise EInvalidOperation.Create(TopazMessage(tmAPopupCannotBeAnchoredToItself));

  KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
  Win32SetFadePosition(@Self, 0);
  PTopazWin32WindowMetadata(Base.Metadata)^.FadeSlideOffset := 0;
  Win32ResetFadeOffset(@Self);
  ClientWidth := Base.Box.Width;
  ClientHeight := Base.Box.Height;
  SetLastError(0);
  if (SetWindowLongPtrW(Base.Handle, GWLP_HWNDPARENT,
    LONG_PTR(AAnchor^.Window^.Base.Handle)) = 0) and (GetLastError <> 0) then
    RaiseLastOSError;
  Parent := AAnchor^.Window;
  if PassivePopup then
    Update([wupEffects]);

  Origin := AAnchor^.AbsoluteOrigin;
  Position := Point(Round(AAnchor^.Window^.ScaleValue(Origin.X + X)),
    Round(AAnchor^.Window^.ScaleValue(Origin.Y + Y)));
  Alternate := Point(Round(AAnchor^.Window^.ScaleValue(Origin.X + AlternateX)),
    Round(AAnchor^.Window^.ScaleValue(Origin.Y + AlternateY)));
  if not ClientToScreen(AAnchor^.Window^.Base.Handle, Position) or
    not ClientToScreen(AAnchor^.Window^.Base.Handle, Alternate) then
    RaiseLastOSError;
  Primary := Position;
  PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode := not Focusable;
  if not SetWindowPos(Base.Handle, 0, Position.X, Position.Y, 0, 0,
    SWP_NOZORDER or SWP_NOSIZE or SWP_NOACTIVATE) or
    not GetWindowRect(Base.Handle, Bounds) then
    RaiseLastOSError;
  W := Bounds.Right - Bounds.Left;
  H := Bounds.Bottom - Bounds.Top;
  if Assigned(MonitorFromPoint) and Assigned(GetMonitorInfo) then begin
    Monitor := MonitorFromPoint(Position, MONITOR_DEFAULTTONEAREST);
    MonitorInfo.cbSize := SizeOf(MonitorInfo);
    if not GetMonitorInfo(Monitor, @MonitorInfo) then
      RaiseLastOSError;
    Bounds := MonitorInfo.rcWork;
    if Position.X + W > Bounds.Right then
      Position.X := Alternate.X;
    if Position.Y + H > Bounds.Bottom then
      Position.Y := Alternate.Y;
    Position.X := Max(Bounds.Left, Min(Position.X, Bounds.Right - W));
    Position.Y := Max(Bounds.Top, Min(Position.Y, Bounds.Bottom - H));
  end;
  if not SetWindowPos(Base.Handle, 0, Position.X, Position.Y, 0, 0,
    SWP_NOZORDER or SWP_NOSIZE or SWP_NOACTIVATE) then
    RaiseLastOSError;
  if PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode then begin
    Win32FitPopup(@Self, ClientWidth, ClientHeight, Primary, Alternate, True);
    if not GetWindowRect(Base.Handle, Bounds) then
      RaiseLastOSError;
    PTopazWin32WindowMetadata(Base.Metadata)^.PopupSlideDirection := -1;
    if Bounds.Top < Primary.Y then
      PTopazWin32WindowMetadata(Base.Metadata)^.PopupSlideDirection := 1;
  end;
  SetWindowPos(Base.Handle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
  Show;
  if PassivePopup then begin
    GetWindowRect(AAnchor^.Window^.Base.Handle, PTopazWin32WindowMetadata(Base.Metadata)^.WatchRect);
    SetTimer(Base.Handle, WIN_POPUP_WATCH_TIMER_ID, 120, nil);
  end;
end;

procedure TTopazUIWindow.ShowAtScreen(X, Y: Integer; AAtPointer: Boolean);
var
  P, Primary: TPoint;
  Bounds: TRect;
  MonitorInfo: TMonitorInfo;
  Monitor: HMONITOR;
  ClientWidth, ClientHeight: Int64;
begin
  KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
  Win32SetFadePosition(@Self, 0);
  PTopazWin32WindowMetadata(Base.Metadata)^.FadeSlideOffset := 0;
  Win32ResetFadeOffset(@Self);
  ClientWidth := Base.Box.Width;
  ClientHeight := Base.Box.Height;
  P := Point(X, Y);
  if AAtPointer and not GetCursorPos(P) then
    RaiseLastOSError;
  Primary := P;
  PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode := not Focusable;
  PTopazWin32WindowMetadata(Base.Metadata)^.PopupSlideDirection := -1;
  if not SetWindowPos(Base.Handle, 0, P.X, P.Y, 0, 0,
    SWP_NOZORDER or SWP_NOSIZE or SWP_NOACTIVATE) then
    RaiseLastOSError;
  if Assigned(MonitorFromPoint) and Assigned(GetMonitorInfo) then begin
    Monitor := MonitorFromPoint(P, MONITOR_DEFAULTTONEAREST);
    MonitorInfo.cbSize := SizeOf(MonitorInfo);
    if not GetMonitorInfo(Monitor, @MonitorInfo) or not GetWindowRect(Base.Handle, Bounds) then
      RaiseLastOSError;
    P.X := Max(MonitorInfo.rcWork.Left, Min(P.X, MonitorInfo.rcWork.Right - Bounds.Width));
    P.Y := Max(MonitorInfo.rcWork.Top, Min(P.Y, MonitorInfo.rcWork.Bottom - Bounds.Height));
    if not SetWindowPos(Base.Handle, 0, P.X, P.Y, 0, 0,
      SWP_NOZORDER or SWP_NOSIZE or SWP_NOACTIVATE) then
      RaiseLastOSError;
  end;
  if PTopazWin32WindowMetadata(Base.Metadata)^.PopupMode then
    Win32FitPopup(@Self, ClientWidth, ClientHeight, Primary, Primary, False);
  SetWindowPos(Base.Handle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
  Show;
end;

procedure TTopazUIWindow.BeginMove;
begin
  if not Base.Initialized then
    exit;
  ReleaseCapture;
  if FullScreen then
    exit;
  SendMessageW(Base.Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
end;

procedure TTopazUIWindow.Close;
begin
  if Base.Initialized then
    PostMessageW(Base.Handle, WM_CLOSE, 0, 0);
end;

procedure TTopazUIWindow.Minimize;
begin
  if Base.Initialized then
    ShowWindow(Base.Handle, SW_MINIMIZE);
end;

procedure Win32FullScreenFrame(AHandle: HWND; AFullScreen: Boolean);
const
  BorderColorAttribute = 34;
  CornerAttribute = 33;
var
  Color, Corner: DWORD;
begin
  if not Assigned(DwmSetWindowAttribute) then
    exit;
  if AFullScreen then begin
    Color := $FFFFFFFE;
    Corner := 1;
  end else begin
    Color := $FFFFFFFF;
    Corner := 0;
  end;
  DwmSetWindowAttribute(AHandle, BorderColorAttribute, @Color, SizeOf(Color));
  DwmSetWindowAttribute(AHandle, CornerAttribute, @Corner, SizeOf(Corner));
end;

procedure Win32ApplyFullScreen(AWindow: PTopazUIWindow);
var
  Meta: PTopazWin32WindowMetadata;
  Info: TMonitorInfo;
  Handle: HWND;
begin
  if not AWindow^.Base.Initialized then
    exit;
  Meta := PTopazWin32WindowMetadata(AWindow^.Base.Metadata);
  Handle := AWindow^.Base.Handle;
  if AWindow^.FullScreen = Meta^.FullScreenApplied then
    exit;
  if AWindow^.FullScreen then begin
    if not Assigned(MonitorFromWindow) or not Assigned(GetMonitorInfo) then
      exit;
    FillChar(Meta^.FullScreenPlacement, SizeOf(Meta^.FullScreenPlacement), 0);
    Meta^.FullScreenPlacement.length := SizeOf(Meta^.FullScreenPlacement);
    GetWindowPlacement(Handle, Meta^.FullScreenPlacement);
    FillChar(Info{%H-}, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    if not GetMonitorInfo(MonitorFromWindow(Handle, MONITOR_DEFAULTTONEAREST), @Info) then
      exit;
    Meta^.FullScreenStyle := GetWindowLongPtrW(Handle, GWL_STYLE) and WS_OVERLAPPEDWINDOW;
    Meta^.FullScreenApplied := True;
    UpdateWindowStyle(Handle, 0, WS_OVERLAPPEDWINDOW);
    Win32FullScreenFrame(Handle, True);
    SetWindowPos(Handle, HWND_TOP, Info.rcMonitor.Left, Info.rcMonitor.Top,
      Info.rcMonitor.Right - Info.rcMonitor.Left, Info.rcMonitor.Bottom - Info.rcMonitor.Top,
      SWP_NOOWNERZORDER or SWP_FRAMECHANGED);
  end else begin
    Meta^.FullScreenApplied := False;
    UpdateWindowStyle(Handle, Meta^.FullScreenStyle, WS_OVERLAPPEDWINDOW);
    Win32FullScreenFrame(Handle, False);
    if IsWindowVisible(Handle) then
      SetWindowPlacement(Handle, Meta^.FullScreenPlacement);
    WindowFrameChanged(Handle);
  end;
end;

procedure TTopazUIWindow.SetFullScreen(AValue: Boolean);
begin
  FullScreen := AValue;
  if Base.Initialized and IsWindowVisible(Base.Handle) then
    Win32ApplyFullScreen(@Self);
end;

function TTopazUIWindow.IsFullScreen: Boolean;
begin
  Result := FullScreen;
end;

procedure TTopazUIWindow.ToggleZoom;
begin
  if not Base.Initialized or not Resizeable or FullScreen then
    exit;
  if IsWindowMaximized(Base.Handle) then
    ShowWindow(Base.Handle, SW_RESTORE)
  else
    ShowWindow(Base.Handle, SW_MAXIMIZE);
end;

procedure TTopazUIWindow.SetTitlebarHeight(AHeight: Integer);
begin
  TitlebarSpan := AHeight;
end;

procedure TTopazUIWindow.SetCaptionAreas(const AAreas: UnicodeString);
var
  Start, I, Part: SizeInt;
  Value: LongInt;
  Button: array of Integer;
begin
  CaptionAreas := nil;
  Button := nil;
  Part := 0;
  OwnCaptionButtons := (Length(AAreas) > 0) and (AAreas[1] = '!');
  Start := 1 + Ord(OwnCaptionButtons);
  for I := 1 to Length(AAreas) + 1 do
    if (I > Length(AAreas)) or (AAreas[I] = ',') or (AAreas[I] = ';') then begin
      if TryStrToInt(Copy(AAreas, Start, I - Start), Value) then begin
        if Part = 0 then begin
          SetLength(CaptionAreas, Length(CaptionAreas) + 1);
          CaptionAreas[High(CaptionAreas)] := Value;
        end else begin
          SetLength(Button, Length(Button) + 1);
          Button[High(Button)] := Value;
        end;
      end;
      Start := I + 1;
      if (I <= Length(AAreas)) and (AAreas[I] = ';') then
        Part := 1;
    end;
  if Length(CaptionAreas) mod 2 <> 0 then
    CaptionAreas := nil;
  MaxButtonLeft := 0;
  MaxButtonRight := 0;
  if Length(Button) = 2 then begin
    MaxButtonLeft := Button[0];
    MaxButtonRight := Button[1];
  end;
end;

procedure TTopazUIWindow.SetTitlebarCaption(AShow: Boolean; ARight: Integer);
begin
end;

function TTopazUIWindow.TitlebarMetrics(ACompact: Boolean): UnicodeString;
begin
  Result := '';
end;

function TTopazUIWindow.IsZoomed: Boolean;
begin
  Result := Base.Initialized and IsWindowMaximized(Base.Handle);
end;

function TTopazUIWindow.IsActive: Boolean;
begin
  Result := Base.Initialized and (GetForegroundWindow = Base.Handle);
end;

procedure TTopazUIWindow.Hide;
var
  WasPassive: Boolean;
begin
  WasPassive := PassivePopup;
  KillTimer(Base.Handle, WIN_POPUP_WATCH_TIMER_ID);
  KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
  PTopazWin32WindowMetadata(Base.Metadata)^.FadeSlideOffset := 0;
  if CapturedPopup = @Self then begin
    CapturedPopup := nil;
    if GetCapture = Base.Handle then
      ReleaseCapture;
    Win32RemovePopupHook;
  end;
  if IsWindowVisible(Base.Handle) then begin
    Win32SyncModal(@Self, True);
    ShowWindow(Base.Handle, SW_HIDE);
    if Assigned(Application) and not PassivePopup then
      InterlockedDecrement(Application^.VisibleWindows);
  end;
  PTopazWin32WindowMetadata(Base.Metadata)^.RenderedBeforeShow := False;
  Win32ResetFadeOffset(@Self);
  if Assigned(PTopazWin32WindowMetadata(Base.Metadata)^.FadeEffect) or
    Assigned(PTopazWin32WindowMetadata(Base.Metadata)^.FadeVisual) then
    Win32SetFadeOpacity(@Self, 1);
  if Opacity <> 255 then begin
    Opacity := 255;
    Update([wupOpacity]);
  end;
  PassivePopup := False;
  PassiveClickable := False;
  if WasPassive then
    Update([wupEffects]);
end;

procedure TTopazUIWindow.RequestDelayedFrame(ADelay: Integer);
var
  Meta: PTopazWin32WindowMetadata;
  Due: QWord;
begin
  if not Base.Initialized then
    exit;
  Meta := PTopazWin32WindowMetadata(Base.Metadata);
  Due := GetTickCount64 + QWord(ADelay);
  if (Meta^.DelayedFrameDue <> 0) and (Meta^.DelayedFrameDue <= Due) and
    (Meta^.DelayedFrameDue > GetTickCount64) then
    exit;
  if SetTimer(Base.Handle, WIN_DELAYED_FRAME_TIMER_ID, ADelay, nil) = 0 then
    RaiseLastOSError;
  Meta^.DelayedFrameDue := Due;
end;

procedure TTopazUIWindow.RequestAnimationFrame;
var
  Meta: PTopazWin32WindowMetadata;
begin
  if not Base.Initialized then
    exit;
  Meta := PTopazWin32WindowMetadata(Base.Metadata);
  if Meta^.AnimationFramePending then
    exit;
  if not Win32RequestFrame(Base.Handle) and
    (SetTimer(Base.Handle, WIN_ANIMATION_FRAME_TIMER_ID, 16, nil) = 0) then
    RaiseLastOSError;
  Meta^.AnimationFramePending := True;
end;

procedure TTopazUIWindow.FadeIn(ADuration: Integer);
var
  Meta: PTopazWin32WindowMetadata;
  Bounds: TRect;
  OpacityAnimation, SlideAnimation: IDCompositionAnimation;
  Seconds: Double;
begin
  KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
  Meta := PTopazWin32WindowMetadata(Base.Metadata);
  Win32SetFadePosition(@Self, 0);
  Meta^.FadeSlideOffset := 0;
  if Opacity <> 255 then begin
    Opacity := 255;
    Update([wupOpacity]);
  end;
  if ADuration <= 0 then begin
    Win32ResetFadeOffset(@Self);
    if Assigned(Meta^.FadeEffect) or Assigned(Meta^.FadeVisual) then
      Win32SetFadeOpacity(@Self, 1);
    exit;
  end;
  Seconds := ADuration / 1000;
  Win32SetFadeOpacity(@Self, 0);
  if Win32CubicAnimation(0, 1, Seconds, OpacityAnimation) then begin
    if Assigned(Meta^.FadeVisual) then
      OleCheck(Meta^.FadeVisual.SetOpacityAnimation(OpacityAnimation))
    else
      OleCheck(Meta^.FadeEffect.SetOpacityAnimation(OpacityAnimation));
    Win32ResetFadeOffset(@Self);
    if Meta^.PopupMode and Win32CubicAnimation(Meta^.PopupSlideDirection * ScaleValue(8), 0, Seconds,
      SlideAnimation) then
      OleCheck(Meta^.DXContext.DCompVisual.SetOffsetY(SlideAnimation));
    if not Assigned(ActiveCompositionPainter) then
      OleCheck(GlobalDCompositionDevice.Commit);
    exit;
  end;
  if Meta^.PopupMode then begin
    if not GetWindowRect(Base.Handle, Bounds) then
      RaiseLastOSError;
    Meta^.FadeTargetX := Bounds.Left;
    Meta^.FadeTargetY := Bounds.Top;
    Meta^.FadeSlideOffset := Meta^.PopupSlideDirection * ScaleValue(8);
  end;
  Meta^.FadeStarted := GetTickCount64;
  Meta^.FadeDuration := ADuration;
  if SetTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID, 15, nil) = 0 then
    RaiseLastOSError;
  try
    Win32SetFadeOpacity(@Self, 0);
    Win32SetFadePosition(@Self, 1);
  except
    KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
    Meta^.FadeSlideOffset := 0;
    raise;
  end;
end;

procedure TTopazUIWindow.SetAnimationOpacity(AOpacity: Byte);
var
  Meta: PTopazWin32WindowMetadata;
begin
  Meta := PTopazWin32WindowMetadata(Base.Metadata);
  KillTimer(Base.Handle, WIN_POPUP_FADE_TIMER_ID);
  Win32SetFadePosition(@Self, 0);
  Meta^.FadeSlideOffset := 0;
  Win32ResetFadeOffset(@Self);
  Win32SetFadeOpacity(@Self, AOpacity / 255);
end;

function TTopazUIWindow.SendNativeMessage(AMessage: UInt64; AParam1: Int64;
  AParam2: Int64; AParam3: Int64): Int64;
var
  Ev: TTopazUIEvent;
begin
  if Base.Initialized then
    exit(Int64(SendMessageW(Base.Handle, UINT(AMessage), WPARAM(AParam1), LPARAM(AParam2))));

  Ev := TTopazUIEvent.Create(uieNativeMessage, @Self);
  Ev.Native.Message := AMessage;
  Ev.Native.Param1 := AParam1;
  Ev.Native.Param2 := AParam2;
  Ev.Native.Param3 := AParam3;

  if Base.Handlers.Fire('nativemessage', @Ev) then
    Result := Ev.Native.ReturnValue
  else
    Result := 0;
end;

function TTopazUIWindow.ScaleValue(AValue: Double): Double;
begin
  Result := AValue;

  if Base.Initialized and Assigned(GetDpiForWindow) then
    Result := PPI / 96 * AValue
  else if Assigned(Application) then
    Result := Application^.ScaleValue(AValue);
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.PublishTasks;
var
  I: SizeInt;
begin
  if Length(FTasks) > TOPAZ_SYSTEM_TASK_CAPACITY then
    raise ERangeError.Create(TopazMessage(tmTooManyTasksForTheWindowsSystem));
  for I := 0 to High(Windows) do
    Win32PublishWindowTasks(Windows[I]);
end;

procedure TTopazUIApplication.SetName(const AValue: UnicodeString);
begin
  FName := AValue;
end;

function TopazFontFamilyFound(var AFont: ENUMLOGFONTEXW; var AMetrics: NEWTEXTMETRICEXW;
  AKind: LongInt; AData: LPARAM): LongInt; stdcall;
var
  Name: UnicodeString;
begin
  Name := PWideChar(@AFont.elfLogFont.lfFaceName[0]);
  if (Name <> '') and (Name[1] <> '@') then
    TStrings(Pointer(AData)).Add(UTF8Encode(Name));
  Result := 1;
end;

procedure TopazUIFontFamilies(ANames: TStrings);
var
  Screen: HDC;
  Wanted: LOGFONTW;
begin
  Screen := GetDC(0);
  if Screen = 0 then
    exit;
  Wanted := Default(LOGFONTW);
  Wanted.lfCharSet := DEFAULT_CHARSET;
  EnumFontFamiliesExW(Screen, @Wanted, @TopazFontFamilyFound, LPARAM(Pointer(ANames)), 0);
  ReleaseDC(0, Screen);
end;

procedure TTopazUIApplication.Init;
var
  DC: HDC;
  DHandle: HWND;
  Session: TGUID;
begin
  FReportingError := False;
  Animations := TTopazUIAnimationManager.Create;
  FLanguage := TopazDefaultUILanguage;
  FTranslations := nil;
  FLanguageWarning := '';
  FIcon := '';
  FIconHandle := nil;
  FIconImage := nil;
  FTasks := nil;
  FNextTaskID := 0;
  FDefaultIconHandle := nil;
  OleCheck(CreateGUID(Session));
  FTaskSession := GUIDToString(Session);

  Terminated := False;
  VisibleWindows := 0;
  Running := False;

  DHandle := GetDesktopWindow;
  DC := GetDC(DHandle);
  try
    PPI := GetDeviceCaps(DC, LOGPIXELSY);
  finally
    ReleaseDC(DHandle, DC);
  end;

  Handle := CreateWindowExW(0, TOPAZ_TASK_WINDOW_CLASS, PWideChar(FTaskSession),
    0, 0, 0, 0, 0, 0, 0, GetModuleHandleW(nil), @Self);
  if Handle = 0 then
    RaiseLastOSError;

  if TopazDefaultApplicationName <> '' then
    SetName(TopazDefaultApplicationName)
  else
    SetName('Topaz');
  MainMenu.Init(nil);
end;

procedure TTopazUIApplication.Done;
begin
  try
    if Length(FTasks) > 0 then
      ClearTasks;
  finally
    ReleaseTasks;
    MainMenu.Done;
    FreeAndNil(Animations);
    ClearWindows;
    Handlers.Clear;
    DestroyWindow(Handle);

    if Assigned(FIconHandle) then begin
      DestroyIcon(HICON(PtrUInt(FIconHandle)));
      FIconHandle := nil;
    end;

    if FIconImage <> nil then
      FIconImage.ReleaseReference;
    FIconImage := nil;
  end;
end;

procedure TTopazUIApplication.ApplyLanguage;
var
  I: SizeInt;
begin
  for I := 0 to High(Windows) do
    Win32ApplyWindowLanguage(Windows[I]);
end;

procedure TTopazUIApplication.SetIcon(const AValue: UnicodeString);
var
  Image: TTopazUIGraphic;
begin
  Image := nil;

  if AValue <> '' then
    Image := TTopazUIGraphic.Create(AValue);

  try
    SetIconImage(Image);
    FIcon := AValue;
  finally
    if Image <> nil then
      Image.ReleaseReference;
  end;
end;

procedure TTopazUIApplication.SetIconImage(AImage: TTopazUIGraphic);
var
  NewIcon, OldIcon: HICON;
  I: SizeInt;
begin
  NewIcon := 0;

  if AImage <> nil then
    NewIcon := Win32ImageIcon(AImage.Handle);
  if AImage <> nil then
    AImage.AddReference;

  OldIcon := HICON(PtrUInt(FIconHandle));
  Win32ApplyApplicationIcon(Handle, NewIcon);

  for I := 0 to High(Windows) do
    if (Windows[I]^.IconImage = nil) and not (weNoIcon in Windows[I]^.Effects) then
      Win32ApplyApplicationIcon(Windows[I]^.Base.Handle, NewIcon);

  if FIconImage <> nil then
    FIconImage.ReleaseReference;

  FIconImage := AImage;
  FIconHandle := Pointer(PtrUInt(NewIcon));
  FIcon := '';

  if AImage <> nil then
    FIcon := AImage.FileName;
  if OldIcon <> 0 then
    DestroyIcon(OldIcon);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.SetIconImage(AImage: TTopazUIGraphic);
var
  NewIcon, OldIcon: HICON;
begin
  NewIcon := 0;
  if AImage <> nil then
    NewIcon := Win32ImageIcon(AImage.Handle);

  OldIcon := HICON(PtrUInt(IconHandle));
  IconHandle := Pointer(PtrUInt(NewIcon));

  if (NewIcon = 0) and Assigned(Application) then
    NewIcon := HICON(PtrUInt(Application^.FIconHandle));

  Win32ApplyApplicationIcon(Base.Handle, NewIcon);

  if AImage <> nil then
    AImage.AddReference;
  if IconImage <> nil then
    IconImage.ReleaseReference;

  IconImage := AImage;

  if OldIcon <> 0 then
    DestroyIcon(OldIcon);
end;

function Win32DispatchPopupKey(AApplication: PTopazUIApplication;
  const AMessage: TMSG): Boolean;
var
  Popup: PTopazUIWindow;
  Focused: PTopazUIElement;
  Handled: Boolean;
begin
  Result := False;
  Popup := CapturedPopup;
  if not Assigned(Popup) or (Popup^.Application <> AApplication) or
    (GetCapture <> Popup^.Base.Handle) then
    exit;
  if (AMessage.message = WM_MOUSEWHEEL) or
    (AMessage.message = WM_MOUSEHWHEEL) then begin
    SendMessageW(Popup^.Base.Handle, AMessage.message, AMessage.wParam, AMessage.lParam);
    exit(True);
  end;
  if (AMessage.message <> WM_KEYDOWN) and (AMessage.message <> WM_SYSKEYDOWN) and
    (AMessage.message <> WM_KEYUP) and (AMessage.message <> WM_SYSKEYUP) and
    (AMessage.message <> WM_CHAR) then
    exit;

  Result := True;
  case AMessage.message of
    WM_KEYDOWN, WM_SYSKEYDOWN:
      Handled := Win32RouteKey(Popup, uieKeyDown, AMessage.wParam,
        Win32KeyText(AMessage.wParam));
    WM_KEYUP, WM_SYSKEYUP:
      Handled := Win32RouteKey(Popup, uieKeyUp, AMessage.wParam, '');
    else
      Handled := Win32RouteKey(Popup, uieChar, AMessage.wParam,
        UnicodeString(WideChar(AMessage.wParam)));
  end;
  if Handled or (CapturedPopup <> Popup) then
    exit;
  Focused := Popup^.FocusedElement;
  if Assigned(Focused) and (Focused^.Properties.Kind = ekNative) and
    (Focused^.Base.Handle <> 0) then
    SendMessageW(Focused^.Base.Handle, AMessage.message, AMessage.wParam, AMessage.lParam);
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.Run;
var
  Message: TMSG;
  NoHandle: THandle = 0;
  LastBusy: QWord = 0;
  Quiet: QWord;

  function HasVisibleWindows: Boolean;
  var
    I: SizeInt;
  begin
    for I := Low(Windows) to High(Windows) do
      if Assigned(Windows[I]) and IsWindowVisible(Windows[I]^.Base.Handle) then
        exit(True);

    Result := False;
  end;

begin
  if Running then
    exit;

  while PeekMessageW(Message{%H-}, 0, WM_QUIT, WM_QUIT, PM_REMOVE) do;

  Terminated := False;
  Running := True;
  try
    while not Terminated and HasVisibleWindows do begin
      if Assigned(TopazUIIdle) then begin
        Quiet := GetTickCount64 - LastBusy;
        if Quiet > 30 then
          Quiet := 30;
        if MsgWaitForMultipleObjectsEx(0, NoHandle, DWORD(30 - Quiet), QS_ALLINPUT, $0004) = WAIT_TIMEOUT then
          TopazUIIdle();
      end;
      if not GetMessageW(Message{%H-}, 0, 0, 0) or (Length(Windows) = 0) then
        break;
      if (Message.message <> WM_TIMER) and (Message.message <> WM_PAINT) then
        LastBusy := GetTickCount64;
      TranslateMessage(Message);
      if not Win32DispatchPopupKey(@Self, Message) then
        DispatchMessageW(Message);

      if Terminated or not HasVisibleWindows or (Length(Windows) = 0) then
        break;

      Animations.Update;
    end;
  finally
    Running := False;
    PeekMessageW(Message{%H-}, 0, WM_QUIT, WM_QUIT, PM_REMOVE);
  end;
end;

procedure TTopazUIApplication.UpdateEvents;
var
  Message: TMSG;
begin
  if GetMessageW(Message{%H-}, 0, 0, 0) then begin
    TranslateMessage(Message);
    if not Win32DispatchPopupKey(@Self, Message) then
      DispatchMessageW(Message);

    Animations.Update;
  end;
end;

procedure TTopazUIApplication.Terminate;
begin
  Terminated := True;
end;
