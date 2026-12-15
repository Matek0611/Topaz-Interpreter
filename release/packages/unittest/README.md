# UnitTest

Unit testing for Topaz: attribute fixtures or plain functions, fluent assertions, spies, parameterized tests, filtering, and console, TAP, JSON and JUnit reports.

## Quick start

```
use UnitTest.Attributes(TestFixture, Test, TestCase, TestCases, SetUp);
use UnitTest.Expect(Expect, ExpectNot);
use UnitTest.Registry(AddFixture);
use UnitTest.Runner(RunTests);

@TestFixture(Name := 'Calculator')
type CalculatorTests = component
  private var Total: Integer;

  @SetUp
  public method Reset();
    Self.Total := 0;
  end;

  @Test(Name := 'adds numbers')
  public method Adds();
    Self.Total += 2;
    Expect(Self.Total).ToEqual(2);
  end;

  @TestCase(2)
  @TestCase(4)
  public method Even(AValue: auto);
    Expect(AValue mod 2).ToEqual(0);
  end;

  @TestCases('Rows')
  public method Sums(ARow: auto);
    Expect(ARow[0] + ARow[1]).ToEqual(ARow[2]);
  end;

  public method Rows(): array of auto;
    Result := [[1, 2, 3], [2, 2, 4]];
  end;
end;

AddFixture(CalculatorTests);
exit RunTests();
```

```
topaz -p release/packages/ calculator-tests.tpz
```

`exit RunTests();` gives the script an exit code a build server can use: `0` when everything passed, `1` when a test failed or none was selected, `2` for a wrong argument or a report that cannot be written.

## Function style

Suites can be built without components. Pass plain functions, not methods.

```
use UnitTest.Expect(Expect);
use UnitTest.Registry(AddSuite, AddTest, AddTestCases, AddSkippedTest, BeforeEach);
use UnitTest.Runner(RunTests);

var Items: array of Integer := [];

function Reset();
  Items := [];
end;

function StartsEmpty();
  Expect(Items).ToBeEmpty();
end;

function IsPositive(AValue: auto);
  Expect(AValue).ToBeGreaterThan(0);
end;

AddSuite('List');
BeforeEach(Reset);
AddTest('starts empty', StartsEmpty);
AddTestCases('positive', IsPositive, [1, 5, 9]);
AddSkippedTest('sorting', StartsEmpty, 'not written yet');
exit RunTests();
```

## Tests in modules

Keep tests next to the code in a package and register a whole module at once. The module has to be imported with `use` first.

```
use MyApp.MathTests(VectorTests);
use UnitTest.Registry(AddModule);
use UnitTest.Runner(RunTests);

AddModule('MyApp.MathTests');
exit RunTests();
```

`AddModule` picks up every `@TestFixture` component, and every function with `@Test` or `@TestCase`.

## Attributes

| Attribute | On | Effect |
| --- | --- | --- |
| `@TestFixture(Name)` | component | Marks a fixture for `AddModule` and names it |
| `@Test(Name)` | method, function | A test |
| `@TestCase(Value, Name)` | method, function, repeatable | One run per value, passed as the only argument |
| `@TestCases(Source)` | method | One run per item of the array returned by the method `Source` |
| `@SetUp`, `@TearDown` | method, function | Around every test |
| `@SetUpAll`, `@TearDownAll` | method, function | Once around the fixture |
| `@Skip(Reason)` | method, function, component | Reported as skipped |
| `@Category(Name)` | method, function, component, repeatable | Selected with `--category` and `--exclude` |
| `@MaxDuration(Milliseconds)` | method, function | A slower test fails |

`@TestCase` takes constants such as numbers, text and booleans. Use `@TestCases` for arrays and other values.

## Matchers

`Expect(value)` requires the matcher to hold, `ExpectNot(value)` requires it not to. Matchers chain, and `.Because('...')` adds an explanation to the failure message.

| Matcher | Passes when |
| --- | --- |
| `ToEqual(x)` | Deep equality of numbers, text, arrays, maps and components |
| `ToBeTrue()`, `ToBeFalse()`, `ToBeNil()` | The value is exactly that |
| `ToBeOfType(name)` | The runtime type name matches, ignoring case |
| `ToBeGreaterThan(x)`, `ToBeAtLeast(x)`, `ToBeLessThan(x)`, `ToBeAtMost(x)`, `ToBeBetween(a, b)` | Ordering |
| `ToBeCloseTo(x, tolerance)` | Floating point comparison |
| `ToContain(x)` | Substring, array item or map key |
| `ToHaveLength(n)`, `ToBeEmpty()` | Length of text, array or map |
| `ToStartWith(s)`, `ToEndWith(s)`, `ToMatch(regex)` | Text shape |
| `ToRaise(part)`, `ToRaiseType(name)` | The function under test raises |

`UnitTest.Failures` adds `Fail(message)` and `SkipTest(reason)`.

## Spies

`UnitTest.Doubles.Spy` records calls and returns prepared answers. Forward a callback to it from a plain function.

```
use UnitTest.Doubles(Spy);

var Saved := Spy.New();

function Save(AValue: auto): auto;
  Result := Saved.Call(AValue);
end;

Saved.ReturnsInOrder([True, False]);
Save('first');
Saved.VerifyCalled(1);
Saved.VerifyCalledWith('first');
```

## Command line

Arguments follow the script name.

| Argument | Effect |
| --- | --- |
| `--filter=TEXT` | Run tests whose `Suite > name` contains TEXT, ignoring case |
| `--category=NAME`, `--exclude=NAME` | Select by category |
| `--fail-fast` | Stop after the first failure |
| `--shuffle`, `--seed=N` | Random order, repeatable with the printed seed (1 to 65000) |
| `--repeat=N` | Run the selection N times, to hunt flaky tests |
| `--list` | Print the selected tests without running them |
| `--tap`, `--json` | Print a TAP or JSON report |
| `--json=FILE`, `--junit=FILE` | Save a report |
| `--quiet`, `--no-color` | Less output, plain output (`NO_COLOR` works too) |
| `--allow-empty` | Succeed when nothing is selected |
| `--help` | List the arguments |

To drive the runner from code, use `Run(options)` from `UnitTest.Runner`. It returns a `TestReport` with the counters and one `TestResult` per test.

## Failed and error

A test is **failed** when an expectation or `Fail` stopped it, and an **error** when any other exception did. `AssertTrue` from `Core.Diagnostics` raises a runtime exception, so it is reported as an error.

## Limits

- Needs an interpreter built from the current sources. Older builds crash with an access violation when a fixture method returns nothing.
- Tests run one after another in the same interpreter. Global variables keep their values between tests, so reset them in a set up hook.
- Asynchronous tests are not awaited. Call `Wait` inside a synchronous test. A fixture method marked `@Async` fails, but an `@Async` plain function cannot be detected and passes without being awaited.
- `@MaxDuration` is checked after the test finishes, so it does not stop a test that hangs.
- A fixture has one instance for all its tests.
- Reflection reports method and function names without their original case. Set `Name` for readable reports.
- Failure messages do not include source lines.
