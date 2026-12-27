# Sourced by the wrappers in this folder. Translates between a JetBrains IDE running on
# Windows and Rust tools running in a Linux dev container.
# External commands can't be used until PATH has been reset below.

# Prefix under which the IDE sees the container's files, e.g. //devcontainer.ij/<id>@
# Empty when the caller isn't the IDE.
IDE_ROOT=
case "$PATH" in
  *'\\devcontainer.ij\'*)
    IDE_ROOT=${PATH#*'\\devcontainer.ij\'}
    IDE_ROOT="//devcontainer.ij/${IDE_ROOT%%'\'*}"
    ;;
esac

# The IDE replaces PATH with the ;-separated Windows one.
if [ -n "$IDE_ROOT" ]; then
  PATH="${IDE_RUST_PATH:+$IDE_RUST_PATH:}${CARGO_HOME:-$HOME/.cargo}/bin:/usr/local/cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
  export PATH
fi

# Folder with the real tools. rustup is asked first so rust-toolchain.toml is respected.
T=${IDE_RUST_TOOLCHAIN_BIN:-}
if [ -z "$T" ]; then
  T=$(rustup which rustc 2>/dev/null) || T=$(command -v rustc)
  T=${T%/*}
fi
if [ ! -x "$T/rustc" ]; then
  echo "ide-rust: no Rust toolchain found, set IDE_RUST_TOOLCHAIN_BIN to its bin folder" >&2
  exit 127
fi

if [ -n "$IDE_ROOT" ]; then
  PATH="$T:$PATH"

  case "$RUSTC" in *\\*) export RUSTC="$T/rustc" ;; esac
  case "$RUSTDOC" in *\\*) export RUSTDOC="$T/rustdoc" ;; esac

  # The plugin's compiler wrapper is a Windows .exe, which can't run in the container.
  case "$RUSTC_WRAPPER" in *\\*) unset RUSTC_WRAPPER ;; esac

  # Paths in arguments arrive with the IDE's prefix, either plain (`cargo vendor <dir>`)
  # or as an escaped TOML string (`--config key="\\\\devcontainer.ij\\..."`), sometimes
  # with the quotes escaped as well.
  # Sourced without arguments, so `set --` changes the calling script's arguments.
  for arg in "$@"; do
    shift
    case "$arg" in
      *'=\"'*'\"') arg=$(printf '%s' "$arg" | sed 's#\\"#"#g') ;;
    esac
    case "$arg" in
      '\\devcontainer.ij\'*|*'=\\devcontainer.ij\'*|//devcontainer.ij/*|*=//devcontainer.ij/*)
        arg=$(printf '%s' "$arg" | sed -E 's#(^|=)(//|\\\\)devcontainer\.ij[/\\][^/\\]+@#\1#' | tr '\\' '/') ;;
      *'="\\\\devcontainer.ij\\'*)
        arg=$(printf '%s' "$arg" | sed -E 's#="\\\\\\\\devcontainer\.ij\\\\[^\\]+@#="#; s#\\\\#/#g') ;;
    esac
    set -- "$@" "$arg"
  done
fi
