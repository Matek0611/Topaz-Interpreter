[&lt;&lt; Home Page](../README.md)
| [Built-ins](./README.md)

# Arrays

`Array` is a data structure that enables storing a collection of multiple items in one area. ...

## Syntax

```
array of Type
array of array of ... Type
```

## Methods

<dl>
    <dt>**procedure** ***Add***(); **varargs**;</dt>
    <dd>
        Adds the specified elements to the end of an array. If no arguments are given, the procedure does nothing.
    </dd>
</dt>

<dl>
    <dt>**function** ***At***(*AIndex*: Int64): Auto;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Concatenate***(): TAutoArray; **varargs**;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Delete***(*AStartIndex*: Int64; *AEndIndex*: Int64 := -1);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Duplicate***(): array of Type;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Every***(*ACallback*: Anonymous): Boolean;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Fill***(*AValue*: Auto; *AStartIndex*: Int64 := 0; *AEndIndex*: Int64 := -1);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Filter***(*ACallback*: Anonymous): TAutoArray;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Foreach***(*ACallback*: Anonymous);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Insert***(*AValue*: Auto; *AIndex*: Int64);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Join***(*ASeparator*: UnicodeString := ''): UnicodeString;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Length***(): Int64;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Map***(*ACallback*: Anonymous): TAutoArray;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Reduce***(*ACallback*: Anonymous; *AInitValue*: Auto := Type.Default(); *AReverse*: Boolean := false): Auto;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Remove***(*AIndex*: Int64);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Resize***(*ANewSize*: Int64);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Reverse***();</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Reversed***(): array of Type;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Size***(): Int64;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Some***(*ACallback*: Anonymous): Boolean;</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**procedure** ***Sort***(*AComparator*: Anonymous := nil);</dt>
    <dd>
        X
    </dd>
</dt>

<dl>
    <dt>**function** ***Sorted***(*AComparator*: Anonymous := nil): array of Type;</dt>
    <dd>
        X
    </dd>
</dt>