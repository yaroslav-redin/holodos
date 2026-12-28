# Холодос 2.0
Для Windows распакуйте dist/holodos-windows-2.0.zip целиком и запустите fridge_graveyard.exe. На Android установите dist/holodos-2.0.apk поверх прошлой версии с тем же ключом. Подпись отладочная. Обновите оба устройства перед переносом данных.
В форме откройте «Параметры» → «Калорийность и БЖУ». Для старых товаров заполните данные в карточке. Расход учитывается по значениям на момент операции.
Для разработки выполните flutter pub get, flutter run -d windows. Проверки — flutter analyze и flutter test. Сборка — flutter build apk --release и flutter build windows --release.
Данные Open Food Facts (ODbL), фото CC BY-SA, https://world.openfoodfacts.org/data.


Настройки → Офлайн-база товаров → Скачать базу. Источник https://github.com/aioke/barcodes (catalog.app, рынок РФ 2021–2022, отдельная лицензия в репозитории не указана). Скачивание напрямую по желанию пользователя, около 600 МБ свободного места для установки. Для теста flutter test --dart-define=CATALOG_ZIP=build/catalog.zip test/catalog_test.dart нужен архив barcodes_db.zip из указанного в lib/catalog.dart коммита, сохранённый как build/catalog.zip.

Оформление 2.0 реализовано средствами Flutter, включая CustomPainter в lib/art.dart, lib/kitchen_art.dart и lib/extra_art.dart. Снимки экранов Windows и виджетов находятся в dist с суффиксом -2.0.png.
