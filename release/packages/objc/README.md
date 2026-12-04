# ObjC

Objective-C runtime bindings for 64-bit macOS.

- `ObjC.Types`: `id`, `Class`, `SEL`, `IMP`, `NSInteger`, `NSRange`, `NSRect`
  and others. Objective-C `BOOL` is `ObjCBool`.
- `ObjC.Runtime`: classes, selectors, methods, retain/release, autorelease
  pools, `GetClass`, `Selector`, and `objc_msgSend` overloads returning
  `Pointer`.
- `ObjC.MessageDouble`: `objc_msgSend` overloads returning `Double`. Do not
  import both `objc_msgSend` sets into one scope.

Only the argument shapes listed in the modules are available; declare your own
overload for others. The argument types must match the method exactly.
These declarations have only been checked to parse; none has been run.
