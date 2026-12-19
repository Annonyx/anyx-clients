# Anyx Clients — OTA & Releases

Официальный репозиторий релизов и OTA-канала обновлений для клиентов **Anyx VPN**:
- **Android** (`Anyx` — APK: `arm64-v8a`, `armeabi-v7a`, `x86_64`, `universal`)
- **Windows x64** (`Anyx Desktop` — NSIS-установщик `.exe`)

## Каналы OTA

| Канал | Манифест (GitHub Raw) | Резервное зеркало (РФ) |
|---|---|---|
| **Beta** (`v*-beta.*`) | `https://raw.githubusercontent.com/Annonyx/anyx-clients/main/ota/beta.json` | `https://web.anyx.win/ota/beta.json` |
| **Stable** (`vX.Y.Z`) | `https://raw.githubusercontent.com/Annonyx/anyx-clients/main/ota/stable.json` | `https://web.anyx.win/ota/stable.json` |

Оба клиента (Android и Windows) автоматически:
1. Запрашивают манифест активного канала (`beta` / `stable`) с автоматическим откатом на зеркало `web.anyx.win/ota/` и GitHub Releases API.
2. Сравнивают версию по SemVer (`0.11.1-beta.1 < 0.11.1-beta.2 < 0.11.1`).
3. Скачивают сборку под нужную платформу/ABI (на Android выбирается точный ABI устройства) и проверяют контрольную сумму `SHA-256` (Windows) и подпись/packageId `win.anyx.vpn` (Android).

## Публикация нового релиза

1. Соберите `.exe` (AnyxDesktop) и `.apk` (Anyx Android).
2. Запустите локальный скрипт подготовки релиза:
   ```powershell
   .\scripts\publish-release.ps1 -Tag v0.11.1-beta.1 -Channel beta
   ```
3. Отправьте `main` и тег в GitHub:
   ```powershell
   git push -u origin main
   git push origin v0.11.1-beta.1
   ```
4. Загрузите файлы из `release-assets/v0.11.1-beta.1/` в GitHub Release с тегом `v0.11.1-beta.1` (отметив **Pre-release** для beta) и при необходимости скопируйте `ota/` + файлы релиза на зеркало `https://web.anyx.win/ota/`.
