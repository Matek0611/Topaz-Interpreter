# Apple

64-bit macOS bindings:

- `CoreFoundation`: strings, collections, URLs, bundles, preferences, run loops,
  with `ToText`, `ToCFString`, `Constant` and `ConstantAddress` for exported
  constants such as `kCFBooleanTrue` or `kCFTypeArrayCallBacks`.
- `CoreGraphics`: displays, bitmap drawing, events and the window list.
- `Dispatch`: queues, groups, semaphores, `dispatch_get_main_queue`.
- `Security`: random bytes and keychain items. `IOKit`: power assertions, power
  sources and the registry.
- `LibSystem`: timing, sysctl, CommonCrypto hashes, `clonefile`, kqueue.
- `Foundation`: `NSString`, `NSArray`, `NSDictionary` and `NSNumber` components
  and the `NSObjectProtocol` and `NSCopying` features, built on `ObjC.Language`.

`Apple.Types` has the Core Foundation, Core Graphics and Dispatch type names plus
`CGRect` and related structures.

Core Foundation objects from `Create` or `Copy` functions are owned by the
caller: release each with `CFRelease`, and never pass it nil. See Apple's
[memory management guide](https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFMemoryMgmt/Concepts/Ownership.html).

## Untested

Nothing has been run on a Mac. The modules were compiled on Linux with the
platform condition swapped, which does not check names, signatures or layouts
against the frameworks. The interpreter cannot return a structure over 16 bytes
on x86_64, so `CGDisplayBounds` can only work on Apple silicon. Passing Topaz
callbacks to Dispatch runs them on other threads, which is not known to be safe.
iOS is not supported.
