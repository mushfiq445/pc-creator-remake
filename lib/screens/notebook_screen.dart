import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/database_helper.dart';
import '../models/note.dart';
import '../utils/bd_time.dart';
import 'package:intl/intl.dart';

class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key});

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  List<Note> _notes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    final notes = await DatabaseHelper.instance.getAllNotes();
    // Sort by date descending
    notes.sort((a, b) => b.date.compareTo(a.date));
    setState(() {
      _notes = notes;
      _isLoading = false;
    });
  }

  Future<void> _deleteNote(String id) async {
    await DatabaseHelper.instance.deleteNote(id);
    _loadNotes();
    if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('নোট ডিলিট করা হয়েছে')));
    }
  }

  void _showAddEditNoteDialog([Note? note]) {
    final titleController = TextEditingController(text: note?.title ?? '');
    final contentController = TextEditingController(text: note?.content ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note == null ? 'নতুন নোট' : 'নোট এডিট করুন'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'শিরোনাম',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty ? 'শিরোনাম লিখুন' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: contentController,
                decoration: const InputDecoration(
                  labelText: 'বিস্তারিত',
                  border: OutlineInputBorder(),
                ),
                maxLines: 5,
                validator: (value) => value == null || value.isEmpty ? 'বিস্তারিত লিখুন' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF50C878), foregroundColor: Colors.white),
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final now = BdTime.now().toIso8601String();
                final newNote = Note(
                  id: note?.id ?? const Uuid().v4(),
                  title: titleController.text,
                  content: contentController.text,
                  date: note?.date ?? now,
                );

                if (note == null) {
                  await DatabaseHelper.instance.insertNote(newNote);
                } else {
                  await DatabaseHelper.instance.updateNote(newNote);
                }

                if (mounted) {
                    Navigator.pop(context);
                }
                _loadNotes();
              }
            },
            child: const Text('সংরক্ষণ করুন'),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoDate) {
      try {
          final date = DateTime.parse(isoDate);
          return DateFormat('dd MMM yyyy, hh:mm a').format(date);
      } catch (e) {
          return isoDate;
      }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('নোটবুক'),
        backgroundColor: const Color(0xFF50C878), // Emerald Green App Bar
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? const Center(child: Text('কোনো নোট নেই। নতুন নোট যোগ করতে + চাপুন।', style: TextStyle(color: Colors.grey, fontSize: 16)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final note = _notes[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFF50C878), width: 0.5), // Subtle Emerald border
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(note.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E3932))), // Dark Emerald
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(note.content, maxLines: 3, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 12),
                            Text(_formatDate(note.date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                                IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                                    onPressed: () => _showAddEditNoteDialog(note),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('ডিলিট নিশ্চিত করুন'),
                                        content: const Text('আপনি কি নিশ্চিত যে এই নোটটি ডিলিট করতে চান?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text('না'),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.pop(context);
                                              _deleteNote(note.id);
                                            },
                                            child: const Text('হ্যাঁ', style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                        ),
                        onTap: () => _showAddEditNoteDialog(note), // Open edit on tap too
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditNoteDialog(),
        backgroundColor: const Color(0xFF50C878), // Emerald Green FAB
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
