# Beslissingen

- `publish.sh` herhaalt de Apple Development-check van `build_app.sh`: laten staan, zodat publish faalt vóór de testrun in plaats van erna. (2026-11-24)
- Test-seams in de kern (`clone:`, `trasher:`, `hasTrash:`, `identify:`, `interval:`, `timeZone:`, `ditto:`, `completer:`, `umask:`, `defaults:`/`center:`) hebben alleen tests als niet-standaard aanroeper: bewust, ze maken de kern testbaar. (2026-11-24)
- `SettingsStore.removeFavorite` houdt de guard `favoritePaths.contains(path)`: voorkomt een loze schrijfactie en notificatie bij lege defaults. (2026-11-24)
