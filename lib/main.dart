import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'expense_store.dart';

const categories = [
  'Food',
  'Transport',
  'Shopping',
  'Home',
  'Fun',
  'Health',
  'Travel',
  'Other'
];
const ink = Color(0xFF18202B);
const paper = Color(0xFFF5F7FB);
const lime = Color(0xFFDFF8C5);

void main() => runApp(const MoneyApp());

class MoneyApp extends StatelessWidget {
  const MoneyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Pocket Ledger',
        theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: paper,
            colorScheme: ColorScheme.fromSeed(seedColor: ink)),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime month = DateTime.now();
  List<Expense> items = [];
  final speech = stt.SpeechToText();
  bool listening = false;
  String transcript = '';
  String get monthKey => DateFormat('yyyy-MM').format(month);
  double get total => items.fold(0, (sum, item) => sum + item.amount);
  String money(double value) => '\$${value.toStringAsFixed(2)}';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final result = await ExpenseStore.instance.month(monthKey);
    if (mounted) setState(() => items = result);
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> voice() async {
    if (listening) {
      await speech.stop();
      setState(() => listening = false);
      return;
    }
    final available = await speech.initialize(
      onStatus: (status) {
        if (status == 'done' && mounted) setState(() => listening = false);
      },
      onError: (_) {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!available) {
      message('Speech recognition is unavailable.');
      return;
    }
    setState(() => listening = true);
    await speech.listen(
        localeId: 'en_US',
        onResult: (result) {
          if (!mounted) return;
          setState(() => transcript = result.recognizedWords);
          if (result.finalResult) {
            final match = RegExp(r'(.+?)\s*(\d+(?:\.\d+)?)')
                .firstMatch(result.recognizedWords);
            if (match == null) {
              message('Could not find an amount.');
            } else {
              openEditor(
                  title: match.group(1)!.trim(),
                  amount: double.tryParse(match.group(2)!));
            }
          }
        });
  }

  Future<void> openEditor(
      {String title = '', double? amount, String category = 'Food'}) async {
    final titleController = TextEditingController(text: title);
    final amountController =
        TextEditingController(text: amount?.toString() ?? '');
    var selected = categories.contains(category) ? category : categories.first;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paper,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Description')),
            TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount')),
            DropdownButtonFormField<String>(
                value: selected,
                items: categories
                    .map((value) =>
                        DropdownMenuItem(value: value, child: Text(value)))
                    .toList(),
                onChanged: (value) =>
                    setSheetState(() => selected = value ?? selected),
                decoration: const InputDecoration(labelText: 'Category')),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () async {
                  final value = double.tryParse(amountController.text);
                  if (titleController.text.trim().isEmpty ||
                      value == null ||
                      value <= 0) return;
                  await ExpenseStore.instance.add(Expense(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: titleController.text.trim(),
                      amount: value,
                      category: selected,
                      date: DateFormat('yyyy-MM-dd').format(DateTime.now())));
                  if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                },
                child: const SizedBox(
                    width: double.infinity,
                    child: Center(child: Text('Save entry')))),
          ]),
        ),
      ),
    );
    titleController.dispose();
    amountController.dispose();
    if (saved == true) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final totals = <String, double>{};
    for (final item in items) {
      totals[item.category] = (totals[item.category] ?? 0) + item.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Scaffold(
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Pocket Ledger',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          TextButton(
              onPressed: () {
                setState(() => month = DateTime(month.year, month.month - 1));
                refresh();
              },
              child: Text(DateFormat('MMM yyyy').format(month))),
        ]),
        const SizedBox(height: 16),
        Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                color: ink, borderRadius: BorderRadius.circular(24)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Monthly spending',
                  style: TextStyle(color: Colors.white70)),
              Text(money(total),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800)),
              Text('${items.length} entries',
                  style: const TextStyle(color: Colors.white70)),
            ])),
        const SizedBox(height: 14),
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: lime, borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              const Expanded(
                  child: Text('Add an entry by voice\nTry: lunch 12.50',
                      style: TextStyle(fontWeight: FontWeight.w700))),
              IconButton(
                  onPressed: voice,
                  icon: Icon(listening ? Icons.stop_circle : Icons.mic)),
            ])),
        if (transcript.isNotEmpty) Text('Heard: $transcript'),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Recent entries',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          TextButton(
              onPressed: () => openEditor(), child: const Text('Add manually')),
        ]),
        if (items.isEmpty)
          const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No entries yet. Add your first expense.',
                  textAlign: TextAlign.center)),
        ...items.take(8).map((item) => ListTile(
            leading: CircleAvatar(
                backgroundColor: lime,
                child: Text(item.category.characters.first)),
            title: Text(item.title),
            subtitle: Text('${item.category} · ${item.date.substring(5)}'),
            trailing: Text(money(item.amount)))),
        const SizedBox(height: 12),
        const Text('Category totals',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        if (sorted.isEmpty)
          const Text('Totals will appear after you add entries.'),
        ...sorted.map((entry) => ListTile(
            title: Text(entry.key), trailing: Text(money(entry.value)))),
      ])),
      floatingActionButton: FloatingActionButton(
          onPressed: () => openEditor(), child: const Icon(Icons.add)),
    );
  }
}
