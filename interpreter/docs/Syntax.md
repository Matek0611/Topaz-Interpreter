# Syntax

Topaz's syntax is inspired by Free Pascal.

### Case Sensitivity

All declared identifiers are **case insensitive** (like in Free Pascal).

### Comments

```pascal
// this is a single-line comment

{
    this is a multi-line comment
    awesome, right!
}
```

### Variables and Consts Declaration:

```pascal
// variables
var a: type;
var a: type := value;
var a := value;

// consts
const a: type := value;
const a := value;
```

You **cannot** declare:

* a constant with no value,
* a constant and a variable without both value and type.

### Build-In Data Types

| Data Type Name | Description | Predeclared Pointers|
|:-:|:-|-:|
|`Pointer`|Untyped pointer|`PPointer`, `PPPointer`|
|`Byte`|0 .. 255|`PByte`|
|`ShortInt`|-128 .. 127|`PShortInt`|
|`SmallInt`|-32768 .. 32767|`PSmallInt`|
|`Word`|0 .. 65535|`PWord`|
|`LongInt`|-2147483648 .. 2147483647|`PLongInt`|
|`LongWord`|0 .. 4294967295|`PLongWord`|
|`Int64`|-2<sup>63</sup> .. 2<sup>63</sup>-1|`PInt64`|
|`QWord`|0 .. 2<sup>64</sup>-1|`PQWord`|
|`Single`|1.5E-45 .. 3.4E38|`PSingle`|
|`Double`|5.0E-324 .. 1.7E308|`PDouble`|
|`Currency`|-922337203685477.5808 .. 922337203685477.5807|`PCurrency`|
|`Boolean`|true, false|`PBoolean`|
|`Char`|#0 .. #255|`PChar`|
|`WideChar`|#0 .. #65535|`PWideChar`|
|`AnsiString`|A variable-length string data type that have no length limit.|`PAnsiString`|
|`WideString`|A variable-length wide string data type that have no length limit.|`PWideString`|
|`RawByteString`|A variable-length raw string data type that have no length limit.|`PRawByteString`|
|`UnicodeString`|A variable-length unicode string data type that have no length limit.|`PUnicodeString`|
|`PChar`|Pointer to a null-terminated string without length restriction|`-`|
|`PWideChar`|Pointer to a null-terminated wide string without length restriction|`-`|
|`Auto`|Type that can hold every kind of data|`PAuto`|
|`Anonymous`|Anonymous or lambda function|`PAnonymous`|

### Type Aliases

```pascal
type MyString = String;
type MyArray = TByteArray;
type MyClass = TOtherClass;
```

### Type Info

Syntax:

```pascal
element.type.info_part
```

Available type infos:

| Name | Description |
|:-:|:-|
|`Attributes`|List of declared attributes for this element type|
|`Name`|Type name|
|`TypeSize`|Size of this type in bytes|
|`ObjectSize`|Size of the object in bytes|
|`InstanceSize`|Size of the internal object type in bytes|
|`TypeKind`|Type kind|
|`ObjectKind`|Internal object type kind|
|`IsNative`|Is set to `true` if this element is natively created|
|`Default()`|Returns default type value|

### Operators

#### List

| Name | Description |
|:-:|:-|
|`+`|Addition or unary plus|
|`-`|Substraction or unary minus|
|`*`|Multiplication|
|`**`|Power|
|`div`|Integer division|
|`/`|Real division|
|...||

#### Precedences

| Precedence | Operators |
|:-:|:-|
|...||

### Inline expression instructions

```pascal
inline instruction
```

where `instruction` may be:

- `if` condition `then` value_true `else` value_false
(returns the value) 
- `for var` element `in` collection `do` partial_value
(returns an array of the partial values)
- `begin` instruction1; instruction2; ... instructionN; `end as` value (returns the value)

### Directives

#### General Directives

| Name | Description |
|:-:|:-|
|`private`|This element cannot be exported and used in another module|
|`public`|This element is moved to the global context|

#### Function Directives

| Name | Description |
|:-:|:-|
|`varargs`|This subroutine accepts a variable number of arguments|
|`async`|This subroutine can be called asynchronously|
|`abstract`|This subroutine has only its prototype. It must be overridden to be called|
|`external`|This subroutine is called from DLL|

#### Hint Directives

Syntax:
- `directive_name`
- `directive_name` 'comment'

| Name | Description |
|:-:|:-|
|`deprecated`|This symbol is deprecated|
|`experimental`|This symbol is experimental|
|`unimplemented`|This symbol is not implemented|
|`platform`|This symbol is not portable|
|`message`|This symbol is described|

### Pointers

Be careful if you want to use pointers because they are not fully managed by the *Topaz Garbage Collector*. 

#### Declaration

```pascal
type PMyPointer = ^MyString;
type AnotherPtr = ^Double;
```

#### Pointer Address

```pascal
@SomeVariableOrConst
```

#### Memory

* Dynamically Allocate Memory: `ptr.New()`
* Dynamically Free Memory: `ptr.Free()`

#### Example

```pascal
var p: ^Integer;

p.New();
p^ := 6;
Writeln(p^, ' ', @p)
p.Free();
```

### Arrays

There are only dynamic arrays in *Topaz*. Array indexes are in the range *0..n-1*.

#### Declaration

```pascal
type MyArray = array of Byte;
type MyArray2D = array of MyArray;
type DoubleMatrix = array of array of Double;
```

#### Initialization

```pascal
var a: MyArray := [0, 3, 10];
var b: MyArray2D := [[0, 5], [4, 2, 7]];
var c: array of Integer; // := []
```

#### Methods

* `array.Resize(newsize)` - changes `array` size to `newsize`
* `array.Length` or `array.Size` - gets `array` size
* `array.Add(value)` - adds `value` to `array`
* `array.Insert(id, value)` - inserts `value` at index `id`
* `array.Remove(id)` - removes an element with index `id`
* `array.Delete(idfrom, idto)` - deletes elements with indexes from `idfrom` to `idto`
* `array.Copy(array2, idfrom, idto)` or `array.Copy(array2)` - copies elements from one array to another

#### Getters and Setters

```pascal
const x := a[1, 0]; // = a[1][0]
a[0] := 6;
```

### Functions and Procedures

```pascal
// function
function name(params): return_type; directives;
begin
 // body
end [attributes];

// procedure
procedure name(params); directives;
begin
  // body
end [attributes];
```

Params:

```pascal
// const value
  const name: type // or just name: type
// pass by reference
  var name: type
// default value
  name: type := value
// multiple arguments
  arg1: type1; arg2, arg3: type2; arg4: type3 := value
```

#### Variadic functions

Internally, the `varargs` type is equivalent to an `array of TTopazObject`.

```pascal
// declaration
function sum(): double; varargs;
begin
  Result := 0;

  for var i := 0 to varargs.Size-1 do
    Result += varargs[i];
end;

// call
a := sum(3, 2.1, 89 / 3);
```

#### Anonymous functions

```pascal
var a: anonymous := function(a: string; x: integer): string;
  begin
    Result := '';

    for var i: integer := 0 to x-1 do 
      Result += a;
  end;

var b := function(v: integer): double; varargs;
  begin
    Result := 0;

    for var i := 0 to varargs.Size-1 do
      Result += v * varargs[i];
  end;
```

#### Lambda functions

They are single instruction anonymous functions. Function directives are not allowed for them.

```pascal
function(params): return_type => (expression);
procedure(params) => (statement);
```

Examples:

```pascal
// declaration
var comp: anonymous := function(n, m: int64): boolean => (n mod m = 3);
const fl := procedure(y: double) => (s := floor(y));

// call
fl(6.7);
(function(a, b: string): integer => (a.Size + b.Size))('45', 'test to jest');
```

#### Generic functions

```pascal
generic name<types>(params)(directives) => begin 
 // body
end [attributes];

generic name<types>(params)(directives) => statement [attributes];
```

They can also be anonymous:

```pascal
generic <types>(params)(directives) => begin 
 // body
end;

generic <types>(params)(directives) => statement;
```

Any given type is equal to `auto` by default.

Examples:

```pascal
generic sum<T>(a: array of T) => begin
  Result := 0; 
  for var e in a do Result += e;
end;

var z := generic (const x: integer)(varargs; experimental 'test') => Result := x * specialize sum<auto>(varargs);

const fact := generic (const n: int64) => begin
  if n < 2 then Result := 1
  else Result := n * fact(n-1);
end;
```

#### External functions

```pascal
function name(params): type => external_stmt;
procedure name(params) => external_stmt;

// where external_stmt is:
  external in dll_name
  // or
  external name_or_ordinal_entry in dll_name
```

#### Asynchronous functions

```pascal
// declaration
procedure a(s: string); async;
begin
  for var i := 0 to 100 do 
    writeln(a, s);
end;

// call
a('A');
a('B');
```

### Classes

#### Metaclass

```pascal
type myclass = class end;
type mymeta = class of myclass;
```

### Attributes

```pascal
type TMyAttribute = class(TCustomAttribute)
  private
    FData: integer;
  public
    constructor Create(a: integer);
    begin
      FData := a;
    end;

    property IsFunction(): boolean 
      read (function: boolean => (FData mod 2 <> 0));
end;
```

```pascal
type test1 = class 
  function test2(a: integer): integer; 
  begin
    Result := a << 5;
  end [TMyAttribute(5), TMyAttribute(7)];

  property hello: string 
    read (function: string => ('hej')) [TMyAttribute(6)];
end [TMyAttribute(10)];

type test3 = ^integer [TMyAttribute(12)];
```

```pascal
var a: test3;
writeln(a.type.Attributes[0].IsFunction);
```

### TopazAssembly (TPZASM)

#### Data Types

| Name | Topaz Data Type Equivalent |
|:-:|:-|
|`i32`|`LongInt`|
|`i64`|`Int64`|
|`u32`|`LongWord`|
|`u64`|`QWord`|
|`f32`|`Single`|
|`f64`|`Double`|
|`chr`|`Char`|
|`wchr`|`WideChar`|
|`bool`|`Boolean`|

#### Operators

| Operator | Description |
|:-:|:-|
|`add`|Addition| 
|`sub`|Subtraction| 
|`mul`|Multiplication| 
|`div`|Division| 
|`mod`|Modulo| 
|`shr`|Bitwise Right Shift|
|`shl`|Bitwise Left Shift|
|`pow`|Power| 
|`and`|And| 
|`or`|Or| 
|`xor`|Xor| 
|`inc`|Increasing by 1| 
|`dec`|Decreasing by 1|
|`neg`|Negation|
|`min`|Minimum Value|
|`max`|Maximum Value|
|`floor`|Floor|
|`ceil`|Ceiling|
|`trunc`|Truncatenation|
|`abs`|Absolute Value|
|`sgn`|Signum|
|`popcnt`|Number of Set Bits|

#### Variable Table

The variable table is a reserved space for declared variables.

#### Stack

The virtual stack is a global data structure containing all the constants.

#### Memory 

The virtual memory is a global data reserved space containing all the data that can be accessed in any position.

#### Intructions

- `var.x y` - declare a variable named `y` of type `x` with default value
- `var.set x` - set a variable named `x` with the value from the top of the stack
- `var.pop x` - remove the variable `x`
- `var.clear` - clear all the declared variables
- `shared.set x` - (re)declare a variable named `x` in the current Topaz context basing on the TPZASM variable
- `shared.get x` - get the viariable/constant named `x` from the current Topaz context and put it on the stack
- `stack.x y` - create a constant of type `x` with the value `y` and put it on the stack
- `stack.size` - get and put the current size of the stack on it
- `stack.count` - get the current element count of the stack and put this value on it
- `stack.pop` - remove the top element of the stack
- `stack.clear` - clear the stack
- `memory.size` - get the current size of the memory and put it on the stack
- `memory.count` - get the current element count of the memory and put it on the stack
- `memory.add.var x` - add a declared variable `x` in the global memory
- `memory.add.y x` - add a constant of type `y` with the value `x` in the global memory
- `memory.add` - add the top of the stack in the global memory 
- `memory.get x` - get the `x`-th element of the memory and put it on the stack
- `memory.pop x` - remove the `x`-th element from the memory
- `memory.clear` - clear the memory
- `calc.x` - perform an `x` operation on the stack elements
- `label x:` - create a position within the code can be reachable by the `x` identifier
- `jump.x y z` - jump to the subroutine identified by the label `y`, if the relation `x` (`lt`, `gt`, `eq`, `lteq`, `gteq`, `neq`) between the top stack element and `z` is equal to true 
- `call x` -  procedure call to the subroutine identified by the label `x`
- `return` - return to the instruction that called the current subroutine

#### Load And Execute TopazAssembly Byte Code From File 

To do this, just use the template below:

```pascal
asm => external in 'filename.tpzasm';
```

*Important Note*: TopazAssembly can only be written as text code in Topaz modules. If you want to create byte code basing on raw text code file, use `Topaz.Core.Assembly` module.

#### Example Code

```pascal
var a := 78;

asm
  shared.get a
  stack.i32 56
  calc.sub
  var.i32 res
  var.set res
  shared.set res
end;

System.WriteLine(res); // 22
```