import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/diary_entry.dart';

class EntryCard extends StatelessWidget {
  final DiaryEntry entry;
  final VoidCallback onDelete;

  const EntryCard({super.key, required this.entry, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, y  h:mm a');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(entry.description),
        subtitle: Text(dateFormat.format(entry.dateTime)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entry.durationMinutes != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text('${entry.durationMinutes} min'),
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
              tooltip: 'Delete entry',
            ),
          ],
        ),
      ),
    );
  }
}
