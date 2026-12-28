import 'nutrition.dart';
import 'package:flutter/material.dart' hide Row;
import 'dart:io';
import 'package:flutter/foundation.dart' show compute;
import 'dots.dart';
import 'package:flutter/services.dart';
import 'store.dart';
import 'art.dart';
import 'visual.dart';
import 'barcode.dart';
import 'mark.dart';

Future<String?> choose(
  BuildContext context,
  String title,
  List<String> items,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) {
    final parts = title.split('\n');
    final icon = title.startsWith('Напоминания')
        ? Icons.notifications_outlined
        : switch (title) {
            'Причина' => Icons.delete_outline,
            'Фильтр' => Icons.filter_list,
            'Сортировка' => Icons.sort,
            'Переместить' => Icons.kitchen_outlined,
            _ => Icons.touch_app_outlined,
          };
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        MediaQuery.viewInsetsOf(c).bottom + 18,
      ),
      child: GroupPanel(parts.first, icon, [
        if (parts.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(parts.skip(1).join('\n')),
          ),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Material(
              color: Theme.of(
                c,
              ).colorScheme.surfaceContainerHigh.withAlpha(145),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                title: Text(i),
                trailing: Icon(
                  i == 'Отмена' || i == 'Закрыть'
                      ? Icons.close
                      : Icons.chevron_right,
                  size: 19,
                ),
                onTap: () => Navigator.pop(c, i),
              ),
            ),
          ),
      ]),
    );
  },
);
Future<Row?> entry(
  BuildContext context,
  Store s, [
  Row? old,
  bool editing = false,
]) async {
  String unit = old?['unit'] ?? 'г',
      place = old?['place'] ?? places[1],
      error = '';
  String? date = editing ? old!['expiry'] : null,
      start = editing ? old!['starts'] : null;
  dynamic image = old?['image'];
  Row marking = editing ? Map<String, dynamic>.of(old!) : {};
  bool relative = start != null;
  String period = old?['period'] ?? 'дней';
  final duration = TextEditingController(
    text: editing ? old!['duration']?.toString() : null,
  );
  final spent = editing ? old!['initial'] - old['qty'] : 0;
  String? barcode = old?['barcode'], chosenIcon = old?['icon'];
  final brand = TextEditingController(text: old?['brand']);
  final name = TextEditingController(text: old?['name']),
      qty = TextEditingController(),
      price = TextEditingController(),
      packs = TextEditingController(text: '1'),
      hours = TextEditingController(text: old?['hours']?.toString());
  var food = nutritionOf(old);
  if (editing) {
    final scale = units[unit]!;
    final int initial = old!['qty'];
    qty.text = initial % scale == 0
        ? '${initial ~/ scale}'
        : (initial / scale)
              .toStringAsFixed(scale.toString().length - 1)
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceAll('.', ',');
    if (old['price'] != null) {
      price.text = (old['price'] / 100).toStringAsFixed(2).replaceAll('.', ',');
    }
  }
  Row? source;
  bool each = false;
  return Navigator.push<Row>(
    context,
    MaterialPageRoute<Row>(
      fullscreenDialog: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          Widget dropdown(
            String label,
            String v,
            List<String> list,
            ValueChanged<String> change,
          ) => DropdownButtonFormField<String>(
            key: ValueKey(label + v),
            initialValue: v,
            decoration: InputDecoration(labelText: label),
            items: [
              for (final i in list) DropdownMenuItem(value: i, child: Text(i)),
            ],
            isExpanded: true,
            onChanged: (i) => set(() => change(i!)),
          );
          final length = parse(duration.text, 1);
          final valid =
              length != null &&
              length > 0 &&
              length <=
                  (period == 'лет'
                      ? 100
                      : period == 'месяцев'
                      ? 1200
                      : 36525);
          final end = relative
              ? (valid && start != null
                    ? calculateExpiry(start!, length, period)
                    : null)
              : date;
          final colors = Theme.of(c).colorScheme;
          final text = Theme.of(c).textTheme;
          final days = remainingDays({
            'expiry': end,
            'hours': parse(hours.text, 1),
            'opened': editing ? old!['opened'] : null,
          }, s.now());
          Future<void> scan([bool? matrix]) async {
            final p = await lookup(c, s, barcode, scan: matrix);
            if (p == null || !c.mounted) return;
            set(() {
              final same = barcode == p['barcode'];
              if (barcode != p['barcode']) {
                image = null;
                marking = {};
              }
              image = p['image'] ?? image;
              if (p['matrix'] == true) {
                marking = p;
                if (p['expiry'] == null) {
                  date = null;
                  start = p['made'];
                  relative = start != null;
                  duration.clear();
                }
                if (p['expiry'] != null) {
                  date = p['expiry'];
                  relative = false;
                  start = null;
                  duration.clear();
                }
              }
              source = p;
              if (!editing) {
                chosenIcon = p['icon'];
              }
              barcode = p['barcode'];
              if (p['name'] != null) name.text = p['name'];
              brand.text = p['brand'] ?? '';

              hours.text = p['hours']?.toString() ?? '';
              if (!editing && p['initial'] != null) {
                unit = p['unit'];
                place = p['place'] ?? place;
                qty.text = amount(p['initial'], unit).split(' ').first;
                unit = amount(p['initial'], unit).split(' ').last;
              }
              final compatible = p['external'] == true
                  ? unit != 'шт.'
                  : p['unit'] == null ||
                        foodBasis(p['unit']) == foodBasis(unit);
              food = {
                for (final key in nutrients.keys)
                  key:
                      (compatible ? p[key] : null) ?? (same ? food[key] : null),
              };
            });
          }

          void save() {
            final n = parse(qty.text, units[unit]!),
                count = parse(packs.text, 1),
                p = parse(price.text, 100),
                h = parse(hours.text, 1);
            if (spent > 0 &&
                old != null &&
                old['price'] != null &&
                (p == null || p < old['price'] - old['cost'])) {
              set(() => error = 'Укажите цену не ниже уже списанной суммы.');
              return;
            }
            if (relative && end == null) {
              set(
                () => error =
                    'Укажите начальную дату и целый положительный срок до 100 лет',
              );
              return;
            }
            if (editing && n != null && n <= 0) {
              set(() => error = 'Укажите положительный остаток');
              return;
            }
            if (marking['serial'] != null && count != 1) {
              set(() => error = 'Серийный номер относится к одной упаковке');
              return;
            }
            if (name.text.trim().isEmpty ||
                n == null ||
                n == 0 ||
                count == null ||
                count < 1 ||
                count > 100 ||
                price.text.isNotEmpty && p == null ||
                hours.text.isNotEmpty && (h == null || h < 1 || h > 876000)) {
              set(
                () => error =
                    'Введите название, размер больше нуля и 1–100 упаковок. Проверьте числа и единицы.',
              );
              return;
            }
            Navigator.pop(c, {
              'barcode': barcode,
              'image': image,
              for (final field in ['batch', 'serial', 'made', 'best'])
                field: marking[field],
              'brand': brand.text.trim(),
              'name': name.text.trim(),
              'icon': chosenIcon,
              'qty': n + spent,
              'unit': unit,
              'place': place,
              'expiry': end,
              'starts': relative ? start : null,
              'duration': relative ? length : null,
              'period': relative ? period : null,
              'hours': h,
              'price': p == null ? null : p * (each ? count : 1),
              ...food,
              'count': count,
            });
          }

          Widget section(String title, IconData icon, List<Widget> children) =>
              GroupPanel(title, icon, children);
          Widget stepper(TextEditingController controller, String label) {
            final packages = controller == packs;
            void step(int delta) {
              final value =
                  double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;
              if (!value.isFinite) return;
              final next = (value + delta).clamp(
                packages ? 1 : 0,
                packages ? 100 : 999999999,
              );
              controller.text = next
                  .toStringAsFixed(6)
                  .replaceFirst(RegExp(r'\.?0+$'), '')
                  .replaceAll('.', ',');
            }

            return Flex(
              direction: Axis.horizontal,
              children: [
                for (final delta in [-1, 1]) ...[
                  if (delta == 1)
                    Expanded(
                      child: TextField(
                        key: ValueKey(packages ? 'packs' : 'quantity'),
                        controller: controller,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: !packages,
                        ),
                        decoration: InputDecoration(
                          labelText: label,
                          isDense: true,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: delta == 1 ? 'Увеличить' : 'Уменьшить',
                    onPressed: () => step(delta),
                    icon: Icon(
                      delta == 1
                          ? Icons.add_circle_outline
                          : Icons.remove_circle_outline,
                      color: colors.primary,
                    ),
                  ),
                ],
              ],
            );
          }

          Widget option(
            IconData icon,
            String title,
            TextEditingController controller,
            String suffix,
          ) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: colors.primary),
            title: Text(title),
            subtitle: controller.text.isEmpty
                ? null
                : Text(
                    '${controller.text} $suffix${controller == price && !editing ? (each ? ' за упаковку' : ' за всё') : ''}',
                  ),
            trailing: Icon(
              controller.text.isEmpty ? Icons.add : Icons.chevron_right,
            ),
            onTap: () async {
              final draft = TextEditingController(text: controller.text);
              var per = each;
              final result = await showModalBottomSheet<bool>(
                context: c,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                builder: (ctx) => StatefulBuilder(
                  builder: (ctx, refresh) => SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      22,
                      0,
                      22,
                      MediaQuery.viewInsetsOf(ctx).bottom + 26,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GroupPanel(title, icon, [
                          const SizedBox(height: 2),
                          TextField(
                            autofocus: true,
                            controller: draft,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(suffixText: suffix),
                          ),
                          if (controller == price && !editing)
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Цена за одну упаковку'),
                              value: per,
                              onChanged: (v) => refresh(() => per = v),
                            ),
                          const SizedBox(height: 14),
                        ]),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Готово'),
                        ),
                        TextButton(
                          onPressed: () {
                            draft.clear();
                            Navigator.pop(ctx, true);
                          },
                          child: const Text('Очистить'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
              if (result == true && c.mounted) {
                set(() {
                  controller.text = draft.text.trim();
                  each = per;
                });
              }
            },
          );
          final scans = Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.barcode_reader),
                label: const Text('Штрихкод'),
                onPressed: () => scan(Platform.isAndroid ? false : null),
              ),
              if (Platform.isAndroid)
                OutlinedButton.icon(
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Data Matrix'),
                  onPressed: () => scan(true),
                ),
              if (Platform.isAndroid)
                TextButton(
                  onPressed: () => scan(),
                  child: const Text('Ввести код вручную'),
                ),
            ],
          );
          final fridge = place != places.first && place != places.last;
          return Scaffold(
            appBar: AppBar(
              title: Text(editing ? 'Редактирование' : 'Новая покупка'),
              leading: IconButton(
                tooltip: 'Отмена',
                onPressed: () => Navigator.pop(c),
                icon: const Icon(Icons.close),
              ),
            ),
            body: SafeArea(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primaryContainer.withAlpha(145),
                      colors.surfaceContainerLow,
                      colors.secondaryContainer.withAlpha(80),
                    ],
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            key: const ValueKey('product-form'),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Frost(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Flex(
                                          direction: Axis.horizontal,
                                          children: [
                                            ValueListenableBuilder<
                                              TextEditingValue
                                            >(
                                              valueListenable: name,
                                              builder: (context, value, _) => InkWell(
                                                onTap: () async {
                                                  final result =
                                                      await pickFoodIcon(
                                                        c,
                                                        value.text,
                                                        chosenIcon,
                                                      );
                                                  if (result != null &&
                                                      c.mounted) {
                                                    set(
                                                      () => chosenIcon =
                                                          result.isEmpty
                                                          ? null
                                                          : result,
                                                    );
                                                  }
                                                },
                                                child: Column(
                                                  children: [
                                                    Stack(
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                9,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: colors
                                                                .primaryContainer
                                                                .withAlpha(150),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  20,
                                                                ),
                                                          ),
                                                          child: productArt(
                                                            {
                                                              'name':
                                                                  value.text,
                                                              'icon':
                                                                  chosenIcon,
                                                              'image': image,
                                                            },
                                                            58,
                                                            true,
                                                          ),
                                                        ),
                                                        Positioned(
                                                          right: 0,
                                                          bottom: 0,
                                                          child: CircleAvatar(
                                                            radius: 13,
                                                            backgroundColor:
                                                                colors.primary,
                                                            child: Icon(
                                                              Icons.edit,
                                                              size: 15,
                                                              color: colors
                                                                  .onPrimary,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Text(
                                                      'Иконка',
                                                      style: text.labelMedium
                                                          ?.copyWith(
                                                            color:
                                                                colors.primary,
                                                          ),
                                                    ),
                                                    if (image != null)
                                                      sprite(
                                                        chosenIcon ??
                                                            value.text,
                                                        28,
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                children: [
                                                  TextField(
                                                    controller: name,
                                                    style: text.titleMedium,
                                                    decoration:
                                                        const InputDecoration(
                                                          labelText: 'Название',
                                                          hintText:
                                                              'Например, молоко',
                                                        ),
                                                  ),
                                                  const SizedBox(height: 10),
                                                  TextField(
                                                    controller: brand,
                                                    decoration: const InputDecoration(
                                                      labelText: 'Бренд',
                                                      border: OutlineInputBorder(
                                                        borderSide:
                                                            BorderSide.none,
                                                        borderRadius:
                                                            BorderRadius.all(
                                                              Radius.circular(
                                                                14,
                                                              ),
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (!editing) ...[
                                          const SizedBox(height: 12),
                                          scans,
                                        ],
                                        if (source?['offline'] == true)
                                          const Text(
                                            'Из офлайн-базы · aioke/barcodes',
                                          ),
                                        if (source?['warning'] != null)
                                          Text(
                                            source!['warning'],
                                            style: TextStyle(
                                              color: colors.error,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                section(
                                  'Количество',
                                  Icons.inventory_2_outlined,
                                  [
                                    stepper(
                                      qty,
                                      editing ? 'Остаток' : 'В упаковке',
                                    ),
                                    const SizedBox(height: 8),
                                    if (spent > 0)
                                      Text(
                                        'Единица · $unit   Уже списано · ${amount(spent, unit)}',
                                      )
                                    else
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          for (final u in units.keys)
                                            ChoiceChip(
                                              showCheckmark: false,
                                              label: Text(u),
                                              selected: u == unit,
                                              onSelected: (_) => set(() {
                                                if (foodBasis(unit) !=
                                                    foodBasis(u)) {
                                                  food =
                                                      source?['external'] ==
                                                              true &&
                                                          u != 'шт.'
                                                      ? nutritionOf(source)
                                                      : nutritionOf(null);
                                                }
                                                unit = u;
                                              }),
                                            ),
                                        ],
                                      ),
                                    if (!editing) ...[
                                      const SizedBox(height: 8),
                                      stepper(packs, 'Упаковок'),
                                    ],
                                  ],
                                ),
                                section('Срок годности', Icons.event_available_outlined, [
                                  SegmentedButton<bool>(
                                    showSelectedIcon: false,
                                    segments: const [
                                      ButtonSegment(
                                        value: false,
                                        label: Text('Годен до'),
                                      ),
                                      ButtonSegment(
                                        value: true,
                                        label: Text('Дата + срок'),
                                      ),
                                    ],
                                    selected: {relative},
                                    onSelectionChanged: (v) =>
                                        set(() => relative = v.single),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                    onPressed: () async {
                                      final current = relative ? start : date;
                                      final d = await showDatePicker(
                                        context: c,
                                        initialDate: current == null
                                            ? s.now()
                                            : DateTime.parse(current),
                                        firstDate: DateTime(1900),
                                        lastDate: DateTime(2400),
                                      );
                                      if (d != null && c.mounted) {
                                        set(() {
                                          if (relative) {
                                            start = day(d);
                                          } else {
                                            date = day(d);
                                          }
                                        });
                                      }
                                    },
                                    label: Text(
                                      "${relative ? 'Годен от' : 'Годен до'} · ${displayDate(relative ? start : date)}",
                                    ),
                                  ),
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 200),
                                    child: relative
                                        ? Column(
                                            children: [
                                              TextField(
                                                controller: duration,
                                                onChanged: (_) => set(() {}),
                                                keyboardType:
                                                    TextInputType.number,
                                                decoration: const InputDecoration(
                                                  labelText:
                                                      'Срок годности в единицах',
                                                ),
                                              ),
                                              dropdown(
                                                'Единица срока',
                                                period,
                                                ['дней', 'месяцев', 'лет'],
                                                (v) => period = v,
                                              ),
                                              if (end != null)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 10,
                                                      ),
                                                  child: Text(
                                                    'Годен до ${displayDate(end)} включительно',
                                                    style: TextStyle(
                                                      color: Theme.of(
                                                        c,
                                                      ).colorScheme.primary,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  if (days != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Flex(
                                        direction: Axis.horizontal,
                                        children: [
                                          Icon(
                                            Icons.circle,
                                            size: 14,
                                            color: freshnessColor(days),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              days <= 0
                                                  ? dayLabel(days)
                                                  : 'До конца срока · ${dayLabel(days)}',
                                              style: text.titleSmall,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => set(() {
                                              date = null;
                                              start = null;
                                              relative = false;
                                              duration.clear();
                                            }),
                                            child: const Text('Убрать дату'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (source?['matrix'] == true)
                                    Text(
                                      source?['expiry'] == null
                                          ? 'Срок в коде не найден. Снимите дату на упаковке.'
                                          : 'Срок из Data Matrix · ${displayDate(source!['expiry'])}. Сверьте с упаковкой.',
                                    ),
                                  if (Platform.isAndroid)
                                    OutlinedButton.icon(
                                      icon: const Icon(
                                        Icons.document_scanner_outlined,
                                      ),
                                      label: const Text(
                                        'Считать дату с упаковки',
                                      ),
                                      onPressed: () async {
                                        try {
                                          final data =
                                              await const MethodChannel(
                                                'holodos/label',
                                              ).invokeMapMethod<
                                                Object?,
                                                Object?
                                              >('read');
                                          if (data == null || !c.mounted) {
                                            return;
                                          }
                                          final dots = await compute(
                                            scanDots,
                                            data,
                                          );
                                          if (!c.mounted) return;
                                          final dates = {
                                            ...labelDates(dots.join('\n')),
                                            ...labelDates(
                                              data['text'] as String,
                                            ),
                                          }.toList();
                                          if (dates.isEmpty) {
                                            await choose(
                                              c,
                                              'Снимите дату крупно и ровно, без бликов. Для точечной печати нужны обе точки между числами.',
                                              ['Закрыть'],
                                            );
                                            return;
                                          }
                                          final options = <String, String>{
                                            for (final d in dates)
                                              displayDate(d): d,
                                          };
                                          final choice = await choose(
                                            c,
                                            'Сверьте с упаковкой. Какая дата нужна?',
                                            [...options.keys, 'Отмена'],
                                          );
                                          if (!c.mounted ||
                                              options[choice] == null) {
                                            return;
                                          }
                                          final value = options[choice]!;
                                          final role = await choose(
                                            c,
                                            displayDate(value),
                                            [
                                              'Годен до',
                                              'Дата производства',
                                              'Отмена',
                                            ],
                                          );
                                          if (!c.mounted ||
                                              role == null ||
                                              role == 'Отмена') {
                                            return;
                                          }
                                          set(() {
                                            relative =
                                                role == 'Дата производства';
                                            if (relative) {
                                              start = value;
                                              marking = {
                                                ...marking,
                                                'made': value,
                                              };
                                            } else {
                                              date = value;
                                            }
                                          });
                                        } on PlatformException {
                                          if (c.mounted) {
                                            await choose(
                                              c,
                                              'Не удалось прочитать этикетку. Проверьте доступ к камере.',
                                              ['Закрыть'],
                                            );
                                          }
                                        }
                                      },
                                    ),
                                ]),
                                section('Где хранится', Icons.kitchen_outlined, [
                                  Flex(
                                    direction: Axis.horizontal,
                                    children: [
                                      for (final item in [
                                        (
                                          'Холодильник',
                                          Icons.kitchen_outlined,
                                          fridge ? place : places[1],
                                        ),
                                        (
                                          'Морозилка',
                                          Icons.ac_unit,
                                          places.first,
                                        ),
                                        ('Шкаф', Icons.shelves, places.last),
                                      ])
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 2,
                                            ),
                                            child: Semantics(
                                              selected: place == item.$3,
                                              button: true,
                                              child: Material(
                                                color: place == item.$3
                                                    ? colors.primaryContainer
                                                    : colors
                                                          .surfaceContainerLow,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                child: InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  onTap: () => set(
                                                    () => place = item.$3,
                                                  ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 12,
                                                          horizontal: 3,
                                                        ),
                                                    child: Column(
                                                      children: [
                                                        Icon(
                                                          item.$2,
                                                          color:
                                                              place == item.$3
                                                              ? colors.primary
                                                              : colors
                                                                    .onSurfaceVariant,
                                                        ),
                                                        const SizedBox(
                                                          height: 6,
                                                        ),
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                            item.$1,
                                                            style: text
                                                                .labelMedium,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (fridge) const SizedBox(height: 14),
                                  if (fridge)
                                    dropdown(
                                      'Полка',
                                      place,
                                      places.sublist(1, places.length - 1),
                                      (v) => place = v,
                                    ),
                                ]),
                                section('Параметры', Icons.tune, [
                                  if (spent > 0 && old?['price'] == null)
                                    const ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.lock_outline),
                                      title: Text('Цена'),
                                      subtitle: Text(
                                        'Часть товара уже списана без цены.',
                                      ),
                                    )
                                  else
                                    option(
                                      Icons.payments_outlined,
                                      'Цена',
                                      price,
                                      '₽',
                                    ),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(
                                      Icons.restaurant_outlined,
                                      color: colors.primary,
                                    ),
                                    title: const Text('Калорийность и БЖУ'),
                                    subtitle: Text(
                                      [
                                        'На ${foodBasis(unit)}',
                                        if (foodDescription(food).isNotEmpty)
                                          foodDescription(food),
                                      ].join('\n'),
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () async {
                                      final values = await editFood(
                                        c,
                                        food,
                                        unit,
                                        barcode,
                                      );
                                      if (c.mounted && values != null) {
                                        set(() => food = values);
                                      }
                                    },
                                  ),
                                  option(
                                    Icons.timer_outlined,
                                    'После вскрытия',
                                    hours,
                                    'ч',
                                  ),
                                ]),
                                if (editing || barcode != null)
                                  Frost(
                                    child: ExpansionTile(
                                      title: const Text(
                                        'Дополнительные сведения',
                                      ),
                                      childrenPadding: const EdgeInsets.all(14),
                                      children: [
                                        if (editing) scans,
                                        if (barcode != null) ...[
                                          SelectableText('Штрихкод · $barcode'),
                                          if (markInfo(marking).isNotEmpty)
                                            Text(markInfo(marking)),
                                          if (source?['external'] == true) ...[
                                            Text(
                                              "Open Food Facts · ODbL · фото CC BY-SA\n${source?['size'] ?? ''} Проверьте пищевую ценность на упаковке.",
                                            ),
                                            const SizedBox(height: 12),
                                          ],

                                          TextButton(
                                            onPressed: () => set(() {
                                              barcode = null;
                                              image = null;
                                              marking = {};
                                              source = null;
                                              brand.clear();
                                            }),
                                            child: const Text('Отвязать код'),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                if (editing)
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: colors.error,
                                    ),
                                    onPressed: () async {
                                      if (await confirmErase(c, old!) &&
                                          c.mounted) {
                                        Navigator.pop(c, <String, dynamic>{
                                          'erase': true,
                                        });
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.delete_forever_outlined,
                                    ),
                                    label: const Text('Удалить безвозвратно'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (error.isNotEmpty)
                                Text(
                                  error,
                                  style: TextStyle(color: colors.error),
                                ),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 50),
                                ),
                                onPressed: save,
                                icon: Icon(editing ? Icons.check : Icons.add),
                                label: Text(
                                  editing
                                      ? 'Сохранить изменения'
                                      : 'Добавить товар',
                                  style: text.titleMedium?.copyWith(
                                    color: colors.onPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<bool> confirmErase(BuildContext context, Row item) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        icon: CircleAvatar(
          radius: 26,
          backgroundColor: Theme.of(c).colorScheme.errorContainer,
          child: Icon(
            Icons.delete_forever_outlined,
            color: Theme.of(c).colorScheme.error,
          ),
        ),
        title: Text("Удалить «${item['name']}»?"),
        content: const Text(
          'Эта партия и все её операции исчезнут из статистики и кладбища. Вернуть их будет нельзя. Другие покупки останутся.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    ) ??
    false;
Future<int?> portion(
  BuildContext context,
  Row r,
  bool loss, {
  bool photos = false,
}) {
  final int q = r['qty'];
  final String u = r['unit'];
  final t = TextEditingController();
  void fill(int n) {
    final scale = units[u]!;
    t.text = n % scale == 0
        ? '${n ~/ scale}'
        : (n / scale).toStringAsFixed(scale.toString().length - 1);
  }

  fill(q);
  String? error;
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final colors = Theme.of(c).colorScheme;
        final liquid = ['л', 'мл'].contains(u);
        final n = parse(t.text, units[u]!);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            14,
            0,
            14,
            MediaQuery.viewInsetsOf(c).bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GroupPanel(
                loss
                    ? 'Сколько выбросить?'
                    : liquid
                    ? 'Сколько выпили?'
                    : 'Сколько съели?',
                loss
                    ? Icons.delete_outline
                    : liquid
                    ? Icons.local_drink_outlined
                    : Icons.restaurant,
                [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: productArt(r, 48, photos),
                    title: Text(r['name']),
                    subtitle: Text('В наличии · ${amount(q, u)}'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: t,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => set(() => error = null),
                    decoration: InputDecoration(
                      labelText: 'Количество',
                      suffixText: u,
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final p in [25, 50, 75, 100])
                        ChoiceChip(
                          showCheckmark: false,
                          selected: n != null && n > 0 && n * 100 == q * p,
                          label: Text('$p%'),
                          onSelected: q * p % 100 != 0
                              ? null
                              : (_) => set(() {
                                  fill(q * p ~/ 100);
                                  error = null;
                                }),
                        ),
                    ],
                  ),
                  if (n != null && n > 0 && n <= q)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Останется · ${amount(q - n, u)}',
                        style: Theme.of(c).textTheme.titleSmall,
                      ),
                    ),
                  if (n != null &&
                      n > 0 &&
                      n <= q &&
                      macroSummary(r).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('В порции · ${macroSummary(r, qty: n)}'),
                    ),
                ],
              ),
              Flex(
                direction: Axis.horizontal,
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Отмена'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      style: loss
                          ? FilledButton.styleFrom(
                              backgroundColor: colors.error,
                              foregroundColor: colors.onError,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                            )
                          : null,
                      onPressed: () {
                        final n = parse(t.text, units[u]!);
                        if (n == null || n == 0 || n > q) {
                          set(() => error = 'Остаток ${amount(q, u)}');
                          return;
                        }
                        Navigator.pop(c, n);
                      },
                      child: Text(loss ? 'Выбросить' : 'Списать'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

Widget photoPanel(dynamic bytes) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(
          bytes,
          height: 140,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Text('Фото недоступно'),
        ),
      ),
      const Text(
        'Фото · Open Food Facts · CC BY-SA',
        style: TextStyle(fontSize: 11),
      ),
    ],
  ),
);
