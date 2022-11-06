## Syntax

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
var a: type = value;
var a = value;

// consts
const a: type = value;
const a = value;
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
|`Char`||`PChar`|
|`WideChar`||`PWideChar`|
|`AnsiString`||`PAnsiString`|
|`WideString`||`PWideString`|
|`RawByteString`||`PRawByteString`|
|`UnicodeString`||`PUnicodeString`|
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

Be careful if you want to use pointers because they are not managed by the *Topaz Garbage Collector*. ?????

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
var a: MyArray = [0, 3, 10];
var b: MyArray2D = [[0, 5], [4, 2, 7]];
var c: array of Integer; // = []
```

#### Methods

* `array.Resize(newsize)` - changes `array` size to `newsize`
* `array.Length` or `array.Size` - gets `array` size
* `array.Add(value)` or `array += value` - adds `value` to `array`
* `array.Insert(id, value)` - inserts `value` at index `id`
* `array.Remove(id)` - removes an element with index `id`
* `array.Delete(idfrom, idto)` - deletes elements with indexes from `idfrom` to `idto`
* `array.Copy(array2, idfrom, idto)` or `array.Copy(array2)` - copies elements from one array to another

#### Getters and Setters

```pascal
const x = a[1, 0]; // = a[1][0]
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
  name: type = value
// multiple arguments
  arg1: type1; arg2, arg3: type2; arg4: type3 = value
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
var a: anonymous = function(a: string; x: integer): string;
  begin
    Result := '';

    for var i: integer := 0 to x-1 do 
      Result += a;
  end;

var b = function(v: integer): double; varargs;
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
var comp: anonymous = function(n, m: int64): boolean => (n mod m = 3);
const fl = procedure(y: double) => (s := floor(y));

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

var z = generic (const x: integer)(varargs; experimental 'test') => Result := x * specialize sum<auto>(varargs);

const fact = generic (const n: int64) => begin
  if n < 2 then Result := 1
  else Result := n * fact(n-1);
end;
```

#### External functions

```pascal
function name(params): type => external_stmt;
procedure name(params) => external_stmt;

// where external_stmt is:
  external 'dll_name'
  // or
  external 'func_name' in 'dll_name'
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

---

```pascal
break/continue on condition;
x := "the {a} is so {'smart'}";
tab := for var a in 1..100 if a mod 2 = 0;

```