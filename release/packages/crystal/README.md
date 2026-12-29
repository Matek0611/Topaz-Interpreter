# Crystal

The GUI toolkit of Topaz. Import a module as `use Crystal.Module(Name)`.

| Modules | Contents |
|---|---|
| `Ribbon`, `Menus`, `Toolbars`, `Status`, `TitleBar` | Window chrome and commands |
| `Buttons`, `Boxes`, `Sliders`, `Images`, `Gallery`, `VideoViews` | Controls |
| `Views`, `Forms`, `Design`, `Attributes`, `Resources` | Views, event binding and designer support |
| `Docking`, `Dialogs`, `Editors`, `Toasts`, `Hints`, `Splash` | Panels, windows and notifications |
| `Editor`, `Terminal` | Code editor and terminal emulator |
| `Documents`, `RichText`, `RichLayout`, `Math`, `Media` | Documents and media |
| `Themes` | Light and dark palettes |

`CodeEditor` colors brackets by depth (`BracketColors`), enlarges the pair under the pointer or beside the caret and takes any
installed font (`FontName`). `LanguageService := True` turns on completion, hints and diagnostics for Topaz.

## Memory

An element with event handlers is released once nothing refers to it, and a window with elements is kept until
`Dispose()`. A `RibbonPopupWindow` creates its window when it is first shown. Call its `Dispose()` when you
replace a menu.
