unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, dynlibs;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

function InvokeDLLFunction(const ADLLName, AFuncName: WideString;
  const AArgs: TList; const ACallingConv: string = 'register'): Pointer;
const
  size_ptr = SizeOf(Pointer);
var
  h: TLibHandle;
  func: Pointer;
  i: PtrUInt;
  pargs: PPointerList;
begin
  h := SafeLoadLibrary(ADLLName);
  try
    if h = NilHandle then exit(nil);

    func := GetProcAddress(h, AnsiString(AFuncName));
    if not Assigned(func) then exit(nil);

    i := AArgs.Count;
    pargs := Pointer(Cardinal(AArgs.List) + size_ptr * AArgs.Count);

    {$asmmode intel}
    //asm
    //  push ecx
    //
    //  // Move counter to ECX
    //  mov ecx, i
    //  cmp ecx, 0
    //  jz @call_func
    //@next_arg:
    //  sub pargs, size_ptr
    //
    //  // Push an argument
    //  mov edx, [pargs]
    //  push [edx]
    //  dec ecx
    //  jnz @next_arg
    //
    //@call_func:
    //  // Call function
    //  call func
    //  mov [Result], eax
    //
    //  pop ecx
    //end;
    asm
      push rcx

      mov rcx, i
      cmp rcx, 0
      jz @call_func

      @next_arg:
        sub pargs, size_ptr

        mov rdx, [pargs]
        push rdx
        dec rcx
        jnz @next_arg

      @call_func:
        call func
        mov [Result], rax

        pop rcx
    end;
  finally
    FreeLibrary(h);
  end;
end;

var
  args: TList;

{ TForm1 }

procedure TForm1.Button1Click(Sender: TObject);
begin
  args.Clear;
  args.Add(Pointer(Integer(67)));
  //args.Add();
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  args := TList.Create;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  args.Free;
end;

end.

