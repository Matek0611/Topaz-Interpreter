# REST

Attribute-routed REST servers. Register functions or controller components, then run the server loop.

```
use REST.Attributes(HttpGet, Route, Controller);
use REST.Context(RestContext);
use REST.Results(RestResult, Ok, Created);
use REST.Router(AddFunction, AddController);
use REST.Server(Start, Run);

@HttpGet('/users/{id:int}')
function ShowUser(ACtx: RestContext): RestResult;
  Result := Ok(#['id': ACtx.Param('id')]);
end;

@Route('/report', Verb := 'POST', Timeout := 5000)
@Async
function BuildReport(ACtx: RestContext): RestResult;
  Result := Created(#['status': 'done'], '/reports/1');
end;

AddFunction(ShowUser);
AddFunction(BuildReport);
Start(8080);
Run();
```

## Pieces

| Module | Purpose |
| --- | --- |
| `Attributes` | `@Route(path, Verb, Timeout)`, `@HttpGet/Post/Put/Patch/Delete(path)`, `@Controller(prefix)` |
| `Router` | `AddFunction`, `AddFunctions([...])`, `AddModule('Pkg.Module')`, `AddController`, route lookup with `{name}` and `{name:int}` segments, 404/405 |
| `Context` | `RestContext`: `Param`, `Query`, `Header`, `JsonValue`, `Body` |
| `Results` | `Ok`, `Created`, `NoContent`, `BadRequest`, `NotFound`, `Problem` (RFC 7807), `PlainText`, `JsonResult` |
| `Server` | `Start`, `StartTls`, `Run`, `Poll`, `Halt`, `Shutdown`, `SetDefaultTimeout`, and `Handle` for socketless tests |
| `Meta` | `GET /meta/routes` lists the registered routes; register with `AddModule('REST.Meta')` |
| `Health` | `GET /health` liveness route; register with `AddModule('REST.Health')` |
| `Json` | `ToJson` for strings, numbers, booleans, nil, arrays, maps and component properties |

## Registering routes

- `AddFunction(f)` and `AddFunctions([f, g, h])` take function values, so they work for functions in the main script.
- `AddModule('MyApp.Routes')` registers every route-attributed function and every `@Controller` component of a module in one call. Import the module first with `use`. Functions with several overloads are skipped, and a controller is created with its no-argument constructor.
- `AddController(obj)` registers the attributed public methods of a component.

## Concurrency

The loop thread owns every socket call. A handler marked `@Async` runs on the task pool, so slow handlers do not block other requests; its result is answered by the loop. Plain handlers run inline. `@Async` handlers must return `RestResult`. A route `Timeout` (or `SetDefaultTimeout`) answers 504 when a handler is too slow; the late result is discarded and the task is not cancelled.

## Limits

- Handlers take one `RestContext` and return `RestResult` (or any value, which becomes a 200 JSON body).
- Attribute names `HttpGet` and friends are used because `Get` is a reserved word.
- Controller methods are found through `GetMethodNames`; only public methods with route attributes are registered.
- `Handle(verb, path, query, body, headers)` runs the router without a socket, for tests.
