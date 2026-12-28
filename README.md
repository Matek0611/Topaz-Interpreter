# Topaz Interpreter
<p align="center" width="100%">
    <img src="./resources/topaz_512.png" width="200">
</p>

Topaz is an interpreted programming language based on Free Pascal.

Not affiliated with other projects named Topaz.

### Example

```
module Hello;

use Core.Text(Upper);

function Greet(Name: String): String;
  Result := 'Hello, ' + Upper(Name) + '!';
end;

begin
  PrintLine(Greet('Topaz'));
end;
```

Save it as `hello.tpz` and run `topaz hello.tpz`. It prints `Hello, TOPAZ!`.

### Installation

Download the archive for Windows, Linux or macOS from
[Releases](https://github.com/Matek0611/Topaz-Interpreter/releases), unpack it
and add its `bin` folder to your `PATH`. Keep the folders of the archive
together, because `topaz` looks for `packages` next to `bin`.

### Bundled Tools and Tests

These work from any folder:

```
topaz -m tpm list
topaz -m tvide
topaz -m tests
```

When a file or folder is not found where you are, `topaz` looks for it in its
own folder (the one above `bin`) and then in its `tools` folder.

### Building from Source

You need the current stable [Lazarus](https://www.lazarus-ide.org/). From the
repository folder:

```
lazbuild --add-package-link package/topazpkg.lpk
lazbuild -B package/topazpkg.lpk
lazbuild -B --build-mode=Release interpreter/tpzx/topazx.lpi
lazbuild -B --build-mode=Release interpreter/tpzlsp/topazlsp.lpi
```

On macOS add `--ws=cocoa` to each command. The binaries are written to
`release/bin`.

### Disclaimer

**The project is constantly being developed.** If you have any ideas, problems or suggestions, feel free to create a GitHub issue or send an email to the author or one of our contributors.

**First Release: December 2026**

### Useful Links

* [GitHub Repository](https://github.com/Matek0611/Topaz-Interpreter/)
* [GitHub Issues](https://github.com/Matek0611/Topaz-Interpreter/issues)
* [Topaz Documentation](https://matek0611.github.io/Topaz-Documentation/)

### Terminal IDE

Launch the terminal-based IDE with `topaz --tui`. It opens with an editable
module and supports multiple source tabs, file open/save dialogs, and running
the active module from the **Code** menu or with **Ctrl+R**.

When started with `--tui`, `--code <source>` opens the supplied source in a new
editor tab, and `--module <file>` opens the named module file in the initial
editor tab.

### License Information

Topaz is open source under the [Apache License 2.0](./LICENSE), except the logo
and icons, which are all rights reserved (see [ARTWORK](./ARTWORK.md)).
Copyright 2022-2026 Marcin Stefanowicz, the original author.

If you distribute Topaz or a modified version, including the runtime inside your
application, include a copy of the license and the contents of [NOTICE](./NOTICE).
Mark any files you changed.

If you build an application with Topaz, we would appreciate "Made with Topaz" in
its About box. This is a request, not a condition of the license.

The Topaz name and logo are covered by the [trademark note](./TRADEMARKS.md).

Versions published before this change remain available under BSD-3-Clause.
