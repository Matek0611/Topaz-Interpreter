# Topaz Language Elements

## Variables

```pascal
var name: type;
var name: type := value;
var name := value;
```

## Constants

```pascal
const name: type := value;
const name := value;
```

## If Statement

```pascal
if condition then ...
else ...
```

## While Loop

```pascal
while condition do ...
```

## Do..While Loop

```pascal
repeat
...
until {not} condition;
```

## For Loop

### Simple

```pascal
for {var} i := from to value do ...
for {var} i := from downto value do ...
```

### Foreach

```pascal
for {var} e in collection do ...
```

### Complex

```pascal
for {var} i of value_from..value_to{:step} do ...
for {var} i of value_from..value_to:step while condition do ...
```

## Functions

### Procedures

```pascal
procedure name({var/const} argument1: type1, ... {:= default_value}); directives;
begin
  ...
  {exit;}
end;
```

### Functions

```pascal
function name({var/const} argument1: type1, ... {:= default_value}): type; directives;
begin
  ...
  {exit value;}
end;
```

### Generic Functions

```pascal
generic name<T, ...>(arguments)(directives) => ...;
```

### Delegates

```pascal
&({var} name1: type1, ...) => ...;
&({var} name1: type1, ...) => begin ... end;
```

Example:
```pascal
var
  fact: delegate(LongNatural): LongNatural := 
    &(n: LongNatural): LongNatural => 
    inline if n < 2 then 1 
    else n * Self(n-1);
```

### Generators

```pascal
generator name(arguments): type;
begin
  ...
  yield value; ...
end;
```

## Extract Values

```pascal
extract collection to a, ..b;
```