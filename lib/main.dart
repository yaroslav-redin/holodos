import 'nutrition.dart';
import 'visual.dart';
import 'transfer_page.dart';
import 'mark.dart';
import 'dashboard.dart';
import 'barcode.dart';
import 'catalog.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'art.dart';
import 'reminders.dart';
import 'forms.dart';
import 'store.dart' hide Row;

typedef Item = Map<String, dynamic>;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) sqfliteFfiInit();
  final path = (await getApplicationSupportDirectory()).path;
  await catalog.init(path);
  runApp(
    Cold(
      await Store.open(
        Platform.isWindows ? databaseFactoryFfi : mobile.databaseFactory,
        '$path/cold.db',
      ),
    ),
  );
}

class Cold extends StatefulWidget {
  final Store store;
  const Cold(this.store, {super.key});
  @override
  State<Cold> createState() => _ColdState();
}

class _ColdState extends State<Cold> {
  int index = 0;
  bool dark = false;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    final row = (await widget.store.db.query('appearance')).firstOrNull;
    if (row != null && mounted) {
      setState(() {
        index = (row['accent'] as int).clamp(0, 4);
        dark = row['dark'] == 1;
      });
    }
  }

  Future<void> change(int color, bool mode) async {
    setState(() {
      index = color;
      dark = mode;
    });
    await widget.store.db.insert('appearance', {
      'id': 1,
      'accent': color,
      'dark': mode ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    builder: (context, child) {
      final media = MediaQuery.of(context);
      if (!Platform.isWindows || media.size.width < 600) return child!;
      final factor = (media.size.width / 4200 + 0.93).clamp(1.08, 1.25);
      return MediaQuery(
        data: media.copyWith(
          textScaler: media.textScaler.clamp(minScaleFactor: factor),
        ),
        child: child!,
      );
    },
    title: 'Холодос',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: appTheme(index, dark),
    home: Entrance(child: Home(widget.store)),
  );
}

class Home extends StatefulWidget {
  final Store store;
  const Home(this.store, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Store get s => widget.store;
  ColorScheme get palette => Theme.of(context).colorScheme;
  bool get night => palette.brightness == Brightness.dark;
  Future<void> transfer() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => TransferPage(s)),
    );
    if (result == null || !mounted) return;
    await load();
    if (mounted) notify(result);
  }

  void appearance() {
    final app = context.findAncestorStateOfType<_ColdState>()!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('Настройки', 24),
              const SizedBox(height: 14),
              GroupPanel('Основной цвет', Icons.palette_outlined, [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Тёмная тема'),
                  value: app.dark,
                  onChanged: (v) {
                    app.change(app.index, v);
                    update(() {});
                  },
                ),

                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final (i, e) in accents.entries.indexed)
                      ChoiceChip(
                        label: Text(e.key),
                        avatar: CircleAvatar(backgroundColor: e.value),
                        selected: app.index == i,
                        onSelected: (_) {
                          app.change(i, app.dark);
                          update(() {});
                        },
                      ),
                  ],
                ),
              ]),
              const CatalogPanel(),
              GroupPanel('Индикаторы срока', Icons.schedule, [
                for (final pair in [
                  (1, 'Сегодня или завтра'),
                  (3, '2–3 дня'),
                  (7, '4–7 дней'),
                  (8, 'Больше недели'),
                  (-1, 'Срок истёк'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 7,
                          backgroundColor: freshnessColor(pair.$1),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(pair.$2)),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const Text('Без кружка — срок неизвестен'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  int tab = 0;
  int? selected;
  String search = '', sort = 'Срок';
  String? filter;
  List<Item> lots = [], events = [];
  final reminders = Reminders();
  late final AppLifecycleListener lifecycle;
  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 3),
          content: Text(text),
        ),
      );
    }
  }

  Future<void> refreshAlarms() async {
    try {
      await reminders.sync(s);
    } catch (e) {
      debugPrint('Notifications: $e');
      notify(
        'Не удалось обновить напоминания. Проверьте разрешения и повторите через колокольчик.',
      );
    }
  }

  Future<void> settings() async {
    try {
      final days = await s.lead();
      final enabled = await reminders.allowed();
      if (!mounted) return;
      const options = [
        'В последний день',
        'За 1 день',
        'За 2 дня',
        'За 3 дня',
        'Выключить',
      ];
      final action = await choose(
        context,
        'Напоминания · ${days == null || !enabled ? 'выкл.' : options[days]}\nУтром в 09:00 и после истечения срока',
        options,
      );
      if (action == null) return;
      final value = options.indexOf(action);
      if (value != 4 && !await reminders.allowed(request: true)) {
        notify('Разрешите уведомления в настройках Android для «Холодоса».');
        return;
      }
      await s.setLead(value == 4 ? null : value);
      await reminders.sync(s);
      notify(
        value == 4
            ? 'Напоминания выключены'
            : 'Напоминания включены. Android может задерживать доставку.',
      );
    } catch (e) {
      debugPrint('Notifications: $e');
      notify('Не удалось настроить уведомления. Повторите попытку.');
    }
  }

  bool photos = false, downloading = false;
  Future<void> getImage(String code) async {
    setState(() => downloading = true);
    final client = http.Client();
    try {
      final data = await fetchProduct(code, client);
      if (data['image'] == null) {
        notify('В Open Food Facts нет доступного фото');
        return;
      }
      await s.db.insert('photos', {
        'code': code,
        'bytes': data['image'],
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await load();
    } catch (_) {
      notify('Не удалось получить фото. Проверьте сеть и код.');
    } finally {
      client.close();
      if (mounted) setState(() => downloading = false);
    }
  }

  Future<void> togglePhotos(bool value) async {
    setState(() => photos = value);
    await s.db.insert('display_mode', {
      'id': 1,
      'photos': value ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  late Timer timer;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) {
          setState(() {});
          refreshAlarms();
        }
      },
    );
    load();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    lifecycle.dispose();
    timer.cancel();
    super.dispose();
  }

  Future<void> load() async {
    unawaited(refreshAlarms());
    final mode = await s.db.query('display_mode');
    final pictures = {
      for (final p in await s.db.query('photos')) p['code']: p['bytes'],
    };
    Item attach(Item r) => {...r, 'image': pictures[r['barcode']]};
    final l = await s.db.query('lots', orderBy: 'id DESC');
    final e = await s.db.rawQuery(
      'SELECT events.*,lots.name,lots.unit,lots.icon,lots.barcode FROM events JOIN lots ON lot=lots.id WHERE undone=0 ORDER BY events.id DESC',
    );
    if (mounted) {
      setState(() {
        photos = mode.firstOrNull?['photos'] == 1;
        lots = l.map(attach).toList();
        events = e.map(attach).toList();
      });
    }
  }

  List<Item> get active => lots.where((r) => r['qty'] > 0).toList()
    ..sort(
      (a, b) =>
          (limit(a) ?? DateTime(9999)).compareTo(limit(b) ?? DateTime(9999)),
    );
  void go(int i, [String? location]) => setState(() {
    tab = i;
    filter = location;
    selected = null;
    search = '';
  });
  Future<void> add([Item? old]) async {
    final data = await entry(context, s, old);
    if (data == null) return;
    final count = data.remove('count');
    await s.add(data, count: count);
    await load();
    if (mounted) go(0);
  }

  Future<void> edit(Item r) async {
    final data = await entry(context, s, r, true);
    if (data == null) return;
    data.remove('count');
    try {
      if (data['erase'] == true) {
        await s.eraseLot(r['id']);
        if (!mounted) return;
        setState(() => selected = null);
        await load();
        if (mounted) notify('Товар удалён');
        return;
      }
      await s.edit(r['id'], data);
      await load();
      notify('Изменения сохранены');
    } on StateError catch (e) {
      notify(e.message);
    }
  }

  Future<void> modify(Item r, Item values) async {
    await s.db.update('lots', values, where: 'id=?', whereArgs: [r['id']]);
    await load();
  }

  Future<void> consume(Item r, bool loss) async {
    final n = await portion(context, r, loss, photos: photos);
    if (n == null || !mounted) return;
    final reason = loss
        ? await choose(context, 'Причина', [
            'Порча',
            'Избыток',
            'Забыли',
            'Другое',
          ])
        : null;
    if (loss && reason == null) return;
    final id = await s.take(r['id'], n, loss ? 'loss' : 'eat', reason);
    await load();
    if (!mounted) return;
    if (n == r['qty']) setState(() => selected = null);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          content: Text('Списано ${amount(n, r['unit'])}'),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () async {
              await s.undo(id);
              await load();
            },
          ),
        ),
      );
  }

  Widget title(String t, [double size = 30]) => Text(
    t,
    style: TextStyle(
      fontSize: size,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
    ),
  );
  Widget get line =>
      const Divider(height: 24, color: Color(0xffdce5e3), thickness: .8);
  String state(Item r) => status(r, s.now());
  String deadline(Item r) {
    final end = limit(r);
    if (end == null) return 'Не указан';
    return end.hour == 0 && end.minute == 0
        ? readable(end.subtract(const Duration(microseconds: 1)))
        : readable(end, time: true);
  }

  Widget item(Item r) {
    final days = remainingDays(r, s.now());
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.outlineVariant)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 1,
            vertical: 3,
          ),
          horizontalTitleGap: 10,
          leading: marked(r, s.now(), 46, photos: photos),
          title: Text(
            r['name'],
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("${amount(r['qty'], r['unit'])} · ${r['place']}"),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(deadline(r), style: const TextStyle(fontSize: 13)),
                  if (days != null) DayPill(days),
                ],
              ),
            ],
          ),
          onTap: () => setState(() => selected = r['id']),
        ),
      ),
    );
  }

  bool get desktop =>
      Platform.isWindows && MediaQuery.sizeOf(context).width >= 600;
  double get shelfCell {
    if (!desktop) return 48;
    final size = MediaQuery.sizeOf(context);
    final byHeight = ((size.height - 508) / 4).clamp(64.0, 112.0);
    return byHeight.clamp(48.0, (size.width - 110) / 6.0);
  }

  Widget shelf(String place) {
    final wood = place == places[5];
    final rows = active.where((r) => r['place'] == place).toList();
    return DragTarget<Item>(
      onAcceptWithDetails: (d) => modify(d.data, {'place': place}),
      builder: (c, hover, _) => Container(
        foregroundDecoration: ShelfTrim(places.indexOf(place), night),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: hover.isNotEmpty
                ? const [Color(0xffa5ddc5), Color(0xffd4f7e3)]
                : wood
                ? const [
                    Color(0xff754327),
                    Color(0xffad6c40),
                    Color(0xff92532e),
                  ]
                : night && place == places.first
                ? const [Color(0xff244058), Color(0xff395d7a)]
                : night
                ? [palette.surfaceContainerHighest, palette.surfaceContainer]
                : place == places.first
                ? const [Color(0xffa5cad9), Color(0xffedf8ff)]
                : const [
                    Color(0xffafc6c1),
                    Color(0xfff6fbf4),
                    Color(0xffd1e2dd),
                  ],
          ),
          borderRadius: BorderRadius.circular(9),
          border: Border(
            bottom: BorderSide(
              width: 4,
              color: wood ? const Color(0xff5b331e) : const Color(0xffb3c9c8),
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x35244141),
              blurRadius: 3,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (c, b) {
            final cell = shelfCell;
            final cap =
                (b.maxWidth / cell).floor().clamp(1, 8) *
                (place == places[4] ? 3 : 1);
            final visible = rows.length > cap ? cap - 1 : rows.length;
            return Column(
              children: [
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => go(1, place),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(
                      place,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: desktop ? 14 : 12,
                        color: (wood || night) && hover.isEmpty
                            ? Colors.white
                            : const Color(0xff446162),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (rows.isEmpty)
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: Size(48, cell)),
                    onPressed: () => go(1, place),
                    child: Icon(
                      [
                        Icons.ac_unit,
                        Icons.shelves,
                        Icons.shelves,
                        Icons.eco_outlined,
                        Icons.door_sliding_outlined,
                        Icons.inventory_2_outlined,
                      ][places.indexOf(place)],
                      color: wood
                          ? const Color(0xffffd6aa)
                          : const Color(0xff91aaa9),
                    ),
                  )
                else
                  Wrap(
                    children: [
                      for (final r in rows.take(visible))
                        LongPressDraggable<Item>(
                          data: r,
                          feedback: marked(
                            r,
                            s.now(),
                            cell + 8,
                            photos: photos,
                          ),
                          child: IconButton(
                            tooltip: r['name'],
                            onPressed: () => setState(() => selected = r['id']),
                            iconSize: cell - 4,
                            icon: marked(r, s.now(), cell - 4, photos: photos),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints.tightFor(
                              width: cell,
                              height: cell,
                            ),
                          ),
                        ),
                      if (rows.length > visible)
                        SizedBox(
                          width: cell,
                          height: cell,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () => go(1, place),
                            child: Text('+${rows.length - visible}'),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget fridge() {
    Widget shell(Widget child, {bool door = false}) => Container(
      padding: EdgeInsets.fromLTRB(door ? 7 : 10, 12, door ? 7 : 10, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(door ? 14 : 18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: night
              ? [
                  palette.surfaceContainerHighest,
                  palette.surface,
                  palette.surfaceContainerHigh,
                ]
              : [
                  Colors.white,
                  palette.primaryContainer.withAlpha(130),
                  palette.primary.withAlpha(75),
                ],
        ),
        border: Border.all(color: const Color(0xffb1c8c8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26254040),
            offset: Offset(2, 8),
            blurRadius: 14,
          ),
          BoxShadow(color: Color(0xff91afae), offset: Offset(0, 4)),
        ],
      ),
      child: child,
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: desktop ? 930 : 430),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 7,
                child: shell(
                  Column(
                    children: [
                      for (final place in places.take(4)) ...[
                        shelf(place),
                        if (place != places[3])
                          Container(
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.white, Color(0xffb7cfce)],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              Column(
                children: [
                  for (final gap in [145.0, 65.0]) ...[
                    Container(
                      width: 8,
                      height: 11,
                      color: const Color(0xffa1b3b0),
                    ),
                    SizedBox(height: gap),
                  ],
                ],
              ),
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    shell(
                      Column(
                        children: [
                          Container(
                            width: 26,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xff8babaa),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                height: desktop ? 3 * shelfCell + 30 : 172,
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: LinearGradient(
                                      colors: night
                                          ? [
                                              palette.surfaceContainer,
                                              palette.surfaceContainerHighest,
                                              palette.surfaceContainer,
                                            ]
                                          : const [
                                              Color(0xffb8cfce),
                                              Color(0xffecf4f3),
                                              Color(0xffcbdedb),
                                            ],
                                    ),
                                  ),
                                ),
                              ),
                              shelf(places[4]),
                            ],
                          ),
                        ],
                      ),
                      door: true,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xffb47749),
                            Color(0xffedb680),
                            Color(0xffb57746),
                            Color(0xffd69a65),
                          ],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xff73452d),
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: shelf(places[5]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> home() {
    final a = active,
        soon = a
            .where(
              (r) => !['Истёк', 'В запасе', 'Неизвестно'].contains(state(r)),
            )
            .length;
    final n = a.map((r) => r['name'].toString().toLowerCase()).toSet().length;
    final bad = a.where((r) => state(r) == 'Истёк').length;
    final word = n % 100 >= 11 && n % 100 <= 14
        ? 'продуктов'
        : n % 10 == 1
        ? 'продукт'
        : n % 10 >= 2 && n % 10 <= 4
        ? 'продукта'
        : 'продуктов';
    return [
      Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: title('Холодос')),
            ),
          ),
          IconButton(
            tooltip: 'Перенос запасов',
            icon: const Icon(Icons.sync_alt_rounded),
            onPressed: transfer,
          ),
          IconButton(
            tooltip: 'Настройки',
            onPressed: appearance,
            icon: const Icon(Icons.settings_outlined),
          ),
          if (Platform.isAndroid)
            IconButton(
              tooltip: 'Напоминания',
              onPressed: settings,
              icon: const Icon(Icons.notifications_outlined),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  '$n $word',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'До 3 дней · $soon',
                  style: TextStyle(
                    color: palette.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (bad > 0)
              TextButton.icon(
                onPressed: () => go(1, 'Истёк'),
                icon: Icon(Icons.warning_amber_rounded, color: palette.error),
                label: Text(
                  'Срок истёк · $bad',
                  style: TextStyle(color: palette.error),
                ),
              ),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.category_outlined),
                  label: Text('Иконки'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.photo_outlined),
                  label: Text('Фото'),
                ),
              ],
              showSelectedIcon: false,
              selected: {photos},
              onSelectionChanged: (v) => togglePhotos(v.single),
            ),
          ],
        ),
      ),
      const SizedBox(height: 4),
      fridge(),
      const SizedBox(height: 20),
      if (a.isEmpty) ...[
        title('На полках пусто', 22),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => add(),
          child: const Text('Добавить продукт'),
        ),
      ],

      if (a.any((r) => limit(r) != null && state(r) != 'Истёк'))
        title('Съесть первым', 23),
      ...a
          .where((r) => limit(r) != null && state(r) != 'Истёк')
          .take(3)
          .map(item),
    ];
  }

  List<Widget> inventory() {
    String norm(String v) => v.toLowerCase().replaceAll('ё', 'е');
    final rows = active
        .where(
          (r) =>
              (filter == null || filter == r['place'] || filter == state(r)) &&
              norm(search).split(' ').every(norm(r['name']).contains),
        )
        .toList();
    if (sort == 'Название') {
      rows.sort((a, b) => norm(a['name']).compareTo(norm(b['name'])));
    }
    if (sort == 'Цена') {
      rows.sort((a, b) => (b['cost'] ?? -1).compareTo(a['cost'] ?? -1));
    }
    return [
      title('Запасы'),
      const SizedBox(height: 14),
      Frost(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: ValueKey(filter),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Поиск',
                ),
                onChanged: (v) => setState(() => search = v),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.tune),
                    onPressed: () async {
                      final p = await choose(context, 'Фильтр', [
                        'Все',
                        ...places,
                        'Истёк',
                        'Сегодня',
                        'Завтра',
                        '2 дня',
                        '3 дня',
                        'В запасе',
                        'Неизвестно',
                      ]);
                      if (p != null && mounted) go(1, p == 'Все' ? null : p);
                    },
                    label: Text(filter ?? 'Все'),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.sort),
                    onPressed: () async {
                      final v = await choose(context, 'Сортировка', [
                        'Срок',
                        'Цена',
                        'Название',
                      ]);
                      if (v != null && mounted) setState(() => sort = v);
                    },
                    label: Text(sort),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        const GroupPanel('Здесь пока пусто', Icons.search_off, [
          Text('Проверьте запрос или выберите другой фильтр.'),
        ])
      else
        Text(
          'Упаковок · ${rows.length}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ...rows.map(item),
    ];
  }

  List<Widget> card(Item r) {
    final String u = r['unit'];
    final liquid = ['л', 'мл'].contains(u);
    final days = remainingDays(r, s.now());
    final ratio = r['qty'] / r['initial'];
    final text = Theme.of(context).textTheme;
    final opened = r['opened'] != null;
    final info = markInfo(r);
    final image = r['image'];
    Future<void> icon() async {
      final choice = await pickFoodIcon(context, r['name'], r['icon']);
      if (choice != null && mounted) {
        await modify(r, {'icon': choice.isEmpty ? null : choice});
      }
    }

    Widget fact(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 10,
        runSpacing: 3,
        children: [
          Text(label, style: TextStyle(color: palette.onSurfaceVariant)),
          Text(value, style: text.titleSmall),
        ],
      ),
    );
    return [
      Row(
        children: [
          BackButton(onPressed: () => setState(() => selected = null)),
          Expanded(child: title("Продукт", 20)),
          TextButton.icon(
            onPressed: () => edit(r),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Редактировать'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Frost(
        tint: Color.alphaBlend(
          palette.primary.withAlpha(night ? 28 : 18),
          palette.surface,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: image == null
                          ? icon
                          : () => showDialog<void>(
                              context: context,
                              builder: (c) => AlertDialog(
                                scrollable: true,
                                content: photoPanel(image),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c),
                                    child: const Text('Закрыть'),
                                  ),
                                ],
                              ),
                            ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: productArt(r, 72, true),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title(r['name'], 22),
                        if (days != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: DayPill(days),
                          ),
                        if ((r['brand'] ?? '').toString().trim().isNotEmpty)
                          Text(
                            r['brand'],
                            style: text.bodyMedium?.copyWith(
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          r['place'],
                          style: text.labelLarge?.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: icon,
                    icon: image == null
                        ? const Icon(Icons.draw_outlined, size: 18)
                        : sprite(r['icon'] ?? r['name'], 28),
                    label: const Text('Сменить иконку'),
                  ),
                  if (image == null && r['barcode'] != null)
                    TextButton.icon(
                      onPressed: downloading
                          ? null
                          : () => getImage(r['barcode']),
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: Text(downloading ? 'Загрузка…' : 'Загрузить фото'),
                    ),
                ],
              ),
              if (image != null)
                Text(
                  'Фото · Open Food Facts · CC BY-SA',
                  textAlign: TextAlign.center,
                  style: text.labelSmall,
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      GroupPanel('Остаток', Icons.pie_chart_outline, [
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              "${amount(r['qty'], u)} из ${amount(r['initial'], u)}",
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text('${(ratio * 100).round()}%', style: text.titleSmall),
          ],
        ),
        const SizedBox(height: 9),
        LinearProgressIndicator(
          value: ratio,
          minHeight: 9,
          borderRadius: BorderRadius.circular(12),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: () => consume(r, false),
                child: Text(liquid ? 'Выпить' : 'Съесть'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor: palette.error,
                  backgroundColor: palette.error.withAlpha(17),
                  side: BorderSide.none,
                ),
                onPressed: () => consume(r, true),
                child: const Text('Выбросить'),
              ),
            ),
          ],
        ),
      ]),
      GroupPanel(
        'Пищевая ценность · на ${foodBasis(u)}',
        Icons.restaurant_outlined,
        [
          if (nutrients.keys.any((key) => r[key] != null))
            LayoutBuilder(
              builder: (context, b) => Wrap(
                runSpacing: 10,
                children: [
                  for (final entry in nutrients.entries)
                    SizedBox(
                      width: b.maxWidth / (b.maxWidth < 270 ? 2 : 4),
                      child: Column(
                        children: [
                          Text(
                            r[entry.key] == null
                                ? '—'
                                : nutrientText(r[entry.key]) +
                                      (entry.key == 'kcal' ? '' : ' г'),
                            style: text.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            entry.key == 'kcal' ? 'ккал' : entry.value,
                            style: text.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (macroSummary(r).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text("В остатке · ${macroSummary(r, qty: r['qty'])}"),
            ),
          TextButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(
              foodDescription(r).isEmpty ? 'Указать КБЖУ' : 'Изменить КБЖУ',
            ),
            onPressed: () async {
              final values = await editFood(
                context,
                nutritionOf(r),
                u,
                r['barcode'],
              );
              if (mounted && values != null) await modify(r, values);
            },
          ),
        ],
      ),
      GroupPanel('Срок годности', Icons.event_available_outlined, [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              deadline(r),
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (days != null) DayPill(days),
          ],
        ),
        if (r['starts'] != null)
          fact('Дата изготовления', displayDate(r['starts'])),
        if (r['duration'] != null)
          fact('Срок хранения', "${r['duration']} ${r['period']}"),
        if (opened && r['hours'] != null && r['expiry'] != null)
          fact('На упаковке', displayDate(r['expiry'])),
        if (days == null)
          TextButton(
            onPressed: () => edit(r),
            child: const Text('Указать дату'),
          ),
      ]),
      GroupPanel('Хранение', Icons.kitchen_outlined, [
        fact('Место', r['place']),
        fact('Упаковка', opened ? 'Открыта' : 'Закрыта'),
        if (opened)
          fact(
            'Вскрыта',
            readable(DateTime.parse(r['opened']).toLocal(), time: true),
          ),
        if (r['hours'] != null) fact('После вскрытия', "${r['hours']} ч"),
        const SizedBox(height: 8),
        if (!opened)
          OutlinedButton.icon(
            onPressed: () =>
                modify(r, {'opened': s.now().toUtc().toIso8601String()}),
            icon: const Icon(Icons.lock_open_outlined),
            label: const Text('Вскрыть упаковку'),
          ),
        OutlinedButton.icon(
          onPressed: () async {
            final p = await choose(context, 'Переместить', places);
            if (p != null) await modify(r, {'place': p});
          },
          icon: const Icon(Icons.drive_file_move_outline),
          label: const Text('Переместить'),
        ),
      ]),
      if (r['price'] != null)
        GroupPanel('Параметры', Icons.tune, [
          if (r['price'] != null) fact('Цена упаковки', money(r['price'])),
          if (r['cost'] != null && r['qty'] != r['initial'])
            fact('Стоимость остатка', money(r['cost'])),
        ]),
      Frost(
        child: ExpansionTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Дополнительные сведения'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fact('Покупка', readable(DateTime.parse(r['bought']).toLocal())),
            if (r['barcode'] != null)
              SelectableText("Штрихкод · ${r['barcode']}"),
            if (info.isNotEmpty) SelectableText(info),
          ],
        ),
      ),
      const SizedBox(height: 14),
      OutlinedButton.icon(
        icon: const Icon(Icons.add_shopping_cart),
        onPressed: () => add(r),
        label: const Text('Повторить покупку'),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: palette.error),
        icon: const Icon(Icons.delete_forever_outlined),
        label: const Text('Удалить безвозвратно'),
        onPressed: () async {
          final yes = await confirmErase(context, r);
          if (yes != true || !mounted) return;
          await s.eraseLot(r['id']);
          if (!mounted) return;
          setState(() => selected = null);
          await load();
          if (mounted) notify('Товар удалён');
        },
      ),
    ];
  }

  ReportTab reportTab = ReportTab.stock;
  Span span = Span.month;
  DateTimeRange? customRange;
  List<Widget> report(bool grave) {
    final now = s.now();
    final range = periodRange(grave ? Span.month : span, now, customRange);
    final current = events.where((r) => inPeriod(r['stamp'], range));
    final eaten = current.where((r) => r['kind'] == 'eat');
    final losses = current.where((r) => r['kind'] == 'loss');
    final reasons = <String, int>{};
    int priced = 0, sum = 0;
    for (final e in losses) {
      final String reason = e['reason'] ?? 'Без причины';
      reasons.update(reason, (n) => n + 1, ifAbsent: () => 1);
      if (e['cost'] != null) {
        priced++;
        sum += e['cost'] as int;
      }
    }
    final history = grave ? events.where((r) => r['kind'] == 'loss') : current;
    return [
      title(grave ? 'Кладбище' : 'Статистика'),
      const SizedBox(height: 16),
      if (grave) ...[
        Frost(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      sprite('@sad', 108),
                      Container(
                        width: 98,
                        height: 120,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: night
                              ? palette.surfaceContainerHighest
                              : const Color(0xffcdd4ce),
                          border: Border.all(
                            width: 1,
                            color: const Color(0xffb5c3c4),
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(42),
                          ),
                        ),
                        child: history.isEmpty
                            ? const Icon(Icons.spa_outlined, size: 44)
                            : productArt(history.first, 68, photos),
                      ),
                    ],
                  ),
                ),

                if (history.isNotEmpty)
                  Center(
                    child: Text(
                      "Последнее списание · ${history.first['name']}",
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Frost(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${months[now.month - 1]} · ${now.year}',
                  style: TextStyle(
                    color: palette.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                title(
                  losses.isEmpty
                      ? 'В этом месяце без потерь'
                      : 'Списаний за месяц: ${losses.length}',
                  22,
                ),
                if (priced > 0) Text('Потери · ${money(sum)}'),
                if (priced > 0 && priced < losses.length)
                  Text(
                    'Цена известна для $priced из ${losses.length} списаний',
                  ),
                if (priced == 0 && losses.isNotEmpty)
                  const Text('Цены не указаны'),
                for (final entry in reasons.entries) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text(entry.key)),
                      Text('${entry.value}'),
                    ],
                  ),
                  const SizedBox(height: 5),
                  LinearProgressIndicator(
                    value: entry.value / losses.length,
                    color: night
                        ? const Color(0xffdfad8d)
                        : const Color(0xffae7554),
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),

                    backgroundColor: palette.surfaceContainerHighest,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ] else ...[
        ReportControls(
          tab: reportTab,
          span: span,
          now: now,
          range: range,
          onTab: (v) => setState(() => reportTab = v),
          onSpan: (v, r) => setState(() {
            span = v;
            customRange = r;
          }),
        ),
        Dashboard(
          tab: reportTab,
          stock: active,
          purchases: lots.where((r) => inPeriod(r['bought'], range)).toList(),
          eaten: eaten.toList(),
          losses: losses.toList(),
          now: s.now(),
        ),
      ],
      if (grave || reportTab == ReportTab.stock) ...[
        title(grave ? 'История потерь' : 'История за период', 21),
        if (history.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Frost(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Списаний пока нет'),
              ),
            ),
          ),
        for (final e in history)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Frost(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                leading: grave
                    ? Container(
                        width: 52,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              palette.surfaceContainerHighest,
                              palette.outlineVariant,
                            ],
                          ),
                          border: Border.all(color: palette.outlineVariant),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(26),
                            bottom: Radius.circular(4),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: palette.outline,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: productArt(e, 36, photos),
                      )
                    : productArt(e, 48, photos),
                title: Text(
                  e['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(readable(DateTime.parse(e['stamp']).toLocal())),
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(amount(e['qty'], e['unit'])),
                        if (e['cost'] != null) Text(money(e['cost'])),
                      ],
                    ),
                    if (macroSummary(e).isNotEmpty) Text(macroSummary(e)),
                    Text(
                      e['reason'] ??
                          (e['kind'] == 'loss' ? 'Без причины' : 'Съедено'),
                      style: TextStyle(
                        color: e['kind'] == 'loss'
                            ? palette.error
                            : palette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                onTap: () async {
                  if (await choose(context, e['name'], [
                        'Отменить списание',
                        'Закрыть',
                      ]) ==
                      'Отменить списание') {
                    await s.undo(e['id']);
                    await load();
                  }
                },
              ),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final wide = !Platform.isWindows && MediaQuery.sizeOf(context).width >= 900;
    Widget centered(Widget child, double maximum) => Platform.isWindows
        ? Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maximum),
              child: child,
            ),
          )
        : child;
    final current = active.where((r) => r['id'] == selected).firstOrNull;
    Widget page(List<Widget> children, String key) => ListView(
      key: ValueKey(key),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: children,
    );
    final body = current != null
        ? card(current)
        : tab == 0 && !wide
        ? home()
        : tab <= 1
        ? inventory()
        : report(tab == 4);
    const labels = ['Домой', 'Запасы', 'Добавить', 'Статистика', 'Кладбище'];
    const icons = [
      Icons.kitchen_outlined,
      Icons.view_list_outlined,
      Icons.add,
      Icons.bar_chart,
      Icons.grass,
    ];
    final buttons = [
      for (int i = 0; i < 5; i++)
        IconButton(
          tooltip: labels[i],
          style: i == 2
              ? IconButton.styleFrom(
                  backgroundColor: palette.primary == lightAccents[3]
                      ? accents.values.elementAt(3)
                      : palette.primary,
                  foregroundColor: palette.primary == lightAccents[3]
                      ? ink
                      : palette.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                )
              : IconButton.styleFrom(
                  backgroundColor: i == tab
                      ? palette.primaryContainer
                      : Colors.transparent,
                  foregroundColor: i == tab
                      ? palette.primary
                      : palette.onSurfaceVariant,
                ),
          onPressed: () {
            if (i == 2) {
              add();
            } else {
              go(i);
            }
          },
          icon: i == 2 || wide
              ? Icon(icons[i], size: desktop ? 32 : 26)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icons[i], size: desktop ? 29 : 22),
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: desktop ? 13 : 10,
                        fontWeight: i == tab
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        ),
    ];
    return PopScope(
      canPop: current == null && tab == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) {
          if (current != null) {
            setState(() => selected = null);
          } else {
            go(0);
          }
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(color: palette.surface),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Row(
              children: [
                if (wide) ...[
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: buttons,
                  ),
                  Expanded(child: page(home(), 'home')),
                  const VerticalDivider(),
                ],
                Expanded(
                  child: centered(page(body, '$tab-$selected-$filter'), 980),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : SafeArea(
                  child: centered(
                    Padding(
                      padding: EdgeInsets.zero,
                      child: Frost(
                        blur: true,
                        radius: 28,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (final button in buttons)
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: button,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    680,
                  ),
                ),
        ),
      ),
    );
  }
}
