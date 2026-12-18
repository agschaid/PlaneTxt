import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/screens/backlog_view.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/utils/search.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:provider/provider.dart';

/// Search every day, the backlog and every note. A day opens in the calendar,
/// a note in the editor, and the pile on the line the word was found on.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final dailies = context.watch<DailyFileProvider>().dailyFiles;
    final notes = context.watch<NoteFileProvider>().noteFiles;
    // The pile as its tab has it read, which is as fresh as the days and the
    // notes in this screen's hands: read at a start, a resume and every beat
    // the monitor finds the file moved. A search is not the place to wait on a
    // fresh read of a file that other hands write to.
    final backlog = context.watch<BacklogProvider>().content;
    // One letter matches nearly everything: wait for a second one.
    final hits = _query.trim().length < 2
        ? const <SearchHit>[]
        : searchAll(_query,
            dailies: dailies, notes: notes, backlog: backlog);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.l10n.searchHint,
            border: InputBorder.none,
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
      ),
      body: hits.isEmpty
          ? Center(
              child: Text(
                _query.trim().length < 2
                    ? context.l10n.searchPrompt
                    : context.l10n.searchNoResults,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            )
          : ListView.builder(
              itemCount: hits.length,
              itemBuilder: (context, index) => _HitTile(hit: hits[index]),
            ),
    );
  }
}

class _HitTile extends StatelessWidget {
  final SearchHit hit;

  const _HitTile({required this.hit});

  @override
  Widget build(BuildContext context) {
    final date = hit.date;
    final note = hit.note;
    final backlog = hit.backlog;
    final subtitle = [
      if (note != null && note.folderPath.isNotEmpty) note.folderPath,
      ...hit.lines,
    ].join('\n');
    return ListTile(
      leading: Icon(backlog != null
          ? Icons.inbox_outlined
          : date != null
              ? Icons.today
              : Icons.note_outlined),
      title: Text(backlog != null
          ? context.l10n.mainNavBacklog
          : date != null
              ? DateFormat('EEE d MMM yyyy', context.l10n.dateLocale).format(
                  DateTime(
                      int.parse(date.substring(0, 4)),
                      int.parse(date.substring(4, 6)),
                      int.parse(date.substring(6, 8))))
              : note!.displayName),
      subtitle: subtitle.isEmpty
          ? null
          : Text(subtitle,
              textDirection: paragraphDirectionOf(subtitle),
              maxLines: 4,
              overflow: TextOverflow.ellipsis),
      onTap: () {
        if (backlog != null) {
          // The pile's own door, opened on the line: the search knows which
          // line it means, and the tab, however it were reached, would not.
          openBacklogFile(context, context.read<BacklogProvider>(),
              line: backlog);
        } else if (date != null) {
          // The calendar follows the selected date.
          context.read<DailyFileProvider>().setSelectedDate(date);
          Navigator.of(context).pop();
        } else {
          openNoteEditor(context, note!);
        }
      },
    );
  }
}
