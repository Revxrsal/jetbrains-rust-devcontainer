#!/bin/bash
# Runs the wrappers with the same kind of environment and arguments the IDE passes.
# Needs a Rust toolchain. Works offline.
W=$(cd "$(dirname "$0")" && pwd)/ide-rust
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
U='\\devcontainer.ij\0123456789ab@'; X='//devcontainer.ij/0123456789ab@'
fails=0
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1"; echo "      expected: $3"; echo "      got:      $2"; fails=$((fails+1)); fi; }
has() { case "$2" in *"$3"*) echo "ok    $1" ;; *) echo "FAIL  $1 (missing: $3)"; fails=$((fails+1)) ;; esac; }
ide() { /usr/bin/env PATH="$U\\work\\ide-rust;C:\\WINDOWS\\system32" RUSTC="$U\\work\\ide-rust\\rustc" \
  RUSTC_WRAPPER='C:\plugins\intellij-rust\bin\win\x64\intellij-rust-native-helper.exe' "$@"; }

mkdir -p "$D/demo/src" "$D/bin" && cd "$D/demo" || exit 1
printf '[package]\nname = "demo"\nversion = "0.1.0"\nedition = "2021"\n[workspace]\n' > Cargo.toml
echo 'fn main() {}' > build.rs; echo 'fn main() {}' > src/main.rs

out=$(ide "$W/rustc" --version); has "rustc starts" "$out" "rustc "
out=$(ide "$W/cargo" metadata --format-version 1); check "metadata exit code" $? 0
has "metadata paths get the prefix" "$out" "\"workspace_root\":\"$X$D/demo\""
out=$("$W/cargo" metadata --format-version 1); has "no prefix outside the IDE" "$out" "\"workspace_root\":\"$D/demo\""
out=$(ide "$W/cargo" build --message-format=json 2>/dev/null); check "build exit code" $? 0
has "build output folder gets the prefix" "$out" "\"out_dir\":\"$X$D/demo"
has "executable gets the prefix" "$out" "\"executable\":\"$X$D/demo"
echo 'fn main() { nope }' > src/main.rs
ide "$W/cargo" build --message-format=json >/dev/null 2>&1; check "failed build keeps exit code" $? 101
ide "$W/cargo" vendor --offline "$U${D//\//\\}\\vendored" >/dev/null 2>&1
check "no folder with a Windows name" "$(find . -name '*devcontainer*' | wc -l)" 0

cp "$W/env.sh" "$D/bin/"; printf '#!/bin/sh\n. "${0%%/*}/env.sh"\nprintf "%%s" "$1"\n' > "$D/bin/arg"; chmod +x "$D/bin/arg"
a() { check "argument: $1" "$(ide "$D/bin/arg" "$1")" "$2"; }
a "$U\\home\\me\\a b" '/home/me/a b'
a "--target-dir=$U\\tmp\\t" '--target-dir=/tmp/t'
a "$X/tmp/t" '/tmp/t'
a 'k="\\\\devcontainer.ij\\0123456789ab@\\tmp\\v"' 'k="/tmp/v"'
a 'k=\"\\\\devcontainer.ij\\0123456789ab@\\tmp\\v\"' 'k="/tmp/v"'
a '--cfg=feature="a\b"' '--cfg=feature="a\b"'
a '*' '*'

echo; [ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
