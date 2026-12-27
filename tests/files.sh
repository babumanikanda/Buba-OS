#!/usr/bin/env bash
# The disk work of the Files app, in a throw-away folder. Needs `gio` (glib) for the bin; without it those checks are skipped.
# shellcheck disable=SC2016,SC2034  # the conditions are strings that `ok` evaluates later
set -u
cd "$(dirname "$0")/.." || exit 1
fs=$PWD/bin/buba-fs
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME=$work/home XDG_DATA_HOME=$work/home/.local/share
mkdir -p "$HOME/a/sub" "$HOME/b"
cd "$HOME" || exit 1
bad=0
ok() { if eval "$2"; then :; else echo "FAILED: $1"; bad=1; fi; }
printf one >a/one.txt; printf two >"a/two words.txt"; printf x >a/sub/x; ln -s one.txt a/link; printf 'b1' >b/one.txt; chmod +x a/sub/x

out=$("$fs" conflicts "$HOME/b" "$HOME/a/one.txt" "$HOME/a/sub")
ok "conflicts names what is taken" '[ "$out" = one.txt ]'
out=$("$fs" copy "$HOME/b" keep "$HOME/a/one.txt" "$HOME/a/two words.txt" "$HOME/a/sub" "$HOME/a/link")
ok "copy, keep both" '[ "$(cat b/one.txt)" = b1 ] && [ "$(cat "b/one (2).txt")" = one ] && [ -f "b/two words.txt" ] && [ -x b/sub/x ] && [ "$(readlink b/link)" = one.txt ]'
ok "copy says what it made" 'grep -qxF "N $HOME/b/one (2).txt" <<<"$out" && grep -qx "D 4" <<<"$out"'
"$fs" copy "$HOME/b" skip "$HOME/a/one.txt" >/dev/null
ok "copy, skip" '[ "$(cat b/one.txt)" = b1 ] && [ ! -e "b/one (3).txt" ]'
"$fs" copy "$HOME/a" keep "$HOME/a/one.txt" >/dev/null
ok "a copy in the same folder gets a new name" '[ -f "a/one (2).txt" ] && [ -f a/one.txt ]'
out=$("$fs" copy "$HOME/a/sub" keep "$HOME/a"); code=$?
ok "a folder does not go into itself" '[ $code = 1 ] && [[ $out == "E a cannot go into itself."* ]] && [ ! -e a/sub/a ]'
out=$("$fs" move "$HOME/a/sub" keep "$HOME/a/sub")
ok "nor is it moved into itself" '[[ $out == E* ]] && [ -x a/sub/x ]'
"$fs" move "$HOME/a" keep "$HOME/a/one.txt" >/dev/null
ok "a move to the same place changes nothing" '[ "$(cat a/one.txt)" = one ] && [ ! -e "a/one (3).txt" ]'
"$fs" move "$HOME/b" keep "$HOME/a/one.txt" >/dev/null
ok "move, keep both" '[ ! -e a/one.txt ] && [ "$(cat "b/one (3).txt")" = one ] && [ "$(cat b/one.txt)" = b1 ]'
if [ -w /dev/shm ] && [ "$(stat -c %d /dev/shm)" != "$(stat -c %d "$HOME")" ]; then
    other=$(mktemp -d /dev/shm/buba.XXXX)
    "$fs" move "$other" keep "$HOME/a/two words.txt" "$HOME/a/sub" >/dev/null
    ok "move to another disk" '[ "$(cat "$other/two words.txt")" = two ] && [ -x "$other/sub/x" ] && [ ! -e "a/two words.txt" ] && [ ! -e a/sub ]'
    "$fs" drop "$HOME/a" keep "$other/sub" >/dev/null
    ok "dropped from another disk: a copy" '[ -f a/sub/x ] && [ -f "$other/sub/x" ]'
    head -c 60000000 /dev/zero >big; "$fs" copy "$other" keep "$HOME/big" >/dev/null & pid=$!; sleep .1; kill -TERM $pid 2>/dev/null; wait $pid; code=$?
    ok "a stopped copy leaves nothing half done" '[ $code = 0 ] && cmp -s big "$other/big" || [ ! -e "$other/big" ]'
    ok "and the original is still there" '[ "$(stat -c %s big)" = 60000000 ]'
    rm -rf "$other"
fi
"$fs" drop "$HOME/b" keep "$HOME/a/link" >/dev/null
ok "dropped on the same disk: a move" '[ -L "b/link (2)" ] && [ ! -L a/link ]'
out=$("$fs" copy "$HOME/nowhere" keep "$HOME/b/one.txt"); ok "a missing folder is an error" '[[ $out == E* ]]'
if [ "$(id -u)" -ne 0 ]; then chmod a-w a; out=$("$fs" copy "$HOME/a" keep "$HOME/b/one.txt"); ok "a read-only folder is an error" '[ "$out" = "E This place is read-only." ]'; chmod u+w a; fi

ok "new folder, free name" '[ "$("$fs" folder "$HOME/a" sub2 | head -n1)" = "N $HOME/a/sub2" ] && [ "$("$fs" folder "$HOME/a" sub2 | head -n1)" = "N $HOME/a/sub2 (2)" ]'
"$fs" rename "$HOME/b/one.txt" "ஒன்று -x.txt" >/dev/null; ok "rename" '[ "$(cat "b/ஒன்று -x.txt")" = b1 ]'
out=$("$fs" rename "$HOME/b/ஒன்று -x.txt" "one (2).txt"); ok "rename does not overwrite" '[[ $out == E* ]] && [ "$(cat "b/one (2).txt")" = one ]'
touch "b/[a]*?.txt" b/.secret; ok "search takes signs as they are" '[ "$("$fs" search "$HOME" "[a]*?" no | cut -f4)" = "$HOME/b/[a]*?.txt" ] && [ -z "$("$fs" search "$HOME" secret no)" ] && [ -n "$("$fs" search "$HOME" secret yes)" ]'

if command -v gio >/dev/null; then
    printf old >b/same.txt; mkdir c; printf new >c/same.txt
    "$fs" copy "$HOME/b" replace "$HOME/c/same.txt" >/dev/null
    ok "replace puts the old one into the bin" '[ "$(cat b/same.txt)" = new ] && [ "$(cat "$XDG_DATA_HOME/Trash/files/same.txt")" = old ]'
    mkdir -p "b/100% ok"; printf y >"b/100% ok/y y.txt"
    "$fs" trash "$HOME/b/100% ok/y y.txt" "$HOME/c" >/dev/null
    ok "bin lists them" '[ "$("$fs" bin | wc -l)" = 3 ] && [ ! -e c ]'
    "$fs" restore "y y.txt" >/dev/null
    ok "put back" '[ "$(cat "b/100% ok/y y.txt")" = y ] && [ "$("$fs" bin | wc -l)" = 2 ]'
    "$fs" restore same.txt >/dev/null
    ok "put back next to a newer one" '[ "$(cat "b/same (2).txt")" = old ] && [ "$(cat b/same.txt)" = new ]'
    mkdir -p "d/locked"; printf z >d/locked/z; chmod a-w d/locked; ln -s "$HOME/b" d/way-out; "$fs" trash "$HOME/d" >/dev/null
    "$fs" empty >/dev/null; ok "empty, and nothing behind a link" '[ -z "$("$fs" bin)" ] && [ -z "$(ls -A "$XDG_DATA_HOME/Trash/files")" ] && [ -f b/same.txt ]'
else echo "no gio here: the checks of the bin were skipped"; fi
[ $bad = 0 ] && echo "file work ok"
exit $bad
