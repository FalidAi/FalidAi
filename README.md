# FalidApp 📱

Мобильное AI-приложение на Flutter: регистрация с подтверждением по email,
чат с ИИ (OpenRouter Qwen + резервный Groq), история чатов, поиск, тёмный неоновый UI.

## ⚠️ Важно про APK и ключи

- **APK собирается GitHub Actions** — прямо в Termux на телефоне Android SDK не поднять.
- **API-ключей в репозитории нет.** Они лежат только в GitHub Secrets и
  подставляются в сборку через `--dart-define` (файл `lib/config/secrets.dart`
  содержит лишь чтение этих переменных). Полностью спрятать ключ от
  determined-реверсера в клиентском приложении невозможно — для 100% защиты
  нужен свой прокси-сервер.

## 🚀 Как получить APK (только телефон, Termux)

### 1. Создай репозиторий
GitHub → New repository → например `FalidApp` → пустой.

### 2. Загрузи код из Termux
```bash
pkg update && pkg install git -y
git clone https://github.com/ТВОЙ_ЛОГИН/FalidApp.git
cd FalidApp
# скопируй сюда файлы проекта (lib/, pubspec.yaml, .github/)
git add -A
git commit -m "FalidApp v1"
git push origin main
```

### 3. Добавь секреты (обязательно!)
В репозитории: **Settings → Secrets and variables → Actions → New repository secret**:

| Имя секрета | Значение |
|---|---|
| `OPENROUTER_API_KEY` | твой ключ `sk-or-v1-...` с openrouter.ai |
| `GROQ_API_KEY` | твой ключ `gsk_...` с console.groq.com |
| `SMTP_PASSWORD` | приватный ключ Mailgun (для писем) — можно не задавать, тогда код показывается в демо-режиме |

### 4. Дождись сборки
Вкладка **Actions** → workflow *Build APK* запустится автоматически (~5–10 мин).
В итоге в **Artifacts** появится файл `falid-app-release` — скачивай ZIP,
распаковывай `app-release.apk`, ставь на телефон.

## 🔁 Обновления
Любой `git push` → GitHub сам пересобирает APK.

## 📁 Структура
```text
lib/
├── main.dart                 # точка входа + автологин
├── theme.dart                # дизайн (цвета, шрифты, тёмная тема)
├── config/secrets.dart       # чтение ключей из --dart-define (пустые заглушки)
├── services/
│   ├── ai_service.dart       # запросы к OpenRouter/Groq с фолбэком
│   ├── auth_service.dart     # регистрация, код на почту, вход
│   └── chat_store.dart       # хранение чатов локально
└── screens/
    ├── login_screen.dart     # вход / регистрация / ввод кода
    ├── chats_screen.dart     # список чатов + поиск + удаление свайпом
    └── chat_screen.dart      # окно общения с ИИ
.github/workflows/build.yml   # автосборка APK
```

## 🛠 Локальная разработка (если есть ПК)
```bash
flutter create . --platforms=android
flutter run --dart-define=OPENROUTER_API_KEY=sk-or-... --dart-define=GROQ_API_KEY=gsk_...
```

> После `flutter create .` появятся папки `android/`, `ios/` — закоммить их,
> иначе CI не соберёт проект. Workflow рассчитан на стандартную структуру.
