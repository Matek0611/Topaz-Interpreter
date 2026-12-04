# Apple

64-bit macOS bindings: `CoreFoundation` (with `ToText`), `CoreGraphics`,
`Dispatch`, `Security`, `LibSystem`. `Apple.Types` has the Core Foundation, Core
Graphics and Dispatch type names plus `CGRect` and related structures.

Core Foundation objects from `Create` or `Copy` functions are owned by the
caller: release each with `CFRelease`, and never pass it nil. See Apple's
[memory management guide](https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFMemoryMgmt/Concepts/Ownership.html).

These declarations have only been checked to parse; neither x64 nor ARM64 has
been run. iOS is not supported.
