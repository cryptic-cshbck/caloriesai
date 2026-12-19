#!/usr/bin/env bash
# ============================================================================
#  ИИ-Калории — сборка НЕПОДПИСАННОГО IPA для Sideloadly (macOS + Xcode 16+)
#
#  Использование:
#      bash scripts/build_ipa.sh
#
#  Результат:
#      build/AIKalorii-unsigned.ipa
#
#  Скрипт отключает подпись (CODE_SIGNING_ALLOWED=NO), поэтому не требует
#  Apple ID, сертификатов, provisioning-профилей и платного аккаунта.
#  Подпись выполнит Sideloadly при установке на iPhone (бесплатный Apple ID).
# ============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROJECT="AIKalorii.xcodeproj"
SCHEME="AIKalorii"
APP_NAME="AIKalorii"
DISPLAY_NAME="ИИ-Калории"
BUILD_DIR="$ROOT/build"
DERIVED_DATA="$BUILD_DIR/DerivedData"
ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"
STAGING_DIR="$BUILD_DIR/ipa-staging"
IPA_PATH="$BUILD_DIR/$APP_NAME-unsigned.ipa"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$1"; }
fail() { printf '\n\033[1;31mОшибка: %s\033[0m\n' "$1" >&2; exit 1; }

step "Проверка окружения"
command -v xcodebuild >/dev/null 2>&1 || fail "xcodebuild не найден. Запустите скрипт на macOS с установленным Xcode 16+."
command -v zip >/dev/null 2>&1 || fail "Утилита zip не найдена."
xcodebuild -version || fail "Не удалось запустить xcodebuild. Убедитесь, что Xcode установлен и лицензия принята (sudo xcodebuild -license accept)."

# Если проект отсутствует (например, его удалили), пробуем собрать через XcodeGen.
if [ ! -d "$PROJECT" ]; then
  step "Проект $PROJECT не найден — генерирую через XcodeGen"
  if command -v xcodegen >/dev/null 2>&1; then
    xcodegen generate
  else
    fail "Нет $PROJECT и не установлен xcodegen. Установите: brew install xcodegen, либо восстановите AIKalorii.xcodeproj из репозитория."
  fi
fi

step "Очистка предыдущей сборки"
rm -rf "$ARCHIVE_PATH" "$STAGING_DIR" "$IPA_PATH"
mkdir -p "$BUILD_DIR"

step "Сборка архива без подписи (Release, generic iOS device)"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" \
  DEVELOPMENT_TEAM="" \
  PROVISIONING_PROFILE_SPECIFIER="" \
  archive

APP_PATH="$ARCHIVE_PATH/Products/Applications/$APP_NAME.app"
[ -d "$APP_PATH" ] || fail "Не найден собранный .app: $APP_PATH"

step "Упаковка Payload/$APP_NAME.app в IPA"
mkdir -p "$STAGING_DIR/Payload"
cp -R "$APP_PATH" "$STAGING_DIR/Payload/"
# На всякий случай убираем остатки подписи, если они появились.
rm -rf "$STAGING_DIR/Payload/$APP_NAME.app/_CodeSignature"
rm -rf "$STAGING_DIR/Payload/$APP_NAME.app/embedded.mobileprovision"

(
  cd "$STAGING_DIR"
  zip -qry "$IPA_PATH" Payload
)

# Проверки результата
[ -f "$IPA_PATH" ] || fail "IPA не создан."
# grep без -q дочитывает список до конца — это важно при включённом pipefail.
if unzip -l "$IPA_PATH" | grep -F "Payload/$APP_NAME.app/$APP_NAME" >/dev/null; then
  :
else
  fail "В IPA не найден исполняемый файл приложения."
fi

step "Готово"
echo "Приложение:     $DISPLAY_NAME"
echo "Bundle ID:      com.local.aicalories"
echo "Неподписанный IPA: $IPA_PATH"
echo
echo "Дальше:"
echo "  1. Перенесите $APP_NAME-unsigned.ipa на компьютер с Sideloadly (Windows/macOS)."
echo "  2. Откройте Sideloadly, подключите iPhone по кабелю, перетащите IPA в окно."
echo "  3. Введите свой бесплатный Apple ID (Apple ID / iCloud email) и нажмите Start."
echo "  4. На iPhone при первом запуске: Настройки → Основные → VPN и управление устройством →"
echo "     доверьтесь своему сертификату разработчика."
echo "  5. Откройте «ИИ-Калории» → шестерёнка «Настройки» → введите API Key, Base URL и модель"
echo "     (или сразу нажмите «Сфоткать еду» / «Описать текстом» → «Тест без API»)."
echo
echo "Напоминание: бесплатная подпись действует 7 дней, после чего приложение нужно переподписать в Sideloadly."
