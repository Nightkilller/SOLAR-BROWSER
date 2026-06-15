import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/note_item.dart';
import '../providers/notes_provider.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  final NoteItem? note;

  const NoteEditorScreen({super.key, this.note});

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  int? _noteId;

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _noteId = widget.note!.id;
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _saveNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text;

    if (title.isEmpty && content.isEmpty) return;

    if (_noteId == null) {
      // Create a new note
      ref.read(notesProvider.notifier).addNote(title, content).then((id) {
        if (mounted) {
          setState(() {
            _noteId = id;
          });
        }
      });
    } else {
      // Update the existing note
      ref.read(notesProvider.notifier).updateNote(_noteId!, title, content);
    }
  }

  void _insertFormat(String formatStart, [String formatEnd = '']) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    final start = selection.start;
    final end = selection.end;

    if (start == -1 || end == -1) {
      // No selection, append format elements
      final currentPos = _contentController.selection.baseOffset;
      final pos = currentPos == -1 ? text.length : currentPos;
      final newText = text.replaceRange(pos, pos, formatStart + formatEnd);
      _contentController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: pos + formatStart.length),
      );
    } else {
      // Wrap the highlighted text selection
      final selectedText = text.substring(start, end);
      final newText = text.replaceRange(start, end, formatStart + selectedText + formatEnd);
      _contentController.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start + formatStart.length,
          extentOffset: end + formatStart.length,
        ),
      );
    }
    _saveNote();
  }

  Future<void> _exportAsTxt() async {
    try {
      final title = _titleController.text.isEmpty ? 'Untitled_Note' : _titleController.text.replaceAll(' ', '_');
      final content = _contentController.text;
      
      final directory = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$title.txt');
      await file.writeAsString(content);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Note exported as TXT to: ${file.path}'), duration: const Duration(seconds: 4)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export: $e')),
      );
    }
  }

  Future<void> _exportAsPdf() async {
    try {
      final title = _titleController.text.isEmpty ? 'Untitled Note' : _titleController.text;
      final content = _contentController.text;

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(24),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(title, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Divider(),
                  pw.SizedBox(height: 16),
                  pw.Text(content, style: const pw.TextStyle(fontSize: 14)),
                ],
              ),
            );
          },
        ),
      );

      final directory = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/${title.replaceAll(' ', '_')}.pdf');
      await file.writeAsBytes(await pdf.save());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Note exported as PDF to: ${file.path}'), duration: const Duration(seconds: 4)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Note'),
        actions: [
          // Export PDF icon
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Export PDF',
            onPressed: _exportAsPdf,
          ),
          // Export TXT icon
          IconButton(
            icon: const Icon(Icons.text_snippet_outlined),
            tooltip: 'Export TXT',
            onPressed: _exportAsTxt,
          ),
        ],
      ),
      body: Column(
        children: [
          // Title Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Note Title',
                border: InputBorder.none,
                hintStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              onChanged: (_) => _saveNote(),
            ),
          ),
          const Divider(height: 1),

          // Formatting Toolbar
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  icon: const Icon(Icons.format_bold),
                  onPressed: () => _insertFormat('**', '**'),
                ),
                IconButton(
                  icon: const Icon(Icons.format_italic),
                  onPressed: () => _insertFormat('*', '*'),
                ),
                IconButton(
                  icon: const Icon(Icons.format_underlined),
                  onPressed: () => _insertFormat('<u>', '</u>'),
                ),
                IconButton(
                  icon: const Icon(Icons.format_list_bulleted),
                  onPressed: () => _insertFormat('\n- '),
                ),
                IconButton(
                  icon: const Icon(Icons.check_box_outlined),
                  onPressed: () => _insertFormat('\n- [ ] '),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Content Editor Input
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: TextField(
                controller: _contentController,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'Start writing...',
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 16, height: 1.5),
                onChanged: (_) => _saveNote(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
