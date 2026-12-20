# Topaz Visual IDE

A source editor and form designer for Topaz, written in Topaz.

```bash
release/bin/topaz release/tools/tvide [files]
```

## What it does

- Tabbed code editor with completion, navigation, rename and formatting.
- Ribbon with menus and a configurable quick access toolbar. The "Window design" and "Debugging"
  tabs appear only when they apply, and commands that cannot run are greyed.
- Window designer: `Name.tpzw` holds the design and the event bindings. `NameDesign.tpz` is generated
  from it and replaced on every save; `Name.tpz` is yours and holds the event handlers.
- Run, check, messages, and a debugger with breakpoints, stepping and a variables tree.
- English and Polish; the language follows the system unless chosen in the View menu.
- Component packages can be installed from the Components menu (see `examples/Badge`). A package gives a
  component its palette picture with a `<Component>Icon()` function or `icons/<Component>.svg`.

## Projects and executables

- A project is a `Name.tpzproj` file. Console, GUI and package projects are created from the Project
  menu; several can be open at once, next to standalone files that belong to none.
- Project options sets the main file, output, optimization, extra files and packages, run arguments,
  working folder, and the application's version, identifier, copyright and icon.
- "Build executable" writes one file holding the interpreter, the program and the packages it uses;
  a GUI project for macOS becomes an `.app`, for Linux it gets a `-install.sh` that adds a menu entry.
  Choose the target system and an icon (PNG, ICO or ICNS) in the project options. The same from a terminal:

```bash
topaz -p release/packages/ --build=Name.tpzproj [--build-target=windows|linux|macos]
```

- `package.tpk` opens as the package editor: units, new component, compile, install, export.

## Layout

`main.tpz` puts together the modules of the `Tvide` package in `packages/Tvide`.
Translations are in `lang`, icons in `packages/Tvide/Glyphs.tpz` (overrides in `icons`, see its README).

## Limits

- Building for another system needs its interpreter in `release/stubs` (see the README there).
  An executable for Linux or macOS built on Windows has no execute permission.
- A macOS `.app` built on macOS is signed for local use unless the project names an identity; it is
  not notarized. Other executables are signed only by the project's signing command.

- The debugger works on an instrumented copy of the program: it stops in the main program file
  only (a project's main file), "Step" goes to the next statement, and there are no watch expressions.
- Non-visual components and custom containers cannot be designed yet.
- Code generated for an installed component refers to it by an absolute path on this machine.
- In the dark theme some designer preview text is hard to read on a light form.
