# Rust in a dev container with a JetBrains IDE on Windows

Wrapper scripts that make the JetBrains Rust plugin work when the IDE runs on Windows and
the Rust toolchain is in a Linux dev container opened in Native mode
(**Open devcontainer projects natively**).

## Is this your problem?

Cargo works in the container's terminal, but the IDE's Cargo sync fails with one of these:

- `could not execute process ...\\devcontainer.ij\<id>@\...\rustc -vV (never executed)`
- `Execution failed (exit code 101)` with empty output
- `` `cargo metadata` reported a workspace path which does not exist at `/...` `` (in `idea.log`)
- `Build script evaluation failed`, immediately after `cargo check` starts
- `Corrupted standard library`, `Cannot attach stdlib` or `Failed to fetch stdlib package info`

## Why it happens

The plugin runs cargo inside the container but gives it Windows paths, and expects Windows
paths back. The wrappers translate in both directions:

| The plugin | The wrapper |
|---|---|
| sets `PATH`, `RUSTC` and `RUSTDOC` to Windows values | replaces them with the container's |
| sets `RUSTC_WRAPPER` to a Windows `.exe` | unsets it |
| passes `\\devcontainer.ij\<id>@\...` paths as arguments | turns them into Linux paths |
| looks up cargo's Linux paths on Windows | adds the `//devcontainer.ij/<id>@` prefix to cargo's JSON output |

Outside the IDE, the wrappers just run the real tools.

## Setup

1. Copy the `ide-rust` folder into your project, for example to `.devcontainer/ide-rust`.
   Keep LF line endings and make sure the scripts are executable:
   `chmod +x .devcontainer/ide-rust/{cargo,rustc,rustdoc,rustfmt}`
2. In **Settings | Languages & Frameworks | Rust**, set **Toolchain location** to that folder:
   `\\devcontainer.ij\<id>@\<project path>\.devcontainer\ide-rust`.
   Use the folder browser. Don't pick `.cargo/bin` or the toolchain's own `bin`, which skip the wrappers.
3. Set **Standard library** to
   `\\devcontainer.ij\<id>@\<sysroot>\lib\rustlib\src\rust`, where `<sysroot>` is the output of
   `rustc --print sysroot`. If the folder is missing, run `rustup component add rust-src`.
4. If you've seen `Corrupted standard library`, delete the plugin's broken copy in the container:
   `rm -rf ~/.cache/JetBrains/*/intellij-rust/stdlib-local-copy`
5. Reload the project in the Cargo tool window.

`<id>` changes when the container is rebuilt, so repeat steps 2 and 3 after a rebuild.

## Options

Set these as `containerEnv` in `devcontainer.json` if the defaults don't fit:

- `IDE_RUST_TOOLCHAIN_BIN`: folder with the real `cargo` and `rustc`. Default: what `rustup which rustc` reports, then `rustc` on `PATH`.
- `IDE_RUST_PATH`: extra folders for `PATH`, for example if a build script needs Node.

## Requirements and testing

The container needs `bash`, GNU `sed` and `tr`. Run `./test.sh` in the container to check the wrappers.

Worked out with IntelliJ IDEA 2026.2 on Windows, a Fedora 44 container and Rust 1.100.1.
