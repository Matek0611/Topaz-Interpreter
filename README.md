# Topaz Interpreter
<p align="center" width="100%">
    <img src="./resources/topaz_512.png" width="200">
</p>

Topaz is a interpreted programming language based on Free Pascal.

### Disclaimer

**The project is constantly being developed.** If you have any ideas, problems or suggestions, feel free to create a GitHub issue or send an email to the author or one of our contributors.

**First Release: December 2025**

### Useful Links

* [GitHub Repository](https://github.com/Matek0611/Topaz-Interpreter/)
* [GitHub Issues](https://github.com/Matek0611/Topaz-Interpreter/issues)
* [Topaz Documentation](#)

### Terminal IDE

Launch the terminal-based IDE with `topaz --tui`. It opens with an editable
module and supports multiple source tabs, file open/save dialogs, and running
the active module from the **Code** menu or with **Ctrl+R**.

Common shortcuts: **Ctrl+N** (new module), **Ctrl+O** (open), **Ctrl+S**
(save), **Ctrl+Shift+S** (save as), and **Ctrl+Alt+S** (save all). Use the
**View** menu to show or hide the messages panel. Choose English, Polish, or
the system language from **File > Settings**.
Settings applied in the dialog are saved in the user's application config
directory and restored the next time the TUI starts.
Use **Run > Debug** to pause at the first instruction in the debugger window,
or **Run > Run to Cursor** to run until the editor's current line. Use **Step**
to execute one instruction or **Continue** to run to the next breakpoint. The
debugger separates the complete bytecode, locals and registers, call stack, and
runtime details into tabs. The Variables tab groups locals and registers by
stack frame under bold section headers. The bytecode view includes source
positions and breakpoint markers; runtime details include arguments and loaded
modules. Debugger labels and status values follow the selected interface
language; bytecode, identifiers, and runtime values remain unchanged. Enabled
tab controls can be focused with **Tab** and navigated with the arrow keys.

When started with `--tui`, `--code <source>` opens the supplied source in a new
editor tab, and `--module <file>` opens the named module file in a new tab.

### License Information

Please refer to the [LICENSE](./LICENSE), in particular for information on the terms of use.
