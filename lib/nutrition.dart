import 'package:flutter/material.dart' hide Row;
import 'package:http/http.dart' as http;
import 'store.dart';
import 'barcode.dart';
import 'visual.dart';

Row nutritionOf(Row? source) => {for (final k in nutrients.keys) k: source?[k]};
String foodDescription(Row row) {
  final values = [
    if (row['kcal'] != null) '${nutrientText(row['kcal'])} ккал',
    if (macroSummary(row).isNotEmpty) macroSummary(row),
  ];
  return values.join('\n');
}

Future<Row?> editFood(
  BuildContext context,
  Row current,
  String unit,
  String? code,
) => showModalBottomSheet<Row>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _Editor(current, unit, code),
);

class _Editor extends StatefulWidget {
  final Row data;
  final String unit;
  final String? code;
  const _Editor(this.data, this.unit, this.code);
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  late final inputs = {
    for (final k in nutrients.keys)
      k: TextEditingController(
        text: widget.data[k]?.toString().replaceAll('.', ','),
      ),
  };
  bool loading = false;
  String note = '';
  @override
  void dispose() {
    for (final t in inputs.values) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> lookup() async {
    final client = http.Client();
    setState(() {
      loading = true;
      note = '';
    });
    try {
      final product = await fetchProduct(widget.code!, client);
      if (!mounted) return;
      int added = 0;
      for (final k in nutrients.keys) {
        if (inputs[k]!.text.trim().isEmpty && product[k] != null) {
          inputs[k]!.text = product[k].toString().replaceAll('.', ',');
          added++;
        }
      }
      note = added == 0
          ? 'Нет новых значений. Проверьте упаковку.'
          : 'Добавлено значений · $added. Сверьте с упаковкой.';
    } catch (_) {
      note = 'Не удалось получить данные. Введите значения с упаковки.';
    } finally {
      client.close();
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final piece = widget.unit == 'шт.';
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GroupPanel(
              'Пищевая ценность · на ${foodBasis(widget.unit)}',
              Icons.restaurant_outlined,
              [
                const Text('Неизвестные значения оставьте пустыми.'),
                for (final entry in nutrients.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextFormField(
                      key: ValueKey('food-${entry.key}'),
                      controller: inputs[entry.key],
                      enabled: !loading,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: entry.value,
                        suffixText: entry.key == 'kcal' ? 'ккал' : 'г',
                      ),
                      validator: (value) =>
                          value != null &&
                              value.trim().isNotEmpty &&
                              foodValue(value, entry.key, piece: piece) == null
                          ? (!piece && entry.key != 'kcal'
                                ? 'Введите от 0 до 100 г'
                                : 'Проверьте число')
                          : null,
                    ),
                  ),
                if (!piece && widget.code != null)
                  TextButton.icon(
                    onPressed: loading ? null : lookup,
                    icon: const Icon(Icons.cloud_download_outlined),
                    label: const Text('Заполнить пропуски из Open Food Facts'),
                  ),
                if (loading) const LinearProgressIndicator(),
                if (note.isNotEmpty) Text(note),
              ],
            ),
            FilledButton(
              onPressed: loading
                  ? null
                  : () {
                      if (form.currentState!.validate()) {
                        Navigator.pop(context, <String, dynamic>{
                          for (final k in nutrients.keys)
                            k: foodValue(inputs[k]!.text, k, piece: piece),
                        });
                      }
                    },
              child: const Text('Готово'),
            ),
          ],
        ),
      ),
    );
  }
}

class MacroPanel extends StatefulWidget {
  final List<Row> eaten, stock;

  const MacroPanel({super.key, required this.eaten, required this.stock});
  @override
  State<MacroPanel> createState() => _MacroPanelState();
}

class _MacroPanelState extends State<MacroPanel> {
  int mode = 0;
  @override
  Widget build(BuildContext context) {
    final rows = mode == 1 ? widget.stock : widget.eaten;
    final totals = <String, double>{}, counts = <String, int>{};
    for (final key in nutrients.keys) {
      for (final row in rows) {
        final num? value = mode == 1
            ? portionValue(row, key, row['qty'])
            : row[key == 'kcal' ? 'energy' : key];
        if (value == null) continue;
        totals[key] = (totals[key] ?? 0) + value;
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    final total = macros.keys.fold<double>(0, (n, k) => n + (totals[k] ?? 0));
    const colors = [Color(0xff2389d7), Color(0xffe6a423), Color(0xff1daf85)];
    final theme = Theme.of(context);
    return GroupPanel('Питание · БЖУ', Icons.restaurant_outlined, [
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final (i, label) in ['За период', 'В запасе'].indexed)
            ChoiceChip(
              showCheckmark: false,
              selected: mode == i,
              onSelected: (_) => setState(() => mode = i),
              label: Text(label),
            ),
        ],
      ),
      const SizedBox(height: 10),
      if (rows.isEmpty)
        Text(
          mode == 1
              ? 'В запасах пока нет продуктов.'
              : 'Пока нет съеденных порций за этот период.',
        )
      else if (totals.isEmpty)
        const Text('Нет данных о питании. Укажите БЖУ в карточке продукта.')
      else ...[
        Text(
          mode == 1 ? 'Во всех остатках' : 'Съедено за период',
          style: theme.textTheme.titleSmall,
        ),
        if (total > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Flex(
                direction: Axis.horizontal,
                children: [
                  for (final (i, k) in macros.keys.indexed)
                    if ((totals[k] ?? 0) > 0)
                      Expanded(
                        flex: 1 + (10000 * totals[k]! / total).round(),
                        child: Container(height: 12, color: colors[i]),
                      ),
                ],
              ),
            ),
          ),
        for (final (i, k) in nutrients.keys.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Flex(
              direction: Axis.horizontal,
              children: [
                if (i > 0)
                  CircleAvatar(radius: 5, backgroundColor: colors[i - 1])
                else
                  const Icon(Icons.local_fire_department_outlined, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(nutrients[k]!)),
                Flexible(
                  child: Text(
                    totals[k] == null
                        ? 'Нет данных'
                        : '${nutrientText(totals[k]!)} ${i == 0 ? 'ккал' : 'г'}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
        if (nutrients.keys.any((k) => counts[k] != rows.length))
          Text(
            'Учтены только известные значения. Полностью заполнены БЖУ у ${rows.where((r) => macros.keys.every((k) => r[k] != null)).length} из ${rows.length}.',
            style: theme.textTheme.bodySmall,
          ),
      ],
    ]);
  }
}
