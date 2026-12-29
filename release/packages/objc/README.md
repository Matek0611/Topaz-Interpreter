# ObjC

Objective-C for 64-bit targets: classes, categories and protocols written as
Topaz components (`ObjC.Classes`), features for the language constructs
(`ObjC.Language`) and the runtime itself (`ObjC.Runtime`, `ObjC.Messages`,
`ObjC.MessageDouble`, `ObjC.Types`).

The documentation is on the ObjC page of the Topaz documentation, under
Preinstalled Packages, Native Bindings.

## Untested

`release/tests/platform/linux/objc.tpz` runs when `libobjc.so.4.6` is installed.
It passed only against a small stand-in runtime written for the check, so
nothing is verified against Apple's runtime or libobjc2. Windows is compiled
only. These modules need an interpreter built from the same sources.
