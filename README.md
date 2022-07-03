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
    this is multi-line comment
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

### Type Aliases

```pascal
type MyString = String;
type MyArray = TByteArray;
type MyClass = TOtherClass;
```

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

* Dynamically Allocate Memory: `New(ptr)`
* Dynamically Free Memory: `Dispose(ptr)`

#### Example:

```pascal
var p: ^Integer;

New(p);
p^ := 6;
Writeln(p^, ' ', @p)
Dispose(p);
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