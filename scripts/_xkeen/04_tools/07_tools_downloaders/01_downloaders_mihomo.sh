# Источник ядра, которое устанавливается под именем mihomo: mihomo, flint или concord.
# Без аргумента остаётся сборка, которая уже установлена.
set_mihomo_source() {
    mihomo_source="${1:-$(get_mihomo_build)}"
    case "$mihomo_source" in
        concord)
            mihomo_src_title="Concord"
            mihomo_src_api="$concord_api_url"
            mihomo_src_jsd="$concord_jsd_url"
            mihomo_src_gz="$concord_gz_url"
            mihomo_src_tags='^v?[0-9]+(\.[0-9]+){2}-flint\.[0-9]+$'
            mihomo_src_asset="concord-linux-"
            mihomo_src_example="v0.1.1-flint.4"
        ;;
        flint)
            mihomo_src_title="Mihomo Flint"
            mihomo_src_api="$flint_api_url"
            mihomo_src_jsd="$flint_jsd_url"
            mihomo_src_gz="$flint_gz_url"
            mihomo_src_tags='^v?[0-9]+(\.[0-9]+){2}-flint\.[0-9]+$'
            mihomo_src_asset="mihomo-linux-mips"
            mihomo_src_example="v1.19.36-flint.1"
        ;;
        *)
            mihomo_source="mihomo"
            mihomo_src_title="Mihomo"
            mihomo_src_api="$mihomo_api_url"
            mihomo_src_jsd="$mihomo_jsd_url"
            mihomo_src_gz="$mihomo_gz_url"
            mihomo_src_tags=""
            mihomo_src_asset=""
            mihomo_src_example="v1.19.26"
        ;;
    esac
}

# Имя архива ядра для архитектуры роутера. Пусто, если сборки под неё нет.
get_mihomo_archive_name() {
    case "$mihomo_source:$architecture" in
        concord:arm64-v8a) echo "concord-linux-arm64-4k-$1.gz" ;;
        concord:*) ;;
        *:arm64-v8a) echo "mihomo-linux-arm64-$1.gz" ;;
        *:mips32le)
            if [ "$softfloat" = "true" ]; then
                echo "mihomo-linux-mipsle-softfloat-$1.gz"
            else
                echo "mihomo-linux-mipsle-hardfloat-$1.gz"
            fi
        ;;
        *:mips32) echo "mihomo-linux-mips-hardfloat-$1.gz" ;;
    esac
}

# Загрузка Mihomo
download_mihomo() {
    USE_JSDELIVR=""
    [ -n "$mihomo_source" ] || set_mihomo_source
    if [ "$mihomo_source" = "concord" ] && [ -z "$(get_mihomo_archive_name v)" ]; then
        printf "\n  ${red}Ошибка${reset}: Concord собирается только для роутеров с процессором ${yellow}arm64${reset}. Используйте Mihomo\n"
        return 1
    fi
    printf "\n  ${green}Запрос информации${reset} о релизах ${yellow}%s${reset}\n" "$mihomo_src_title"
    fetch_release_tags "$mihomo_src_api" "$mihomo_src_jsd" "10" "$mihomo_src_tags" "$mihomo_src_asset"
    # Кэш списка релизов (см. fetch_release_tags/_release_cache_path в
    # 00_fetch_with_mirrors.sh) - удаляется на каждом пути выхода отсюда.
    _dlm_cache=$(_release_cache_path "$mihomo_src_api") || _dlm_cache=""

    while true; do
        if [ "$autoinstall_mode" = "true" ]; then
            # --- Автоустановка (xkeen -um auto | -um vX.Y.Z | -i auto [mihomo=vX.Y.Z]) ---
            if [ -n "$auto_mihomo_version" ]; then
                # Конкретная версия, заданная пользователем (как при ручном вводе: всегда с префиксом v)
                version_selected="$auto_mihomo_version"
                printf "  ${green}Автоустановка${reset}: выбрана указанная версия ${yellow}%s${reset}\n" "$version_selected"
            else
                version_selected=$(echo "$RELEASE_TAGS" | head -1)
                if [ -z "$version_selected" ]; then
                    printf "  ${red}Ошибка${reset}: Не удалось определить последнюю версию %s\n" "$mihomo_src_title"
                    [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                    return 1
                fi
                [ "$USE_JSDELIVR" = "true" ] && version_selected="v$version_selected"
                printf "  ${green}Автоустановка${reset}: выбрана последняя версия ${yellow}%s${reset}\n" "$version_selected"
            fi
        else
            # --- Интерактивная установка ---
            echo
            echo "$RELEASE_TAGS" | awk '{printf "    %2d. %s\n", NR, $0}'
            echo
            echo "     9. Ручной ввод версии"
            echo
            echo "     0. Пропустить загрузку $mihomo_src_title"

            printf "\n  Введите порядковый номер релиза (0 - пропустить, 9 - ручной ввод): "
            read -r choice || {
                bypass_mihomo="true"
                [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                printf "  Загрузка Mihomo пропущена: ввод закрыт\n"
                return 0
            }

            case "$choice" in
                [0-9]) ;;
                *) 
                    printf "  ${red}Некорректный${reset} ввод. Пожалуйста, введите число\n"
                    sleep 1
                    continue
                    ;;
            esac

            if [ "$choice" = "0" ]; then
                bypass_mihomo="true"
                [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                printf "  Загрузка Mihomo ${yellow}пропущена${reset}\n"
                return 0
            fi

            if [ "$choice" = "9" ]; then
                printf "  Введите версию %s для загрузки (например: %s): " "$mihomo_src_title" "$mihomo_src_example"
                read -r version_selected || {
                    bypass_mihomo="true"
                    [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                    printf "  Загрузка Mihomo пропущена: ввод закрыт\n"
                    return 0
                }
                if [ -z "$version_selected" ]; then
                    printf "  ${red}Ошибка${reset}: Версия не может быть пустой\n"
                    sleep 1
                    continue
                fi
                version_selected=$(echo "$version_selected" | sed 's/^v//')
                version_selected="v$version_selected"
            else
                version_selected=$(echo "$RELEASE_TAGS" | awk -v line="$choice" 'NR == line {print $0; exit}')
                if [ -z "$version_selected" ]; then
                    printf "  Выбранный номер ${red}вне диапазона.${reset} Пожалуйста, попробуйте снова\n"
                    sleep 1
                    continue
                fi
                [ "$USE_JSDELIVR" = "true" ] && version_selected="v$version_selected"
            fi
        fi

        VERSION_ARG="$version_selected"
        URL_BASE="${mihomo_src_gz}/$VERSION_ARG"
        yq_download_base_url="$(get_yq_dist_url)"

        download_url="$(get_mihomo_archive_name "$VERSION_ARG")"
        [ -n "$download_url" ] && download_url="$URL_BASE/$download_url"
        case "$architecture" in
            "arm64-v8a") download_yq="$yq_download_base_url/yq_linux_arm64" ;;
            "mips32le")  download_yq="$yq_download_base_url/yq_linux_mipsle" ;;
            "mips32")    download_yq="$yq_download_base_url/yq_linux_mips" ;;
            *)           download_yq="" ;;
        esac

        if [ -z "$download_url" ] || [ -z "$download_yq" ]; then
            printf "  ${red}Ошибка${reset}: Не удалось получить URL для загрузки %s\n" "$mihomo_src_title"
            [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
            exit 1
        fi

        filename=$(basename "$download_url")
        extension="${filename##*.}"
        mkdir -p "$tmp_ram"
        yq_available="false"

        if ! _network_probe "$download_url" "$mihomo_src_title $version_selected"; then
            [ "$autoinstall_mode" = "true" ] && { [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"; return 1; }
            continue
        fi

        local max_attempts=1
        if [ -n "$retries_download" ] && [ "$retries_download" -gt 1 ] 2>/dev/null; then
            max_attempts=$retries_download
        fi
        local delay=${retry_delay_download:-2}

        if "$install_dir/yq" --version >/dev/null 2>&1; then
            yq_available="true"
            printf "  ${yellow}Используется${reset} установленный парсер конфигурационных файлов Mihomo - Yq\n"
        else
            if _network_probe "$download_yq" "актуальной версии Yq"; then
                printf "  ${yellow}Выполняется загрузка${reset} парсера конфигурационных файлов Mihomo - Yq\n"
                yq_tmp_file="$tmp_ram/yq.$$"
                if _network_download "$download_yq" "$yq_tmp_file" "Yq" "$max_attempts" "$delay"; then
                    if ! verify_github_sha256 "$yq_tmp_file" "$download_yq" "$(get_yq_api_url)"; then
                        rm -f "$yq_tmp_file"
                        [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                        return 1
                    fi
                    if ! _publish_yq_candidate "$yq_tmp_file"; then
                        rm -f "$yq_tmp_file"
                        [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
                        return 1
                    fi
                    rm -f "$yq_tmp_file"
                    yq_available="true"
                    printf "  Yq ${green}успешно загружен${reset}\n"
                fi
            fi
        fi

        if [ "$yq_available" != "true" ]; then
            printf "  ${red}Ошибка${reset}: Для работы Mihomo требуется Yq. Установка прервана\n"
            [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
            return 1
        fi

        printf "  ${yellow}Выполняется загрузка${reset} %s %s\n" "$mihomo_src_title" "$version_selected"

        if ! _network_download "$download_url" "$tmp_ram/mihomo.$extension" "$mihomo_src_title" "$max_attempts" "$delay" 1048576; then
            [ "$autoinstall_mode" = "true" ] && { [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"; return 1; }
            continue
        fi
        if ! verify_github_sha256 "$tmp_ram/mihomo.$extension" "$download_url" "${mihomo_src_api}/tags/$VERSION_ARG"; then
            rm -f "$tmp_ram/mihomo.$extension"
            [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"
            [ "$autoinstall_mode" = "true" ] && return 1
            continue
        fi
        [ -n "$_dlm_cache" ] && rm -f "$_dlm_cache"

        printf "  %s ${green}успешно загружен${reset}\n" "$mihomo_src_title"
        return 0
    done
}

# Публикация Yq через staging в install_dir: /tmp и /opt могут быть разными ФС.
# Проверка запуска и финальный mv выполняются на целевой ФС, поэтому старый
# бинарник остаётся на месте до успешной атомарной замены.
_publish_yq_candidate() {
    local yq_candidate="$1"
    local yq_stage_file="$install_dir/.yq.$$"

    if ! cp "$yq_candidate" "$yq_stage_file"; then
        rm -f "$yq_stage_file"
        printf "  ${red}Ошибка${reset}: Не удалось подготовить Yq в директории установки\n"
        return 1
    fi
    if ! chmod +x "$yq_stage_file"; then
        rm -f "$yq_stage_file"
        printf "  ${red}Ошибка${reset}: Не удалось сделать Yq исполняемым\n"
        return 1
    fi
    if ! "$yq_stage_file" --version >/dev/null 2>&1; then
        rm -f "$yq_stage_file"
        printf "  ${red}Ошибка${reset}: Загруженный Yq не запускается на этой системе\n"
        return 1
    fi
    if ! mv -f "$yq_stage_file" "$install_dir/yq"; then
        rm -f "$yq_stage_file"
        printf "  ${red}Ошибка${reset}: Не удалось опубликовать Yq\n"
        return 1
    fi
    return 0
}

# Загрузка и обновление Yq
download_yq() {
    local yq_base_url
    yq_base_url="$(get_yq_dist_url)"
    local download_url=""
    local yq_max_attempts=1
    local yq_delay=2

    if [ -n "$retries_download" ] && [ "$retries_download" -gt 1 ] 2>/dev/null; then
        yq_max_attempts=$retries_download
    fi
    yq_delay=${retry_delay_download:-2}

    case "$architecture" in
        "arm64-v8a") download_url="$yq_base_url/yq_linux_arm64" ;;
        "mips32le")  download_url="$yq_base_url/yq_linux_mipsle" ;;
        "mips32")    download_url="$yq_base_url/yq_linux_mips" ;;
        *)
            printf "  ${red}Ошибка${reset}: Архитектура %s не поддерживается для Yq\n" "$architecture"
            return 1
            ;;
    esac

    if ! _network_probe "$download_url" "Yq"; then
        return 1
    fi

    mkdir -p "$tmp_ram"
    local yq_tmp_file="$tmp_ram/yq.$$"

    if _network_download "$download_url" "$yq_tmp_file" "Yq" "$yq_max_attempts" "$yq_delay"; then
        if ! verify_github_sha256 "$yq_tmp_file" "$download_url" "$(get_yq_api_url)"; then
            rm -f "$yq_tmp_file"
            return 1
        fi
        if ! _publish_yq_candidate "$yq_tmp_file"; then
            rm -f "$yq_tmp_file"
            return 1
        fi
        rm -f "$yq_tmp_file"
        printf "  Yq ${green}успешно загружен${reset}\n"
        return 0
    else
        rm -f "$yq_tmp_file"
        return 1
    fi
}
