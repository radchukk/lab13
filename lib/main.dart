import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lab 13 SQLite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const NotesScreen(),
    );
  }
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _textController = TextEditingController();
  List<Map<String, dynamic>> _notes = [];
  Database? _database;

  // Змінна для збереження тексту помилки
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _initDatabase();
  }

  // --- DATABASE LOGIC ---

  Future<void> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = p.join(databasesPath, 'notes.db');

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE notes(id INTEGER PRIMARY KEY AUTOINCREMENT, content TEXT, time TEXT)',
        );
      },
    );

    _loadNotes();
  }

  Future<void> _loadNotes() async {
    if (_database == null) return;

    final List<Map<String, dynamic>> maps = await _database!.query('notes', orderBy: 'id DESC');

    setState(() {
      _notes = maps;
    });
  }

  Future<void> _addNote() async {
    // ВАЛІДАЦІЯ: Перевіряємо текст
    if (_textController.text.isEmpty) {
      setState(() {
        _errorText = 'Note cannot be empty!'; // Встановлюємо помилку
      });
      return;
    }

    // Якщо все ок, очищаємо помилку
    setState(() {
      _errorText = null;
    });

    if (_database == null) return;

    final now = DateTime.now();
    final dateString = "${now.day}.${now.month}.${now.year} ${now.hour}:${now.minute}";

    await _database!.insert(
      'notes',
      {
        'content': _textController.text,
        'time': dateString,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    _textController.clear();
    _loadNotes();
  }

  // --- UI ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notes SQLite"),
        backgroundColor: Colors.deepPurple[100],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start, // Вирівнювання зверху, щоб кнопка не стрибала
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: InputDecoration(
                      hintText: "Enter note...",
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                      // ОСЬ ТУТ МАГІЯ:
                      errorText: _errorText, // Показуємо помилку під полем
                    ),
                    // Прибираємо помилку, коли користувач починає писати
                    onChanged: (value) {
                      if (_errorText != null) {
                        setState(() {
                          _errorText = null;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                // Кнопка
                Padding(
                  padding: const EdgeInsets.only(top: 4.0), // Трохи підрівняти кнопку
                  child: ElevatedButton(
                    onPressed: _addNote,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(60, 50), // Фіксована висота кнопки
                    ),
                    child: const Text("Add"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Expanded(
              child: _notes.isEmpty
                  ? const Center(child: Text("No notes yet"))
                  : ListView.builder(
                itemCount: _notes.length,
                itemBuilder: (context, index) {
                  final note = _notes[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(
                        note['content'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        note['time'],
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}