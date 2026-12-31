XKeen от [jameszeroX](https://github.com/jameszeroX/XKeen) с выбором ядра на месте Mihomo.

- `xkeen -um concord` ставит [Concord](https://github.com/flint-proxy/concord): та же конфигурация, меньше памяти, только arm64.
- `xkeen -um flint` ставит [Mihomo Flint](https://github.com/flint-proxy/mihomo): Mihomo с отпечатками свежих браузеров, arm64 и MIPS.
- `xkeen -um mihomo` возвращает обычный Mihomo.
- Если обновлённое ядро не запустилось, на место возвращается прежнее.

Установка поверх имеющегося XKeen, настройки сохраняются:

```bash
opkg update && opkg install curl tar && cd /tmp
sh -c "$(curl -sSL https://raw.githubusercontent.com/flint-proxy/XKeen/flint/install.sh)" -- --stable
```

Проверено на стенде с Entware и ядром Linux 6.6 во всех режимах (TProxy, Redirect, Hybrid). На настоящем Keenetic эта сборка ещё обкатывается.
