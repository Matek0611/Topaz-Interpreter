# Topaz-Interpreter
 Topaz is supposed to be a new interpreted programming language based on Free Pascal.

### **Project is under construction!**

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
|`Single`|...||
|``|||
|`auto` / `Variant`|Type that can hold every kind of data|`PAuto`, `PVariant`|
|`anonymous`|Anonymous or lambda function|`PAnonymous`|

### Type Aliases

```pascal
type MyString = String;
type MyArray = TByteArray;
type MyClass = TOtherClass;
```

### Directives

#### General Directives

| Name | Description |
|:-:|:-|
|`local`|This element cannot be exported and used in another module|
|`public`|This element is moved to the global context|

#### Function directives

| Name | Description |
|:-:|:-|
|`varargs`|This procedure/function accepts a variable number of arguments|
|`async`|This procedure/function can be called asynchronously|

#### Hint Directives

Syntax:
- `directive_name`
- `directive_name` 'comment'

| Name | Description |
|:-:|:-|
|`deprectated`|This symbol is deprecated|
|`experimental`|This symbol is experimental|
|`unimplemented`|This symbol is not implemented|
|`platform`|This symbol is not portable|

### Pointers

Be careful if you want to use pointers because they are not managed by the *Topaz Garbage Collector*.

#### Declaration:

```pascal
type PMyPointer = ^MyString;
type AnotherPtr = ^Double;
```

#### Pointer Address:

```pascal
@SomeVariableOrConst
```

#### Memory:

* Dynamically Allocate Memory: `ptr.New`
* Dynamically Free Memory: `ptr.Free`

#### Example:

```pascal
var p: ^Integer;

p.New;
p^ := 6;
Writeln(p^, ' ', @p)
p.Free;
```

### Arrays

There are only dynamic arrays in *Topaz*. Array indexes are in the range *0..n-1*.

#### Declaration:

```pascal
type MyArray = array of Byte;
type MyArray2D = array of MyArray;
type DoubleMatrix = array of array of Double;
```

#### Initialization:

```pascal
var a: MyArray = [0, 3, 10];
var b: MyArray2D = [[0, 5], [4, 2, 7]];
var c: array of Integer; // = []
```

#### Methods:

* `array.Resize(newsize)` - changes `array` size to `newsize`
* `array.Length` or `array.Size` - gets `array` size
* `array.Add(value)` or `array += value` - adds `value` to `array`
* `array.Insert(id, value)` - inserts `value` at index `id`
* `array.Remove(id)` - removes an element with index `id`
* `array.Delete(idfrom, idto)` - deletes elements with indexes from `idfrom` to `idto`

#### Getters and Setters:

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
end;

// procedure
procedure name(params); directives;
begin
  // body
end;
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

Internally, `varargs` type is equivalent to `array of TTopazClassVariant`.

```pascal
// declaration
function sum: double; varargs;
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

var b = function(v: integer): double; varargs; experimental 'test';
  begin
    Result := 0;

    for var i := 0 to varargs.Size-1 do
      Result += v * varargs[i];
  end;
```

#### Lambda functions

They are single instruction anonymous functions. Function directives are not allowed for them.

```pascal
function(params): return_type as (Result := value);
procedure(params) as (statement);
```

Examples:

```pascal
// declaration
var comp: anonymous = function(n, m: int64): boolean as (Result := n mod m = 3);
const fl = procedure(y: double) as (s := floor(y));

// call
fl(6.7);
(function(a, b: string): integer as (Result := a.Size + b.Size))('45', 'test to jest');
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
await a('A');
await a('B');
```

If an async function is called without the `await` keyword, it is called synchronously (like other normal functions).
