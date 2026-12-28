import 'dart:async';
import 'mark.dart';
import 'catalog.dart';
import 'dart:ui' as ui;
import 'visual.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart' hide Row;
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'store.dart';

final codePattern = RegExp(r'^\d{6,18}$');

class ScanGate {
  bool done = false;
  String? accept(Iterable<String?> values) {
    if (done) return null;
    for (final code in values) {
      if (code != null && codePattern.hasMatch(code)) {
        done = true;
        return code;
      }
    }
    return null;
  }
}

class CameraPage extends StatefulWidget {
  final bool matrix;
  const CameraPage({super.key, this.matrix = false});
  @override
  State<CameraPage> createState() => _CameraState();
}

// The Android plugin rotates the preview independently of screen orientation.
class PortraitScanner extends MobileScannerController {
  PortraitScanner({required super.formats});
  @override
  set value(MobileScannerState state) {
    super.value = state.copyWith(
      deviceOrientation: DeviceOrientation.portraitUp,
    );
  }
}

class _CameraState extends State<CameraPage> {
  late final controller = PortraitScanner(
    formats: widget.matrix
        ? [BarcodeFormat.dataMatrix]
        : [
            BarcodeFormat.ean13,
            BarcodeFormat.ean8,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
            BarcodeFormat.itf,
            BarcodeFormat.code128,
          ],
  );
  final gate = ScanGate();
  bool unsupported = false;
  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    unawaited(SystemChrome.setPreferredOrientations([]));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.matrix ? 'Data Matrix' : 'Штрихкод')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Frost(
              child: ListTile(
                leading: Icon(
                  widget.matrix ? Icons.qr_code_2 : Icons.barcode_reader,
                ),
                title: Text(
                  widget.matrix
                      ? unsupported
                            ? 'Не найден GTIN. Попробуйте обычный штрихкод.'
                            : 'Расположите Data Matrix по центру рамки'
                      : 'Наведите камеру на полоски штрихкода',
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: controller,
                      errorBuilder: (c, e) => const Center(
                        child: Text(
                          'Камера недоступна. Проверьте разрешение или введите номер вручную.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      onDetect: (capture) async {
                        final code = widget.matrix
                            ? capture.barcodes
                                  .map((b) => b.rawValue)
                                  .whereType<String>()
                                  .where((s) => parseMark(s) != null)
                                  .firstOrNull
                            : gate.accept(
                                capture.barcodes.map((b) => b.rawValue),
                              );
                        if (code == null &&
                            widget.matrix &&
                            !unsupported &&
                            mounted) {
                          setState(() => unsupported = true);
                        }
                        if (code == null || widget.matrix && gate.done) return;
                        gate.done = true;
                        try {
                          await controller.stop();
                        } finally {
                          if (context.mounted &&
                              ModalRoute.of(context)!.isCurrent) {
                            Navigator.pop(context, code);
                          }
                        }
                      },
                    ),
                    const IgnorePointer(
                      child: CustomPaint(painter: ScannerMask()),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Ввести вручную'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<Row> fetchProduct(String code, http.Client client) async {
  if (!codePattern.hasMatch(code)) throw const FormatException('Проверьте код');
  final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {
    'fields':
        'product_name_ru,product_name,brands,quantity,nutriments,image_front_small_url',
  });
  final response = await client
      .get(
        uri,
        headers: {
          'User-Agent': 'Holodos/1.5 (Flutter; local fridge inventory)',
        },
      )
      .timeout(const Duration(seconds: 8));
  if (response.statusCode == 429) {
    throw const FormatException('Слишком много запросов. Повторите позже.');
  }
  if (response.statusCode == 404) {
    throw const FormatException('Товар не найден');
  }
  if (response.statusCode != 200) throw const HttpException('Ошибка сервиса');
  final data = jsonDecode(utf8.decode(response.bodyBytes));
  final p = data['product'];
  if (p is! Map) throw const FormatException('Товар не найден');
  final n = p['nutriments'] as Map? ?? {};
  final uriPhoto = Uri.tryParse(p['image_front_small_url'] ?? '');
  Uint8List? bytes;
  if (uriPhoto != null &&
      uriPhoto.scheme == 'https' &&
      uriPhoto.host.endsWith('.openfoodfacts.org')) {
    try {
      final pic = await client
          .get(
            uriPhoto,
            headers: {
              'User-Agent': 'Holodos/1.5 (Flutter; local fridge inventory)',
            },
          )
          .timeout(const Duration(seconds: 7));
      if (pic.statusCode == 200 &&
          pic.bodyBytes.isNotEmpty &&
          pic.bodyBytes.length <= 1500000) {
        final codec = await ui.instantiateImageCodec(
          pic.bodyBytes,
          targetWidth: 320,
          allowUpscaling: false,
        );
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
        bytes = pic.bodyBytes;
      }
    } catch (_) {
      /* A photo failure does not invalidate product data. */
    }
  }
  return {
    'barcode': code,
    'name': [
      p['product_name_ru'],
      p['product_name'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).firstOrNull,
    'brand': p['brands'],
    'size': p['quantity'],
    'image': bytes,
    'kcal': foodValue(n['energy-kcal_100g'], 'kcal'),
    'protein': foodValue(n['proteins_100g'], 'protein'),
    'fat': foodValue(n['fat_100g'], 'fat'),
    'carbs': foodValue(n['carbohydrates_100g'], 'carbs'),
    'external': true,
  };
}

Future<Row?> lookup(
  BuildContext context,
  Store store,
  String? initial, {
  bool? scan,
}) => showDialog<Row>(
  context: context,
  builder: (_) => Lookup(store, initial, scan: scan),
);

Future<Row> lookupWithFallback(String code, http.Client client) async {
  try {
    final product = await fetchProduct(code, client);
    if (product['name'] == null) {
      final offline = await catalog.find(code);
      if (offline != null) {
        return {
          ...product,
          ...offline,
          'brand': product['brand'] ?? offline['brand'],
        };
      }
    }
    return product;
  } catch (_) {
    final offline = await catalog.find(code);
    if (offline != null) return offline;
    rethrow;
  }
}

Future<Row> scanProduct(Store store, String code, http.Client client) async {
  final local = await store.byCode(code);
  if (local != null) return local;
  try {
    final p = await lookupWithFallback(code, client);
    final m = RegExp(
      r'^\s*(\d+(?:[.,]\d+)?)\s*(kg|кг|g|г|ml|мл|l|л|cl|шт\.?)\s*$',
      caseSensitive: false,
    ).firstMatch(p['size']?.toString() ?? '');
    if (m != null) {
      final symbol = m[2]!.toLowerCase();
      final unit =
          {
            'g': 'г',
            'kg': 'кг',
            'l': 'л',
            'ml': 'мл',
            'cl': 'мл',
            'шт': 'шт.',
          }[symbol] ??
          symbol;
      final value = parse(m[1]!, units[unit]!);
      if (value != null && value > 0) {
        p['unit'] = unit;
        p['initial'] = value * (symbol == 'cl' ? 10 : 1);
      }
    }
    return p;
  } catch (e) {
    return {
      'barcode': code,
      'warning': e is FormatException
          ? e.message
          : 'Нет ответа от Open Food Facts. Заполните данные вручную.',
    };
  }
}

class Lookup extends StatefulWidget {
  final Store store;
  final String? initial;
  final bool? scan;
  const Lookup(this.store, this.initial, {super.key, this.scan});
  @override
  State<Lookup> createState() => _LookupState();
}

class _LookupState extends State<Lookup> {
  late final input = TextEditingController(text: widget.initial);
  final client = http.Client();
  Row? product;
  String message = '';
  bool busy = false, checked = false;
  @override
  void dispose() {
    input.dispose();
    client.close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.scan != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) readCode(widget.scan!);
      });
    }
  }

  Future<void> readCode(bool matrix) async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => CameraPage(matrix: matrix)),
    );
    if (!mounted || code == null) return;
    final fields = matrix ? parseMark(code) : null;
    if (matrix && fields == null) return;
    input.text = fields?['barcode'] ?? code;
    product = null;
    checked = false;
    setState(() {
      busy = true;
      message = 'Ищем товар…';
    });
    final result = await scanProduct(widget.store, input.text, client);
    if (mounted) Navigator.pop(context, {...result, ...?fields});
  }

  Future<void> search({bool network = false}) async {
    final code = input.text.trim();
    if (!codePattern.hasMatch(code)) {
      setState(() => message = 'Введите от 6 до 18 цифр');
      return;
    }
    setState(() {
      busy = true;
      message = '';
    });
    product = null;
    try {
      product = network
          ? await lookupWithFallback(code, client)
          : await widget.store.byCode(code);
      checked = true;
      message = product == null
          ? 'В ваших покупках такого кода нет.'
          : product?['offline'] == true
          ? catalogSource
          : network
          ? 'Open Food Facts · ODbL · фото CC BY-SA'
          : 'Из ваших покупок';
    } on TimeoutException {
      message = 'Сервис не ответил вовремя';
    } on FormatException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Не удалось получить данные. Проверьте сеть.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = product;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(12),
      title: const Text('Штрихкод'),
      contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (Platform.isAndroid)
              GroupPanel('Камера', Icons.center_focus_strong, [
                for (final matrix in [false, true])
                  OutlinedButton.icon(
                    icon: Icon(matrix ? Icons.qr_code_2 : Icons.barcode_reader),
                    label: Text(matrix ? 'Data Matrix' : 'Сканировать'),
                    onPressed: busy
                        ? null
                        : () async {
                            await readCode(matrix);
                          },
                  ),
                const SizedBox(height: 8),
                const Text(
                  'В Open Food Facts уходит только номер товара. Даты и партия читаются из Data Matrix, если они есть в коде.',
                  style: TextStyle(fontSize: 12),
                ),
              ]),
            TextField(
              controller: input,
              enabled: !busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Номер под штрихкодом',
              ),
              onChanged: (_) => setState(() {
                product = null;
                checked = false;
                message = '';
              }),
              onSubmitted: (_) => search(),
            ),
            const SizedBox(height: 12),
            if (busy)
              const LinearProgressIndicator()
            else ...[
              if (!checked)
                FilledButton(
                  onPressed: search,
                  child: const Text('Найти на устройстве'),
                ),
              if (message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              if (p != null)
                GroupPanel('Товар', Icons.inventory_2_outlined, [
                  if (p['image'] != null)
                    Image.memory(
                      p['image'],
                      height: 90,
                      errorBuilder: (_, _, _) => const Text('Фото недоступно'),
                    ),
                  Text(
                    [
                      p['name'],
                      p['brand'],
                      p['size'],
                    ].whereType<String>().join(' · '),
                  ),
                  if (p['external'] == true)
                    Text(
                      "На 100 г или мл по этикетке\nКкал ${p['kcal'] ?? '—'} · Б ${p['protein'] ?? '—'} · Ж ${p['fat'] ?? '—'} · У ${p['carbs'] ?? '—'}\nПроверьте единицу и значения перед сохранением.",
                    ),
                ]),
              if (checked && p?['external'] != true && p?['offline'] != true)
                TextButton(
                  onPressed: () => search(network: true),
                  child: const Text('Отправить код в Open Food Facts'),
                ),
              if (checked)
                FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    p ?? {'barcode': input.text.trim()},
                  ),
                  child: Text(
                    p == null ? 'Заполнить вручную' : 'Вставить в форму',
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
      ],
    );
  }
}
