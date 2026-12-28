# Холодос

[Скачать для Android](https://github.com/yaroslav-redin/holodos/releases/latest/download/holodos.apk) · [Скачать для Windows x64](https://github.com/yaroslav-redin/holodos/releases/latest/download/holodos-windows.zip)

На Android откройте скачанный APK. На Windows распакуйте весь ZIP и запустите fridge_graveyard.exe.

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

[Настройки и источники данных](docs/README.md).
