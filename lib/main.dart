import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'session_store.dart';
import 'palette.dart';
import 'planner_store.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud.dart';
import 'backend.dart';
import 'trends.dart';

const names = [
  'Overview',
  'Tasks',
  'Habits',
  'Goals',
  'Journal',
  'Metrics',
  'Check-in',
  'Insights',
];
const icons = [
  Icons.space_dashboard_outlined,
  Icons.check_circle_outline,
  Icons.repeat_rounded,
  Icons.track_changes,
  Icons.auto_stories_outlined,
  Icons.equalizer,
  Icons.wb_sunny_outlined,
];
String keyOf(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
DateTime shift(DateTime d, int by) => DateTime(d.year, d.month, d.day + by);
typedef Item = Map<String, dynamic>;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL', defaultValue: projectUrl),
      token = String.fromEnvironment(
        'SUPABASE_ANON_KEY',
        defaultValue: clientKey,
      );
  if (url.isNotEmpty && token.isNotEmpty) {
    await Supabase.initialize(
      url: url,
      publishableKey: token,
      authOptions: FlutterAuthClientOptions(
        localStorage: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? AndroidSessions(
                'sb-${Uri.parse(url).host.split('.').first}-auth-token',
              )
            : null,
      ),
    );
  }
  runApp(const AskesisApp(cloud: url != '' && token != ''));
}

class AskesisApp extends StatelessWidget {
  final bool cloud;
  const AskesisApp({super.key, this.cloud = false});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Akesis',
    debugShowCheckedModeBanner: false,
    theme: nightTheme(),
    home: cloud
        ? CloudGate(
            builder: (id, exit) =>
                Desk(key: ValueKey(id), user: id, exitGuest: exit),
          )
        : const Desk(),
  );
}

class Desk extends StatefulWidget {
  final PlannerStore? store;
  final String? user;
  final int initial;
  final VoidCallback? exitGuest;
  const Desk({
    super.key,
    this.user,
    this.store,
    this.exitGuest,
    this.initial = 0,
  });
  @override
  State<Desk> createState() => _DeskState();
}

class _DeskState extends State<Desk> {
  late int page = widget.initial;
  DateTime day = DateTime.now();
  String get date => keyOf(day);
  List<Item> items = [];
  bool loading = true, saving = false, failed = false;
  int revision = 0;
  final scroll = ScrollController();
  late final PlannerStore store =
      widget.store ??
      (widget.user == null
          ? GuestStore()
          : CloudStore(Supabase.instance.client, widget.user!));
  bool editing = false, reading = false, offline = false, active = true;
  int epoch = 0;
  Timer? poll;
  AppLifecycleListener? listener;
  @override
  void dispose() {
    poll?.cancel();
    listener?.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(load());
    if (widget.user != null) {
      poll = Timer.periodic(const Duration(seconds: 10), (_) => pull());
      listener = AppLifecycleListener(
        onResume: () {
          active = true;
          unawaited(pull());
        },
        onHide: () => active = false,
      );
    }
  }

  Future<void> load() async {
    try {
      final result = await store.read(null);
      if (!mounted) return;
      setState(() {
        items = result!.rows;
        revision = result.version;
        loading = false;
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> pull() async {
    if (!mounted ||
        loading ||
        reading ||
        saving ||
        editing ||
        !active ||
        widget.user == null)
      return;
    reading = true;
    final seen = epoch;
    try {
      final next = await store.read(revision);
      if (!mounted || seen != epoch || editing || saving) return;
      if (next != null || offline)
        setState(() {
          if (next != null && next.version > revision) {
            items = next.rows;
            revision = next.version;
          }
          offline = false;
        });
    } catch (_) {
      if (mounted && seen == epoch) setState(() => offline = true);
    } finally {
      reading = false;
    }
  }

  Future<void> change(VoidCallback action) async {
    if (saving || !mounted) return;
    epoch++;
    final before = jsonEncode(items);
    setState(() {
      action();
      saving = true;
    });
    try {
      final updated = await store.save(revision, items);
      if (mounted)
        setState(() {
          revision = updated;
          offline = false;
        });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        items = (jsonDecode(before) as List).cast<Item>();
        offline = widget.user != null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Change not saved. Check the latest version before retrying.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
    if (offline && !editing) await pull();
  }

  void go(int p) {
    setState(() => page = p);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void select(DateTime d) => setState(() => day = d);
  List<Item> rows(int p) => items
      .where(
        (e) =>
            e['type'] == p &&
            (p == 3 ||
                (p == 2 ? e['day'].compareTo(date) <= 0 : e['day'] == date)),
      )
      .toList();
  bool done(Item e, String d) => (e['checks'] as List).contains(d);
  void toggle(Item e, String d) => change(() {
    final a = e['checks'] as List;
    if (!a.remove(d)) a.add(d);
  });
  Item item(int p, String title, [String note = '']) => {
    'type': p,
    'title': title,
    'note': note,
    'day': date,
    'checks': <String>[],
    'progress': 0,
  };
  void example() => change(() {
    final start = items.length;
    items.addAll([
      item(1, 'Plan the next sprint', 'High')..['checks'] = [date],
      item(1, 'Review portfolio sketches', 'Medium'),
      item(1, 'Pick up fresh groceries', 'Low'),
      item(1, 'Call home', 'Medium'),
      item(3, 'Read 24 books')..['progress'] = 42,
      item(5, 'Sleep', '7.5 h'),
      item(4, 'Morning pages', 'What deserves more of my attention this week?'),
    ]);
    for (final title in ['Morning walk', 'Read 20 pages', 'Meditate']) {
      final h = item(2, title)..['day'] = keyOf(shift(day, -7));
      for (int i = 0; i < 7; i++) {
        if ((i + items.length) % 3 != 0) {
          (h['checks'] as List).add(keyOf(shift(day, -i)));
        }
      }
      items.add(h);
    }
    for (final e in items.skip(start)) {
      e['sample'] = true;
    }
  });
  Future<void> edit(int p, [Item? old]) async {
    if (saving || editing || loading) return;
    editing = true;
    try {
      await showEditor(p, old);
    } finally {
      editing = false;
      if (mounted && offline) unawaited(pull());
    }
  }

  Future<void> showEditor(int p, [Item? old]) async {
    if (saving) return;
    if (p == 6) old = rows(6).firstOrNull;
    final e = old == null
        ? item(p, p == 6 ? 'Daily check-in' : '', p == 1 ? 'Medium' : '')
        : Map<String, dynamic>.of(old);
    final form = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          Widget field(
            String k,
            String label, {
            int lines = 1,
            bool required = true,
          }) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              initialValue: e[k],
              autofocus: k == 'title',
              maxLines: lines,
              maxLength: lines == 1 ? 120 : 8000,
              decoration: InputDecoration(labelText: label, counterText: ''),
              onChanged: (v) => e[k] = v.trim(),
              validator: (v) =>
                  required && v!.trim().isEmpty ? 'Enter $label' : null,
            ),
          );
          return AlertDialog(
            title: Text(
              [
                '',
                'Task',
                'Daily habit',
                'Goal',
                'Journal entry',
                'Metric',
                'Daily check-in',
              ][p],
            ),
            content: SingleChildScrollView(
              child: Form(
                key: form,
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormat.yMMMMd().format(day)),
                      const SizedBox(height: 20),
                      if (p != 6)
                        field('title', p == 5 ? 'Metric name' : 'Title'),
                      if (p == 1)
                        DropdownButtonFormField<String>(
                          initialValue: e['note'],
                          decoration: const InputDecoration(
                            labelText: 'Priority',
                          ),
                          items: [
                            for (final s in ['High', 'Medium', 'Low'])
                              DropdownMenuItem(value: s, child: Text(s)),
                          ],
                          onChanged: (v) => e['note'] = v,
                        ),
                      if (p == 3 || p == 6) ...[
                        Text(
                          p == 3
                              ? 'Progress   ${e["progress"]}%'
                              : 'Mood   ${1 + e["progress"] ~/ 25} / 5',
                        ),
                        Slider(
                          value: e['progress'].toDouble(),
                          max: 100,
                          divisions: p == 3 ? 100 : 4,
                          onChanged: (v) =>
                              refresh(() => e['progress'] = v.round()),
                        ),
                      ],
                      if (p >= 4)
                        field(
                          'note',
                          p == 5
                              ? 'Value and unit'
                              : p == 6
                              ? 'How are you feeling?'
                              : 'Write here',
                          lines: p == 5 ? 1 : 5,
                          required: p != 6,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              if (old != null)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'delete'),
                  child: const Text('Delete', style: TextStyle(color: rust)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (form.currentState!.validate()) Navigator.pop(ctx, 'save');
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    if (result == 'delete') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Delete this item and its history?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (yes == true) await change(() => items.remove(old));
    } else {
      await change(() {
        if (old == null) {
          items.insert(0, e);
        } else {
          old.addAll(e);
          old.remove('sample');
        }
      });
    }
  }

  Widget heading(String s, double size) => Text(
    s,
    style: TextStyle(
      fontFamily: 'Display',
      fontSize: size,
      height: 1.1,
      letterSpacing: -.6,
      color: ink,
    ),
  );
  Widget small(String s) => Text(
    s,
    style: const TextStyle(
      fontWeight: FontWeight.w700,
      letterSpacing: 1.6,
      fontSize: 11,
      color: muted,
    ),
  );
  Widget navigation(bool compact) => Row(
    children: [
      if (compact)
        PopupMenuButton<int>(
          tooltip: 'Navigate',
          onSelected: go,
          itemBuilder: (_) => [
            for (int i = 0; i < 8; i++)
              PopupMenuItem(value: i, child: Text(names[i])),
          ],
        ),
      InkWell(
        onTap: () => go(0),
        child: Row(
          children: [
            const Icon(Icons.terrain_rounded, size: 32, color: rust),
            const SizedBox(width: 6),
            heading('Akesis', 26),
          ],
        ),
      ),
      const Spacer(),
      if (!compact)
        for (final i in [0, 1, 2, 3, 4, 5, 7])
          TextButton(
            onPressed: () => go(i),
            style: TextButton.styleFrom(
              foregroundColor: page == i ? paper : ink,
              backgroundColor: page == i ? ink : null,
            ),
            child: Text(names[i]),
          ),
      if (!compact) const Spacer(),
      PopupMenuButton<int>(
        tooltip: 'Add entry',
        onSelected: (i) => edit(i),
        itemBuilder: (_) => [
          for (int i = 1; i < 7; i++)
            PopupMenuItem(
              value: i,
              child: Row(
                children: [
                  Icon(icons[i], size: 18),
                  const SizedBox(width: 12),
                  Text(
                    [
                      '',
                      'Task',
                      'Habit',
                      'Goal',
                      'Journal entry',
                      'Metric',
                      'Check-in',
                    ][i],
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Text(
            '+  Add',
            style: TextStyle(color: paper, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    ],
  );
  Widget calendar() => Row(
    children: [
      IconButton(
        tooltip: 'Previous day',
        onPressed: () => select(shift(day, -1)),
        icon: const Icon(Icons.chevron_left),
      ),
      Flexible(
        child: TextButton.icon(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: day,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200),
            );
            if (picked != null && mounted) select(picked);
          },
          icon: const Icon(Icons.calendar_today_outlined, size: 16),
          label: FittedBox(child: Text(DateFormat('MMM d, yyyy').format(day))),
        ),
      ),
      IconButton(
        tooltip: 'Next day',
        onPressed: () => select(shift(day, 1)),
        icon: const Icon(Icons.chevron_right),
      ),
      if (MediaQuery.sizeOf(context).width >= 850)
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (int i = -15; i <= 15; i++)
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final d = shift(day, i), k = keyOf(d);
                        final n = items
                            .where(
                              (e) =>
                                  e['type'] == 2 ? done(e, k) : e['day'] == k,
                            )
                            .length;
                        return Tooltip(
                          message:
                              '${DateFormat.MMMd().format(d)}  ·  $n entries',
                          child: InkWell(
                            onTap: () => select(d),
                            child: SizedBox(
                              height: 48,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  width: 4,
                                  height: i == 0
                                      ? 26
                                      : (n > 0
                                            ? 10 + n.clamp(0, 8) * 2.0
                                            : d.weekday == 1
                                            ? 12
                                            : 6),
                                  decoration: BoxDecoration(
                                    color: i == 0
                                        ? rust
                                        : n > 0
                                        ? green
                                        : const Color(0xff586273),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        )
      else if (MediaQuery.sizeOf(context).width >= 550)
        const Spacer(),
      TextButton(
        onPressed: () => select(DateTime.now()),
        child: const Text('Today'),
      ),
    ],
  );
  Widget banner(bool tiny) {
    final list = [...rows(1), ...rows(2)];
    final count = list.where((e) => done(e, date)).length;
    return Container(
      height: tiny ? 214 : 254,
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: tiny ? 18 : 42),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: panelColor,
        image: DecorationImage(
          image: AssetImage(tiny ? 'assets/mobile.png' : 'assets/range.png'),
          fit: BoxFit.fill,
          colorFilter: dusk,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          small('DAY  ${DateFormat("DDD").format(day)}   /   ${day.year}'),
          const SizedBox(height: 8),
          heading(DateFormat('EEEE').format(day), tiny ? 37 : 64),
          const SizedBox(height: 10),
          Text(
            list.isEmpty
                ? 'Make a plan for the day.'
                : '$count of ${list.length} tasks and habits done',
            style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => edit(6),
            icon: const Icon(Icons.wb_sunny_outlined, size: 18),
            label: Text(rows(6).isEmpty ? 'Daily check-in' : 'Edit check-in'),
          ),
        ],
      ),
    );
  }

  Widget panel(int p) {
    final data = rows(p);
    final completed = data.where((e) => done(e, date)).length;
    final block = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icons[p], size: 20, color: green),
            const SizedBox(width: 10),
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: heading(names[p], 25),
              ),
            ),
            if (p <= 2) ...[
              const SizedBox(width: 12),
              Text(
                '$completed / ${data.length}',
                style: const TextStyle(color: muted),
              ),
            ],

            IconButton(
              tooltip: 'Add ${names[p]}',
              onPressed: () => edit(p),
              icon: const Icon(Icons.add, size: 21),
            ),
            if (page == 0)
              IconButton(
                tooltip: 'Open ${names[p]}',
                onPressed: () => go(p),
                icon: const Icon(Icons.north_east, size: 18),
              ),
          ],
        ),
        const Divider(color: line, height: 26),
        if (data.isEmpty)
          InkWell(
            onTap: () => edit(p),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                [
                  '',
                  '＋  Add a task for this day',
                  '＋  Start a daily habit',
                  '＋  Set a goal',
                  '＋  Write a journal entry',
                  '＋  Log a measurement',
                  '＋  Record your mood',
                ][p],
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (p == 2 && data.isNotEmpty)
          habitGrid(data)
        else
          for (final e in data) entry(e, p),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: panelColor,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(22),
      ),
      child: block,
    );
  }

  Widget habitGrid(List<Item> habits) => LayoutBuilder(
    builder: (context, box) {
      final size = (box.maxWidth * .62 / 7).clamp(19.0, 42.0);
      return Column(
        children: [
          for (final h in <Item?>[null, ...habits])
            Row(
              children: [
                Expanded(
                  child: h == null
                      ? small('LAST 7')
                      : InkWell(
                          onTap: () => edit(2, h),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Text(
                              h['title'],
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                ),
                for (int i = -6; i <= 0; i++)
                  Builder(
                    builder: (_) {
                      final d = shift(day, i), k = keyOf(d);
                      if (h == null) {
                        return SizedBox(
                          width: size,
                          child: Center(
                            child: Text(
                              DateFormat('E').format(d)[0],
                              style: TextStyle(
                                color: i == 0 ? rust : muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }
                      final active = done(h, k),
                          enabled = h['day'].compareTo(k) <= 0;
                      return Tooltip(
                        message:
                            '${h["title"]} · ${DateFormat.MMMd().format(d)}',
                        child: InkWell(
                          onTap: enabled ? () => toggle(h, k) : null,
                          child: SizedBox(
                            width: size,
                            height: 44,
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: size * .76,
                                height: size * .76,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  color: active
                                      ? green
                                      : enabled
                                      ? line
                                      : paper,
                                  border: i == 0
                                      ? Border.all(color: rust)
                                      : null,
                                ),
                                child: active
                                    ? Icon(
                                        Icons.check,
                                        size: size * .48,
                                        color: paper,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      );
    },
  );
  Widget entry(Item e, int p) {
    final checked = done(e, date);
    return InkWell(
      onTap: () => edit(p, e),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (p == 1)
              IconButton(
                tooltip: checked ? 'Reopen task' : 'Complete task',
                onPressed: () => toggle(e, date),
                icon: Icon(
                  checked ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: checked ? green : muted,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e['title'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: checked ? muted : ink,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (p == 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 10, right: 16),
                      child: LinearProgressIndicator(
                        value: e['progress'] / 100,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  if (p >= 4 && e['note'] != '')
                    Text(
                      e['note'],
                      maxLines: page == 0 ? 3 : null,
                      overflow: page == 0 ? TextOverflow.ellipsis : null,
                    ),
                ],
              ),
            ),
            if (p == 1)
              Text(
                e['note'],
                style: TextStyle(
                  color: e['note'] == 'High' ? rust : muted,
                  fontSize: 13,
                ),
              ),
            if (p == 3) Text('${e["progress"]}%'),
            if (p == 6) Text('Mood  ${1 + e["progress"] ~/ 25}/5'),
            const Icon(Icons.chevron_right, size: 17, color: muted),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final tiny = width < 680;
    if (loading) {
      return Scaffold(
        body: Center(
          child: failed
              ? Wrap(
                  children: [
                    if (widget.user != null)
                      TextButton(
                        onPressed: () => Supabase.instance.client.auth.signOut(
                          scope: SignOutScope.local,
                        ),
                        child: const Text('Sign out'),
                      ),
                    TextButton(
                      onPressed: () {
                        setState(() => failed = false);
                        load();
                      },
                      child: const Text('Could not open planner. Retry'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    const gap = SizedBox(height: 18);
    Widget group(List<int> ps) => Column(
      children: [
        for (final p in ps) ...[panel(p), gap],
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1220),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tiny ? 12 : 36),
              child: Column(
                children: [
                  SizedBox(height: 74, child: navigation(width < 1040)),
                  const Divider(height: 1, color: line),
                  if (widget.user != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: saving ? null : () => pull(),
                        icon: Icon(
                          offline
                              ? Icons.cloud_off_outlined
                              : saving
                              ? Icons.sync
                              : Icons.cloud_done_outlined,
                          size: 16,
                          color: offline ? rust : green,
                        ),
                        label: Text(
                          offline
                              ? "Sync paused · Retry"
                              : saving
                              ? "Saving…"
                              : "Cloud · v$revision",
                          style: TextStyle(
                            fontSize: 12,
                            color: offline ? rust : muted,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: saving,
                      child: ListView(
                        controller: scroll,
                        children: [
                          calendar(),
                          if (page == 0) ...[
                            banner(tiny),
                            gap,
                            if (items.any((e) => e['sample'] == true))
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => change(
                                    () => items.removeWhere(
                                      (e) => e['sample'] == true,
                                    ),
                                  ),
                                  child: const Text('Remove sample entries'),
                                ),
                              ),
                            if (items.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Text(
                                      'Start with a task or explore a sample day.',
                                    ),
                                    OutlinedButton(
                                      onPressed: example,
                                      child: const Text('Add sample entries'),
                                    ),
                                  ],
                                ),
                              ),
                            if (width >= 850)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: group([1, 3, 4])),
                                  const SizedBox(width: 18),
                                  Expanded(child: group([2, 5, 6])),
                                ],
                              )
                            else
                              group([1, 2, 3, 4, 5, 6]),
                          ] else ...[
                            gap,
                            TextButton.icon(
                              onPressed: () => go(0),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Overview'),
                            ),
                            gap,
                            if (page == 7)
                              Insights(
                                items: items,
                                end: day,
                                open: (d) {
                                  select(d);
                                  go(0);
                                },
                              )
                            else
                              panel(page),
                            gap,
                          ],
                          Center(
                            child: widget.user == null
                                ? TextButton(
                                    onPressed: widget.exitGuest,
                                    child: Text(
                                      widget.exitGuest == null
                                          ? 'Saved on this device'
                                          : 'Saved on this device · Sign in',
                                    ),
                                  )
                                : Wrap(
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => pull(),
                                        icon: const Icon(Icons.sync),
                                        label: const Text('Refresh from cloud'),
                                      ),
                                      TextButton(
                                        onPressed: () => Supabase
                                            .instance
                                            .client
                                            .auth
                                            .signOut(scope: SignOutScope.local),
                                        child: const Text('Sign out'),
                                      ),
                                    ],
                                  ),
                          ),
                          gap,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
