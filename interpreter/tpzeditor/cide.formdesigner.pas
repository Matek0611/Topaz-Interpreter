unit CIDE.FormDesigner;

{$mode ObjFPC}{$H+}{$Q-}{$R-}

interface

uses
  Classes, SysUtils, Graphics, Forms, Controls, ExtCtrls,
  BGRABitmap, BGRABitmapPack,
  Topaz.FastContainers, Topaz.SourceUtils;

type

  TCIDEDesignerHandle = class;
  TCIDEDesignerHandles = specialize TTopazObjectList<TCIDEDesignerHandle>;

  { TCIDEDesignerHandle }

  TCIDEDesignerHandle = class
  private
    FChildren: TCIDEDesignerHandles;
    FClass: TTopazSourceString;
    FName: TTopazSourceString;
    FParent: TCIDEDesignerHandle;
  public
    constructor Create(AName, AClass: TTopazSourceString);
    destructor Destroy; override;

    property Name: TTopazSourceString read FName;
    property ClassOf: TTopazSourceString read FClass;
    property Parent: TCIDEDesignerHandle read FParent write FParent;
    property Children: TCIDEDesignerHandles read FChildren;
  end;

  { TCIDEDesignerForm }

  TCIDEDesignerForm = class(TCustomControl)
  private
    FHandle: TCIDEDesignerHandle;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    property Handle: TCIDEDesignerHandle read FHandle;
  end;

  { TCIDEDesignerView }

  TCIDEDesignerView = class(TScrollBox)

  end;

implementation

{ TCIDEDesignerHandle }

constructor TCIDEDesignerHandle.Create(AName, AClass: TTopazSourceString);
begin
  inherited Create;

  FName := AName;
  FClass := TopazUpperCase(AClass);
  FChildren := TCIDEDesignerHandles.Create();
end;

destructor TCIDEDesignerHandle.Destroy;
begin
  FChildren.Free;

  inherited Destroy;
end;

{ TCIDEDesignerForm }

constructor TCIDEDesignerForm.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);


end;

destructor TCIDEDesignerForm.Destroy;
begin


  inherited Destroy;
end;

end.

