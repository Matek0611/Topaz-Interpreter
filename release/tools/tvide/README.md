# Topaz Visual IDE

A source editor and form designer for Topaz, written in Topaz.

```bash
release/bin/topaz -m tvide [files]
```

## What it does

- Tabbed code editor with completion, navigation, rename and formatting.
- Ribbon with menus and a configurable quick access toolbar. The "Window design" and "Debugging"
  tabs appear only when they apply, and commands that cannot run are greyed.
- Window designer: `Name.tpzw` holds the design and the event bindings. `NameDesign.tpz` is generated
  from it and replaced on every save; `Name.tpz` is yours and holds the event handlers.
  See "A window in code" below.
- Run, check, messages, and a debugger with breakpoints, stepping and a variables tree.
- English and Polish; the language follows the system unless chosen in the View menu.
- Component packages can be installed from the Components menu (see `examples/Badge`). A package gives a
  component its palette picture with a `<Component>Icon()` function or `icons/<Component>.svg`.

## The code editor

- Completion opens while you type. Enter or Tab takes the chosen entry once you have typed or moved in the list,
  otherwise the key goes to the text. Tab and Shift+Tab indent. Accepting a function adds `()` with the caret inside.
- In a `use` line the list offers the modules and every public element of the module named.
- Brackets close themselves. Brackets are colored by depth, which the View menu turns off.
  A bracket under the pointer or beside the caret grows together with its partner.
- The View menu chooses the editor font from the monospaced fonts of the system.

| Keys | Action |
|---|---|
| Ctrl+Space | Completion |
| Ctrl+B, F12 | Go to definition |
| Alt+F7 | Find usages |
| Shift+F6 | Rename |
| Ctrl+Alt+L | Format the document |
| Alt+Enter | Quick actions |
| Ctrl+/ | Comment or uncomment |

## A window in code

`NameDesign.tpz` declares `NameView`: every control, menu and dialog is a public field. `Name.tpz` holds the
form, whose handlers are methods marked with `@Handles` (from `Crystal.Forms`):

```pascal
type of
  MainForm = component
    public var View: MainFormView;

    constructor();
      Self.View := MainFormView();
      BindHandlers(Self, Self.View);
    end;

    @Handles('OkButton')
    @Handles('', EventName := 'OnShow')
    public method Refresh(E: EventArgs);
      Self.View.OkButton.Caption := 'Ready';
    end;
  end;
end;

var Form := MainForm();
Form.View.Run();
```

- The first argument names a control; `''` means the window itself and its menus, actions and dialogs.
  Without `EventName` the event is `OnClick`.
- A handler must be public and take one `EventArgs`.
- The designer adds and removes the `@Handles` lines of the bindings made in it. Lines you write yourself stay.
  One event of a control has one handler.
- A program written for an earlier version, with `Handle('Name', Name)` lines, keeps that shape.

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
