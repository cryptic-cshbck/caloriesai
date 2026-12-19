# ИИ-Калории — iOS-трекер калорий на SwiftUI

Локальный дневник питания с распознаванием еды через любой OpenAI-совместимый Vision API.
Приложение спроектировано под **бесплатную подпись и Sideloadly**: один таргет, никаких
entitlements, iCloud, push-уведомлений, виджетов и расширений. Всё хранится на устройстве.

- **Язык интерфейса:** русский (`ru`), числа и даты — в локали `ru_RU`.
- **Минимальная версия:** iOS 17.0+.
- **Bundle ID:** `com.local.aicalories` (замените на свой уникальный, если Sideloadly попросит).
- **Дизайн:** тёмная «liquid glass» тема **Liquid Dusk** (палитра из `AetherGlass` в корне рабочей папки).
- **API-ключ не вшит в код:** вводится в приложении в разделе «Настройки» → «ИИ».

---

## Возможности

### Экран «Сегодня»
- Кольцо калорий за день: съедено / цель / осталось (при перерасходе — «Перебор»).
- Карточки БЖУ: белки, жиры, углеводы — граммы и прогресс к цели.
- Переключатель дат: стрелки по дням, быстрые кнопки **«Вчера / Сегодня / Завтра»** и возврат к «Сегодня».
- Список приёмов пищи за день: название, время, ккал, БЖУ, источник; **свайп влево — удалить**, **тап — редактировать**.
- Две заметные кнопки внизу: **«Сфоткать еду»** и **«Описать текстом»**.

### Добавление через ИИ (лист)
- Фото из галереи (`PhotosPicker`) или съёмка на камеру (`UIImagePickerController`).
- Текстовое поле с примером: *«2 жареных яйца, тост с авокадо и латте без сахара»* + быстрые подсказки.
- Можно отправить только фото, только текст или всё вместе.
- Перед отправкой фото сжимается: **JPEG, большая сторона ≤ 1024 px, качество 0.7** (`ImageCompressor`).
- Запрос к `POST {Base URL}/chat/completions` с системным промптом на русском, требующим строгий JSON:
  `dish_name`, `calories`, `protein_g`, `carbs_g`, `fat_g`, `confidence` (`низкая`/`средняя`/`высокая`), `assumptions`.
- Парсер устойчив к markdown-обёртке ```` ```json ```` , тексту вокруг JSON, числам-строкам и запятой в дробях.
- **Экран проверки перед сохранением:** можно вручную поправить название, калории, БЖУ, дату и время.
- **Демо-режим «Тест без API»** (`MockNutritionAnalyzer`): работает сразу после установки, без ключа и интернета.

### Настройки (лист)
- Цели на день: калории и БЖУ.
- ИИ: **API Base URL** (по умолчанию `https://api.openai.com/v1`), **название модели** (по умолчанию `gpt-4o-mini`), **API Key** (`SecureField` с кнопкой показа).
- Кнопка **«Проверить подключение»** — запрос `GET {Base URL}/models` с текущими (ещё не сохранёнными) значениями полей.
- Примечания о приватности и разрешениях (камера, галерея, локальное хранение, Keychain).

---

## Структура проекта

```
AIKalorii/
├── AIKalorii.xcodeproj/            # Готовый проект Xcode 16+ (synchronized folders)
├── project.yml                     # Альтернатива: генерация через XcodeGen
├── Config/
│   └── Info.plist                  # Русские NSCameraUsageDescription / NSPhotoLibraryUsageDescription
├── scripts/
│   └── build_ipa.sh                # Сборка неподписанного IPA для Sideloadly
├── .github/workflows/
│   └── build-ipa.yml               # Сборка IPA в облаке macOS (если нет Mac)
└── AIKalorii/
    ├── App/AIKaloriiApp.swift      # @main, ModelContainer, русская локаль
    ├── Models/
    │   ├── MealEntry.swift         # @Model SwiftData + MealSource
    │   ├── NutritionAnalysis.swift # Ответ ИИ, Confidence, гибкий Decodable
    │   ├── DraftMeal.swift         # Черновик для проверки/редактирования, DayTotals
    │   ├── DailyGoals.swift        # Цели по калориям и БЖУ
    │   └── AIConfiguration.swift   # Base URL, модель, ключ; сборка URL и валидация
    ├── Services/
    │   ├── NutritionAnalyzer.swift          # Протокол, AnalysisInput, ошибки
    │   ├── OpenAINutritionAnalyzer.swift    # /chat/completions, /models, системный промпт
    │   ├── MockNutritionAnalyzer.swift      # Демо-режим «Тест без API»
    │   ├── NutritionAnalysisParser.swift    # Извлечение и разбор JSON из ответа модели
    │   ├── ImageCompressor.swift            # JPEG ≤1024 px, качество 0.7
    │   ├── KeychainStore.swift              # API Key в Keychain (без entitlements)
    │   ├── Stores.swift                     # GoalsStore и AISettingsStore (UserDefaults + Keychain)
    │   └── RussianFormat.swift              # ru_RU: даты, числа, разбор ввода
    ├── ViewModels/
    │   ├── AppSettings.swift                # Общее состояние настроек (@Observable)
    │   ├── TodayViewModel.swift             # Выбранный день и навигация по датам
    │   ├── AddMealViewModel.swift           # Ввод → анализ → проверка → сохранение
    │   └── SettingsViewModel.swift          # Валидация, проверка подключения, сохранение
    ├── Views/
    │   ├── TodayView.swift                  # Главный экран + @Query по дню + свайп-удаление
    │   ├── DateSwitcherView.swift           # Вчера / Сегодня / Завтра, стрелки
    │   ├── CalorieRingView.swift            # Кольцо калорий
    │   ├── MacroCardsView.swift             # Карточки БЖУ
    │   ├── MealRowView.swift                # Строка приёма пищи + пустое состояние
    │   ├── AddMealView.swift                # Лист добавления (фото/текст/ИИ/демо)
    │   ├── MealFormFields.swift             # Форма для проверки и редактирования
    │   ├── AnalyzeReviewView.swift          # Экран проверки результата
    │   ├── MealEditorView.swift             # Редактирование и удаление записи
    │   ├── SettingsView.swift               # Лист настроек
    │   ├── CameraPicker.swift               # UIImagePickerController wrapper
    │   ├── NumberField.swift                # Числовое поле с «−/+» (запятая и точка)
    │   ├── Components.swift                 # Стекло, кнопки, бейджи, поле ввода
    │   └── Theme.swift                      # Палитра Liquid Dusk и фон
    └── Assets.xcassets/                     # AppIcon (1024×1024), AccentColor, LaunchBackground
```

---

## Как собрать неподписанный IPA

Нужен **Mac с Xcode 16 или новее** (проект использует формат Xcode 16 — synchronized folders).
Если Mac нет — см. раздел «Сборка в GitHub Actions».

```bash
cd AIKalorii
chmod +x scripts/build_ipa.sh
bash scripts/build_ipa.sh
```

Скрипт выполнит:

```bash
xcodebuild \
  -project AIKalorii.xcodeproj \
  -scheme AIKalorii \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/AIKalorii.xcarchive \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" CODE_SIGN_ENTITLEMENTS="" \
  DEVELOPMENT_TEAM="" PROVISIONING_PROFILE_SPECIFIER="" \
  archive
```

и упакует `Payload/AIKalorii.app` в **`build/AIKalorii-unsigned.ipa`** — без подписи, сертификатов
и provisioning-профилей. Именно такой файл нужен Sideloadly.

### Сборка в GitHub Actions (Windows / без Mac)
1. Загрузите содержимое папки `AIKalorii` как корень репозитория на GitHub (workflow лежит в `.github/workflows/build-ipa.yml`).
2. Вкладка **Actions** → **Build unsigned IPA** → **Run workflow**.
3. После завершения скачайте артефакт **`AIKalorii-unsigned-ipa`** → внутри `AIKalorii-unsigned.ipa`.

### Если нужно пересоздать проект (XcodeGen)
Проект `AIKalorii.xcodeproj` написан вручную в формате Xcode 16 (synchronized folders) и не требует
XcodeGen. Если вы хотите пересоздать его (например, после добавления новых файлов вручную) — установите
[XcodeGen](https://github.com/yonaskolb/XcodeGen) и выполните в папке `AIKalorii`:

```bash
brew install xcodegen
rm -rf AIKalorii.xcodeproj
xcodegen generate
bash scripts/build_ipa.sh
```

> Нужен именно **Xcode 16+**: код использует `@MainActor`-изоляцию SwiftUI-представлений и
> `@Observable` из iOS 17 SDK в связке с Xcode 16 SDK. В Xcode 15 сборка не гарантируется.

---

## Установка через Sideloadly (бесплатный Apple ID)

1. Установите [Sideloadly](https://sideloadly.io/) на Windows или macOS и подключите iPhone кабелем.
2. Перетащите `build/AIKalorii-unsigned.ipa` в окно Sideloadly.
3. Введите свой **Apple ID** (бесплатный). Bundle ID можно оставить `com.local.aicalories`; если Sideloadly скажет, что он занят, замените, например, на `com.вашеимя.aicalories`.
4. Нажмите **Start** и дождитесь окончания подписи и установки.
5. На iPhone: **Настройки → Основные → VPN и управление устройством → Разработчик приложения** → доверьтесь своему Apple ID.
6. Запустите **«ИИ-Калории»**.

Ограничения бесплатного Apple ID (не связаны с приложением): подпись действует **7 дней**
(потом переподписать через Sideloadly), одновременно можно ставить **до 3 приложений**
своего Apple ID, регистрация новых App ID ограничена.

### Что НЕ используется (специально для бесплатной подписи)
- Нет iCloud / CloudKit, Push Notifications, App Groups, виджетов и расширений.
- Нет Sign in with Apple, Associated Domains, Keychain Sharing.
- Нет файла entitlements и нет сторонних зависимостей (только системные SwiftUI, SwiftData, PhotosUI, Security).
- Все данные — в локальном хранилище SwiftData, `UserDefaults` и Keychain устройства.

---

## Первый запуск и настройка ИИ

1. Сразу после установки нажмите **«Сфоткать еду»** или **«Описать текстом»**, добавьте фото/текст
   (или выберите подсказку) и нажмите **«Тест без API»** — откроется экран проверки с демо-результатом.
   Его можно поправить и нажать **«Сохранить»**.
2. Для реального распознавания откройте **шестерёнку «Настройки»**:
   - **API Base URL** — например `https://api.openai.com/v1` (или адрес вашего совместимого прокси/провайдера, включая `/v1` в пути);
   - **Название модели** — например `gpt-4o-mini`, `gpt-4o`, `gpt-4.1-mini` или другая Vision-модель;
   - **API Key** — вставьте ключ (хранится в Keychain устройства, не в коде и не в открытом виде в `UserDefaults`).
3. Нажмите **«Проверить подключение»** — приложение сделает `GET {Base URL}/models`.
   - Зелёный баннер — подключение работает и модель найдена.
   - Жёлтый — подключение работает, но модели нет в списке `/models` (проверьте название).
   - Красный — ошибка с понятной причиной (401, 404, нет сети, неверный URL и т. п.).
4. Нажмите **«Сохранить»**.

### Детали API
- Запрос распознавания: `POST {Base URL}/chat/completions`, заголовок `Authorization: Bearer <API Key>`.
- Тело: `model`, `messages` (system — русский промпт, user — текст и/или `image_url` с `data:image/jpeg;base64,...`).
- Если Base URL уже оканчивается на `/chat/completions` или `/models`, приложение корректно это учитывает.
- HTTP допускается только для `localhost`/`127.0.0.1`, для остальных адресов требуется HTTPS.
- Ответ модели разбирается как JSON; если модель вернула только БЖУ без калорий, калории оцениваются по 4/4/9 ккал/г.

---

## Приватность

- **Камера:** используется только для съёмки блюда. `NSCameraUsageDescription`:
  «Камера используется, чтобы сфотографировать блюдо и оценить его калорийность с помощью ИИ.»
- **Галерея:** только для выбора фото блюда. `NSPhotoLibraryUsageDescription`:
  «Доступ к галерее нужен, чтобы выбрать фотографию блюда для оценки калорийности с помощью ИИ.»
- **Локально:** дневник (`SwiftData`), цели и настройки ИИ (`UserDefaults`) и API-ключ (`Keychain` с `ThisDeviceOnly`) не покидают устройство.
- **Сеть:** единственный сетевой запрос — по вашему явному нажатию «Распознать с ИИ» или «Проверить подключение» на указанный вами Base URL. Фото и текст никуда больше не отправляются. Демо-режим работает полностью офлайн.

---

## Запуск из Xcode (эмулятор)

1. Откройте `AIKalorii.xcodeproj` в Xcode 16+.
2. Выберите любой симулятор iPhone (iOS 17+) и нажмите **Run**.
3. В симуляторе камера недоступна — приложение предложит галерею и покажет подсказку; демо-режим и настройки работают полностью.

Для запуска на реальном iPhone из Xcode выберите свою команду (бесплатный Apple ID) в
Signing & Capabilities и при необходимости смените Bundle Identifier. Для Sideloadly это не нужно.

---

## Проверочный чек-лист

- [ ] Экран «Сегодня»: кольцо, БЖУ, переключение дат (вчера/сегодня/завтра, стрелки, возврат к «Сегодня»).
- [ ] «Сфоткать еду» → лист с камерой/галереей (на симуляторе — подсказка про камеру).
- [ ] «Описать текстом» → фокус в поле, пример в placeholder, подсказки.
- [ ] «Тест без API» без ключа → экран проверки → правка полей → «Сохранить» → запись в списке.
- [ ] Свайп влево по записи → «Удалить»; тап → редактирование, изменение, сохранение.
- [ ] «Настройки» → цели, Base URL, модель, API Key → «Проверить подключение» → «Сохранить».
- [ ] С реальным ключом: фото/текст/всё вместе → «Распознать с ИИ» → проверка → сохранение.
- [ ] После перезапуска данные и настройки на месте.

---

## Частые проблемы

| Симптом | Что проверить |
| --- | --- |
| `Неверный API-ключ (401)` | Ключ вставлен полностью, без пробелов; сохранён в «Настройки → ИИ». |
| `Адрес или модель не найдены (404)` | В Base URL есть `/v1` (для OpenAI), правильное название модели, ключ имеет доступ к модели. |
| `Превышен лимит запросов (429)` | Квота/баланс API-ключа или лимит запросов. |
| `Не удалось подключиться к серверу` | Интернет на iPhone, правильность домена, HTTPS-сертификат; для локального сервера без HTTPS используйте `http://localhost` (не сработает с другого устройства). |
| Жёлтый баннер проверки подключения | Провайдер не отдаёт модель в `/models` или название отличается; проверьте точное имя модели. |
| Камера недоступна | Симулятор не поддерживает камеру — используйте галерею; на iPhone проверьте разрешение в Настройках iOS. |
| Sideloadly: конфликт Bundle ID | Смените `PRODUCT_BUNDLE_IDENTIFIER` в `project.yml` / настройках таргета или укажите другой Bundle ID в Sideloadly. |
| Через 7 дней приложение не запускается | Истекла бесплатная подпись — переподпишите IPA в Sideloadly. |
