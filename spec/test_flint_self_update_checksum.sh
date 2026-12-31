#!/bin/sh
# Архив релиза сверяется с SHA-256, даже когда обычный и dev-адрес совпадают
# (так собираются релизы форка); у сырого файла dev-канала сверять нечего.
set -u

root=${ROOT:-.}
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT INT TERM
green=''; red=''; yellow=''; reset=''
tmp_ram="$work/ram"
retries_download=1
. "$root/scripts/_xkeen/04_tools/07_tools_downloaders/02_downloaders_xkeen.sh"
fetch_with_mirrors() { : > "$2"; }
verify_github_sha256() { return "$VERIFY_RC"; }

fail=0
check() {
    if [ "$2" = "$3" ]; then printf 'OK   %s\n' "$1"; else printf 'FAIL %s: [%s], want [%s]\n' "$1" "$2" "$3"; fail=1; fi
}
try() { ( xkeen_tar_url="$1"; xkeen_dev_url="$1"; download_xkeen >/dev/null 2>&1 ); echo $?; }

release=https://github.com/o/r/releases/latest/download/xkeen.tar.gz
raw=https://raw.githubusercontent.com/o/r/main/test/xkeen.tar.gz
VERIFY_RC=1
check 'a release archive with a wrong checksum is refused' "$(try "$release")" 1
check 'the raw dev archive has no checksum to check' "$(try "$raw")" 0
VERIFY_RC=0
check 'a release archive with its checksum is taken' "$(try "$release")" 0
exit "$fail"
