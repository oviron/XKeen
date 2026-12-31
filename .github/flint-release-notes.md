XKeen от [jameszeroX](https://github.com/jameszeroX/XKeen) с выбором ядра на месте Mihomo.

- `xkeen -um concord` ставит [Concord](https://github.com/flint-proxy/concord): та же конфигурация, меньше памяти, только arm64.
- `xkeen -um flint` ставит [Mihomo Flint](https://github.com/flint-proxy/mihomo): Mihomo с отпечатками свежих браузеров, arm64 и MIPS.
- `xkeen -um mihomo` возвращает обычный Mihomo.
- Если обновлённое ядро не запустилось, на место возвращается прежнее.

Новое в этой сборке, всё из свежего XKeen:

- Остановка и перезапуск убирают свои правила firewall и на роутерах, где нет библиотеки ndmmark.
- `fakeip_redirect` в `xkeen.json` направляет в прокси адреса fake-ip (`198.18.0.0/15`), по умолчанию выключено.
- `hooks` в `xkeen.json` запускает свои скрипты при старте, остановке и сбое ([описание](https://github.com/flint-proxy/XKeen/blob/flint/docs/hooks.md)).
- Набор GeoIP больше не заменяется пустым, если загруженный файл оказался без адресов.

Установка поверх имеющегося XKeen, настройки сохраняются:

```bash
opkg update && opkg install curl tar && cd /tmp
sh -c "$(curl -sSL https://raw.githubusercontent.com/flint-proxy/XKeen/flint/install.sh)" -- --stable
```

Проверено на стенде с Entware и ядром Linux 6.6 во всех режимах (TProxy, Redirect, Hybrid). На настоящем Keenetic эта сборка ещё обкатывается.
