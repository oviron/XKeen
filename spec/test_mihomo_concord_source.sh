#!/bin/sh
# Concord как сборка ядра, которое устанавливается под именем mihomo (xkeen -um concord)
pass=0
fail=0
check() {
    if [ "$2" = "$3" ]; then printf 'OK   %s\n' "$1"; pass=$((pass + 1));
    else printf 'FAIL %s: expected [%s], got [%s]\n' "$1" "$3" "$2"; fail=$((fail + 1)); fi
}
repo=${REPO:-/repo}
src="$repo/scripts/_xkeen"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM

install_dir="$work/sbin"
tmp_ram="$work/ram"
mtmp_dir="$work/mihomo.tmp"
mihomo_conf_dir="$work/etc"
mkdir -p "$install_dir" "$tmp_ram" "$mihomo_conf_dir"
. "$src/01_info/01_info_variable.sh" >/dev/null 2>&1
install_dir="$work/sbin"; tmp_ram="$work/ram"; mtmp_dir="$work/mihomo.tmp"; mihomo_conf_dir="$work/etc"
red=; green=; yellow=; reset=
. "$src/01_info/04_info_mihomo.sh"
. "$src/02_install/02_install_mihomo.sh"
. "$src/04_tools/07_tools_downloaders/01_downloaders_mihomo.sh"
eval "$(sed -n '/^_release_cache_path() {/,/^}/p;/^fetch_release_tags() {/,/^}/p' "$src/04_tools/07_tools_downloaders/00_fetch_with_mirrors.sh")"
eval "$(sed -n '/^is_version_arg() {/,/^}/p;/^is_mihomo_version_arg() {/,/^}/p' "$repo/scripts/xkeen")"
eval "$(sed -n '/^core_conf_test() {/,/^}/p' "$src/02_install/08_install_configs/01_configs_install.sh")"
set_core_title() { core_title=Mihomo; }

core() { # $1 — вывод -v, $2 — код -t; дополнен до размера настоящего ядра
    printf '#!/bin/sh\ncase "$1" in\n-v) echo "%s";;\n-t) echo "conf says $CLASH_HOME_DIR"; exit %s;;\nesac\nexit 0\n' "$1" "$2"
    head -c 1100000 /dev/zero | tr '\0' '#'
}
put() { core "$1" "$2" > "$install_dir/mihomo"; chmod +x "$install_dir/mihomo"; }
concord='Mihomo-compatible Concord v0.1.1-flint.4 linux aarch64'
mihomo='Mihomo Meta v1.19.36 linux arm64 with go1.26 now'

# Какая сборка стоит и как она называется
printf '#!/bin/sh\necho 4.50.1\n' > "$install_dir/yq"; chmod +x "$install_dir/yq"
put "$concord" 0; info_mihomo
check 'Concord is told from its version line' "$(get_mihomo_build) $mihomo_title $mihomo_current_version" 'concord Concord 0.1.1-flint.4'
put 'Mihomo Meta v1.19.36-flint.1 linux arm64 with go1.26 now' 0; info_mihomo
check 'our build of Mihomo is told apart' "$(get_mihomo_build) $mihomo_title $mihomo_current_version" 'flint Mihomo Flint 1.19.36-flint.1'
set_mihomo_source
check 'and is updated from its own releases' "$mihomo_source $mihomo_src_api" "flint $flint_api_url"
put "$mihomo" 0; info_mihomo
check 'Mihomo stays Mihomo' "$(get_mihomo_build) $mihomo_title $mihomo_current_version" 'mihomo Mihomo 1.19.36'

# Источник: явный или прежний
set_mihomo_source
check 'without an argument the installed build is updated' "$mihomo_source" mihomo
put "$concord" 0; set_mihomo_source
check 'an installed Concord is updated from its own releases' "$mihomo_source $mihomo_src_api" "concord $concord_api_url"
set_mihomo_source mihomo
check 'an explicit source wins over the installed build' "$mihomo_source $mihomo_src_gz" "mihomo $mihomo_gz_url"

# Имена архивов
softfloat=false
for case in 'mihomo arm64-v8a mihomo-linux-arm64-v1.gz' 'mihomo mips32le mihomo-linux-mipsle-hardfloat-v1.gz' \
            'mihomo mips32 mihomo-linux-mips-hardfloat-v1.gz' 'concord arm64-v8a concord-linux-arm64-4k-v1.gz' \
            'flint arm64-v8a mihomo-linux-arm64-v1.gz' 'flint mips32le mihomo-linux-mipsle-hardfloat-v1.gz' \
            'concord mips32le ' 'concord mips32 '; do
    set -- $case
    set_mihomo_source "$1"; architecture=$2
    check "archive of $1 for $2" "$(get_mihomo_archive_name v1)" "$3"
done
softfloat=true; architecture=mips32le; set_mihomo_source mihomo
check 'soft-float MIPS keeps its archive' "$(get_mihomo_archive_name v1)" mihomo-linux-mipsle-softfloat-v1.gz
set_mihomo_source concord
download_mihomo > "$work/out" 2>&1; rc=$?
check 'Concord is refused on MIPS before any request' "$rc $(grep -c arm64 "$work/out")" '1 1'

# Версии в аргументе
set_mihomo_source concord
for v in v0.1.1-flint.4:0 0.1.1-flint.12:0 v0.1.1:1 v0.1.1-rc.1:1 -flint.1:1; do
    is_mihomo_version_arg "${v%:*}"; check "Concord version ${v%:*}" "$?" "${v##*:}"
done
set_mihomo_source flint
is_mihomo_version_arg v1.19.36-flint.1; check 'Mihomo Flint version' "$?" 0
set_mihomo_source mihomo
is_mihomo_version_arg v1.19.36; check 'Mihomo version' "$?" 0
is_mihomo_version_arg v0.1.1-flint.4; check 'Mihomo does not take a Concord version' "$?" 1

# Список релизов: только теги и релизы с программой для Linux
curl_with_timeout() { cat "$work/releases"; }
cat > "$work/releases" <<'J'
[{"tag_name":"v0.1.1-flint.4","assets":[{"name":"SHA256SUMS"},{"name":"concord-linux-arm64-4k-v0.1.1-flint.4.gz"}]},
 {"tag_name":"v0.1.1-flint.3","assets":[{"name":"libconcord-android-v0.1.1-flint.3.aar"}]},
 {"tag_name":"v0.1.1-oviron.5","assets":[{"name":"concord-linux-x"}]},
 {"tag_name":"v1.19.36","assets":[]}, {"tag_name":"Prerelease-Alpha","assets":[]}]
J
set_mihomo_source concord
fetch_release_tags "$mihomo_src_api" "$mihomo_src_jsd" 10 "$mihomo_src_tags" "$mihomo_src_asset" >/dev/null
check 'only releases that hold the executable are offered' "$RELEASE_TAGS" v0.1.1-flint.4
set_mihomo_source mihomo
fetch_release_tags "$mihomo_src_api" "$mihomo_src_jsd" 10 "$mihomo_src_tags" "$mihomo_src_asset" >/dev/null
check 'the list of Mihomo is as before' "$RELEASE_TAGS" v1.19.36

# Установка: другая сборка обязана принять действующую конфигурацию
od() { echo 7f454c46; }; hexdump() { echo 7f454c46; }
archive() { core "$1" "$2" | gzip -c > "$tmp_ram/mihomo.gz"; }
echo 'mixed-port: 1' > "$mihomo_conf_dir/config.yaml"
put "$mihomo" 0; mihomo_build_before=mihomo; set_mihomo_source concord
archive "$concord" 1; install_mihomo > "$work/out" 2>&1; rc=$?
check 'a build that refuses the config is not installed' "$rc $(get_mihomo_build)" '1 mihomo'
check 'and says what it did not like' "$(grep -c "conf says $mihomo_conf_dir" "$work/out")" 1
check 'and names the core that is back' "$(grep -c 'предыдущий бинарник Mihomo' "$work/out")" 1
check 'and leaves no backup behind' "$([ -e "$install_dir/mihomo_bak" ] && echo yes || echo no)" no
archive "$concord" 0; install_mihomo > "$work/out" 2>&1; rc=$?
check 'a build that takes the config is installed' "$rc $(get_mihomo_build)" '0 concord'
mihomo_build_before=concord; set_mihomo_source mihomo
archive "$mihomo" 1; install_mihomo > "$work/out" 2>&1
check 'the way back names Concord when the config stops it' "$(get_mihomo_build) $(grep -c 'предыдущий бинарник Concord' "$work/out")" 'concord 1'
core_keep_backup=true; set_mihomo_source concord
archive "$concord" 0; install_mihomo > "$work/out" 2>&1
check 'the old core is kept until the new one has started' "$([ -e "$install_dir/mihomo_bak" ] && echo yes || echo no)" yes
core_keep_backup=
archive "$concord" 1; install_mihomo > "$work/out" 2>&1; rc=$?
check 'an update of the same build does not depend on the config' "$rc $(get_mihomo_build)" '0 concord'

printf '\n=== passed: %s, failed: %s ===\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
