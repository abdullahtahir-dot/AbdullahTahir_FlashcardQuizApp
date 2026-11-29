import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const FlashcardApp());

class Flashcard {
  String question;
  String answer;
  Flashcard({required this.question, required this.answer});

  Map<String, dynamic> toJson() => {'q': question, 'a': answer};
  factory Flashcard.fromJson(Map<String, dynamic> j) =>
      Flashcard(question: j['q'], answer: j['a']);
}

class FlashcardApp extends StatelessWidget {
  const FlashcardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flashcard Quiz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _storageKey = 'flashcards';
  List<Flashcard> cards = [];
  int index = 0;
  bool showAnswer = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    setState(() {
      if (raw != null) {
        cards = (jsonDecode(raw) as List)
            .map((e) => Flashcard.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        cards = [
          Flashcard(question: 'Flutter kis language mein likha jata hai?', answer: 'Dart'),
          Flashcard(question: 'Capital of Pakistan?', answer: 'Islamabad'),
        ];
      }
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _storageKey, jsonEncode(cards.map((c) => c.toJson()).toList()));
  }

  Future<void> _openForm({Flashcard? existing}) async {
    final qCtrl = TextEditingController(text: existing?.question ?? '');
    final aCtrl = TextEditingController(text: existing?.answer ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Flashcard' : 'Edit Flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qCtrl,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: aCtrl,
              decoration: const InputDecoration(labelText: 'Answer'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );

    final q = qCtrl.text.trim();
    final a = aCtrl.text.trim();
    if (ok != true || q.isEmpty || a.isEmpty) return;

    setState(() {
      if (existing == null) {
        cards.add(Flashcard(question: q, answer: a));
        index = cards.length - 1;
      } else {
        existing.question = q;
        existing.answer = a;
      }
      showAnswer = false;
    });
    _save();
  }

  void _delete() {
    setState(() {
      cards.removeAt(index);
      if (index >= cards.length && index > 0) index--;
      showAnswer = false;
    });
    _save();
  }

  void _goTo(int newIndex) {
    setState(() {
      index = newIndex;
      showAnswer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasCards = cards.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcard Quiz'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add card',
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: hasCards ? _buildQuiz() : _buildEmpty(),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Text(
        'Koi flashcard nahi hai.\nUpar "+" dabake add karo.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }

  Widget _buildQuiz() {
    final card = cards[index];
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text('Card ${index + 1} / ${cards.length}',
            style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 16),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Card(
              key: ValueKey('$index-$showAnswer'),
              elevation: 4,
              color: showAnswer
                  ? scheme.secondaryContainer
                  : scheme.primaryContainer,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(showAnswer ? 'ANSWER' : 'QUESTION',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Text(
                        showAnswer ? card.answer : card.question,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => setState(() => showAnswer = !showAnswer),
          child: Text(showAnswer ? 'Hide Answer' : 'Show Answer'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: index > 0 ? () => _goTo(index - 1) : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    index < cards.length - 1 ? () => _goTo(index + 1) : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => _openForm(existing: card),
              icon: const Icon(Icons.edit),
              label: const Text('Edit'),
            ),
            const SizedBox(width: 16),
            TextButton.icon(
              onPressed: _delete,
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ],
    );
  }
}