# Холодос 2.0

Приложение на Flutter для Android и Windows. Учёт запасов и сроков годности, поиск по штрихкоду, напоминания, статистика КБЖУ и расходов.

## Запуск из исходников

Установите Flutter с Dart 3.11.1 или новее, Android SDK или Visual Studio с компонентами C++ для Windows. Выполните в корне проекта

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Для Android выберите устройство через `flutter devices` и запустите `flutter run -d <device-id>`.

## Сборка

- Android — `flutter build apk --release`
- Windows — `flutter build windows --release`

Бинарные сборки и локальные базы не включены. [Настройки и источники данных](docs/README.md).
