# Topaz 2026.1

Topaz is an interpreted programming language based on Free Pascal.

## Getting Started

Add the `bin` folder to your `PATH`, save this as `hello.tpz`

```
PrintLine('Hello from Topaz!');
```

and run it:

```
topaz hello.tpz
```

## Tools

```
topaz -m tvide             visual IDE
topaz -m tpm help          package manager
topaz -m tests             tests of this installation
topaz --build=hello.tpz    standalone program
```

## Folders

| Folder | Contents |
|---|---|
| `bin` | Interpreter, language server and the `topazlib` library for embedding Topaz |
| `packages` | Bundled packages |
| `tools` | IDE and package manager |
| `tests` | Tests |
| `lang` | Translation template |
| `stubs` | Interpreters used to build programs for other systems |

Keep the folders together, because `topaz` looks for them next to `bin`.

## More

* [Documentation](https://matek0611.github.io/Topaz-Documentation/)
* [Source code and issues](https://github.com/Matek0611/Topaz-Interpreter/)

Topaz is open source under the Apache License 2.0, see `LICENSE.txt` and
`NOTICE.txt`. The logo and icons are all rights reserved.
