import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'store.dart' hide Row;
import 'transfer.dart';
import 'visual.dart';

class TransferPage extends StatefulWidget {
  final Store store;
  const TransferPage(this.store, {super.key});
  @override
  State<TransferPage> createState() => _TransferState();
}

String _encode(FridgeCopy copy) => copy.encode();

class _TransferState extends State<TransferPage> {
  bool busy = false, history = false, update = false;
  String message = '';
  ImportPlan? plan;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await task();
    } on FormatException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Не удалось выполнить перенос. Проверьте файл и доступ к нему.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (scroll.hasClients) scroll.jumpTo(0);
      }
    }
  }

  Future<void> export(bool file) => run(() async {
    final copy = await FridgeCopy.capture(
      widget.store,
      history: history,
      images: file,
    );
    if (copy.items.isEmpty) {
      message = 'Нет упаковок для переноса.';
      return;
    }
    final text = await compute(_encode, copy);
    if (!mounted) return;
    if (file) {
      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Сохранить копию запасов',
        fileName: 'holodos-${day(widget.store.now())}.txt',
        bytes: utf8.encode(text),
      );
      if (result != null) {
        message =
            'Файл сохранён. Упаковок · ${copy.items.length}, фото · ${copy.photos.length}.';
      }
    } else {
      if (text.length > 200000) {
        message = 'Для такой большой копии используйте файл.';
        return;
      }
      await Clipboard.setData(ClipboardData(text: text));
      message =
          'Скопировано упаковок · ${copy.items.length}. Отправьте весь текст себе и скопируйте его на втором устройстве.${text.length > 4000 ? ' Если текст обрезается, используйте файл.' : ''}';
    }
  });

  Future<void> read(bool file) => run(() async {
    String? text;
    if (file) {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Открыть копию Холодоса',
        type: FileType.any,
        withData: false,
      );
      if (result == null) return;
      final path = result.files.single.path;
      if (path == null) {
        throw const FormatException('Не удалось открыть выбранный файл.');
      }
      final source = File(path);
      if (await source.length() > 2 * maxTransfer) {
        throw const FormatException('Слишком большой файл.');
      }
      text = await source.readAsString();
    } else {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    }
    if (text == null || text.trim().isEmpty) {
      message = 'Скопируйте текст из Холодоса на этом устройстве.';
      return;
    }
    final copy = await compute(FridgeCopy.decode, text);
    if (!mounted) return;
    plan = await copy.preview(widget.store);
    update = false;
  });

  Future<void> importCopy(ImportPlan preview) => run(() async {
    await preview.apply(widget.store, update: update);
    if (mounted) {
      Navigator.pop(
        context,
        'Добавлено · ${preview.added.length}, обновлено · ${update ? preview.changed.length : 0}, фото · ${preview.missingPhotos.length}',
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget action(String label, IconData icon, VoidCallback call) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        onPressed: busy ? null : call,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Перенос запасов')),
        body: SafeArea(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primaryContainer.withAlpha(135),
                  colors.surfaceContainerLow,
                ],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: LinearProgressIndicator(),
                      ),
                    if (message.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          message,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    if (p == null) ...[
                      GroupPanel('Отправить', Icons.upload_outlined, [
                        const Text(
                          'Запасы со всех полок, сроки и списания этих упаковок. Для переноса фотографий выберите файл.',
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Включить законченные упаковки'),
                          subtitle: const Text(
                            'Для переноса всей истории и статистики',
                          ),
                          value: history,
                          onChanged: busy
                              ? null
                              : (v) => setState(() => history = v),
                        ),
                        FilledButton.icon(
                          onPressed: busy ? null : () => export(false),
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('Скопировать запасы'),
                        ),
                        action(
                          'Сохранить файл с фото',
                          Icons.save_alt,
                          () => export(true),
                        ),
                      ]),
                      GroupPanel('Получить', Icons.download_outlined, [
                        const Text(
                          'Скопируйте полученный текст или откройте файл. Сначала вы увидите список изменений.',
                        ),
                        action(
                          'Вставить из буфера',
                          Icons.content_paste,
                          () => read(false),
                        ),
                        action(
                          'Открыть файл',
                          Icons.folder_open_outlined,
                          () => read(true),
                        ),
                      ]),
                      const Text(
                        'Перенос выполняется вручную. Буфер телефона и компьютера может быть раздельным. Копия содержит данные покупок и маркировки без шифрования. Передавайте её только себе.',
                      ),
                    ] else ...[
                      GroupPanel('Проверка копии', Icons.fact_check_outlined, [
                        Text(readable(p.copy.created.toLocal(), time: true)),
                        const SizedBox(height: 8),
                        Text('Новых упаковок · ${p.added.length}'),
                        Text('Отличаются · ${p.changed.length}'),
                        Text(
                          'Уже совпадают · ${p.copy.items.length - p.added.length - p.changed.length}',
                        ),
                        Text('Новых фото · ${p.missingPhotos.length}'),
                        if (p.changed.isNotEmpty)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Обновить отличающиеся'),
                            subtitle: const Text(
                              'Данные и история этих упаковок будут заменены данными из копии. Остальные покупки сохранятся.',
                            ),
                            value: update,
                            onChanged: busy
                                ? null
                                : (v) => setState(() => update = v),
                          ),
                        const SizedBox(height: 12),
                        if (p.added.isNotEmpty ||
                            update ||
                            p.missingPhotos.isNotEmpty)
                          FilledButton(
                            onPressed: busy ? null : () => importCopy(p),
                            child: Text(
                              update ? 'Добавить и обновить' : 'Импортировать',
                            ),
                          )
                        else
                          Text(
                            p.changed.isEmpty
                                ? 'Все данные уже на устройстве'
                                : 'Нет новых упаковок',
                          ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() => plan = null),
                          child: const Text('Назад'),
                        ),
                      ]),
                      for (final group in [
                        (p.changed, 'Отличаются'),
                        (p.added, 'Новые упаковки'),
                      ])
                        if (group.$1.isNotEmpty) ...[
                          Text(group.$2, style: theme.textTheme.titleMedium),
                          for (final entry in group.$1)
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 6),
                              child: Frost(
                                child: ListTile(
                                  leading: productArt(entry.lot, 40, false),
                                  title: Text(entry.lot['name']),
                                  subtitle: Text(
                                    "${amount(entry.lot['qty'], entry.lot['unit'])} · ${entry.lot['place']}${entry.lot['expiry'] == null ? '' : '\nГоден до ${displayDate(entry.lot['expiry'])}'}",
                                  ),
                                ),
                              ),
                            ),
                        ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
