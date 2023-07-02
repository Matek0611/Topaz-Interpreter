[&lt;&lt; Home Page](../README.md)
| [Built-ins](./README.md)

# Arrays

`Array` is a data structure that enables storing a collection of multiple items, all of which having the same data type. Topaz arrays are dynamic and zero-indexed. 

## Syntax

```
array of Type
array of array of ... Type
```

## Indexes

...

## Methods

>> **procedure** ***Add***(); **varargs**;

> Adds the specified elements to the end of an array. If no arguments are given, the procedure does nothing.

>> **function** ***At***(*AIndex*: Int64): Auto;

> X

>> **function** ***Concatenate***(): TAutoArray; **varargs**;

> X

>> **procedure** ***Delete***(*AStartIndex*: Int64; *AEndIndex*: Int64 := -1);

> X

>> **function** ***Duplicate***(): array of Type;

> X

>> **function** ***Every***(*ACallback*: Anonymous): Boolean;

> X

>> **procedure** ***Fill***(*AValue*: Auto; *AStartIndex*: Int64 := 0; *AEndIndex*: Int64 := -1);

> X

>> **function** ***Filter***(*ACallback*: Anonymous): TAutoArray;

> X

>> **procedure** ***Foreach***(*ACallback*: Anonymous);

> X

>> **procedure** ***Insert***(*AValue*: Auto; *AIndex*: Int64);

> X

>> **function** ***Join***(*ASeparator*: UnicodeString := ''): UnicodeString;

> X

>> **function** ***Length***(): Int64;

> Returns the number of elements in the array.

>> **function** ***Map***(*ACallback*: Anonymous): TAutoArray;

> X

>> **function** ***Reduce***(*ACallback*: Anonymous; *AInitValue*: Auto := Type.Default(); *AReverse*: Boolean := false): Auto;

> X

>> **procedure** ***Remove***(*AIndex*: Int64);

> X

>> **procedure** ***Resize***(*ANewSize*: Int64);

> X

>> **procedure** ***Reverse***();

> X

>> **function** ***Reversed***(): array of Type;

> X

>> **function** ***Size***(): Int64;

> Equivalent to the size of pointer (8 for a 64-bit OS). 

>> **function** ***Some***(*ACallback*: Anonymous): Boolean;

> X

>> **procedure** ***Sort***(*AComparator*: Anonymous := nil);

> The `sort()` method sorts the elements of an array using block sort algorithm. The default sort order is ascending. To sort the elements in an array without mutating the original array, use `Sorted()` function.<br><br>
> *`AComparator`*<br>
> A function that defines the sort order. The return value should be a boolean value that indicates the relative order of the two elements: `false` if `a` is greater than `b`, `true` if `a` is smaller than `b`. The function is called with the following arguments:<br>
> `a` - the first element for comparison.<br>
> `b` - the second element for comparison.<br>
> If omitted, the array elements are sorted using the inbuilt `<` operator or its overload in case it has been declared. 


>> **function** ***Sorted***(*AComparator*: Anonymous := nil): array of Type;

> First, `sorted()` method creates a copy of an array. Then it sorts the array just like the `sort()` function. Finally, the copied and sorted array is returned.

## Examples

* Sorting an array of given strings:
  
  *Code:*
  ```
  var n: Integer;
  var arr: array of UnicodeString;
  
  System.ReadLine(n);

  arr.Resize(n);
  arr.Foreach(procedure(v: UnicodeString; i: Int64);
  begin
    System.Read(v);
    arr[i] := v;
  end);
  arr.Sort();

  System.WriteLine(arr.Join(", "));
  ```

  *Possible output:*
  ```
  Grzesiek, Jan, Janek, Sebek, Wujas
  ```

* Arithmetic average calculation:
  
  *Code:*
  ```
  var a := [15, 7, 5, 9, 12, 9, 5, 10, 9, 2];
  System.WriteLine(a.Reduce(function(acc, v: Double): Double => acc + v) / a.Length());
  ```

  *Possible output:*
  ```
  8.3
  ```