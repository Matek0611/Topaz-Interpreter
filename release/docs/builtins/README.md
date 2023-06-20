[&lt;&lt; Home Page](../README.md)

# Built-ins

## Simple Data Types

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
|`AnsiString`|A variable-length string data type that have no length limit|`PAnsiString`|
|`WideString`|A variable-length wide string data type that have no length limit|`PWideString`|
|`RawByteString`|A variable-length raw string data type that have no length limit|`PRawByteString`|
|`UnicodeString`|A variable-length unicode string data type that have no length limit|`PUnicodeString`|
|`CString`|Pointer to a null-terminated string without length restriction|`-`|
|`CWideChar`|Pointer to a null-terminated wide string without length restriction|`-`|
|`Auto`|Type that can hold any kind of data|`PAuto`|
|`Anonymous`|Anonymous or lambda function|`PAnonymous`|

## Complex Data Types

* [Arrays](./arrays.md)