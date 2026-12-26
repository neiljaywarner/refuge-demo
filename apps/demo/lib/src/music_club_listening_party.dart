// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// One track on a reusable music-club listening-party card.
@immutable
final class MusicClubTrack {
  /// Creates a [MusicClubTrack].
  const MusicClubTrack({required this.title, required this.durationLabel});

  /// Fictional track title. No real artist trademarks.
  final String title;

  /// Compact duration label such as `3:42`.
  final String durationLabel;
}

/// Timestamped fan note stored in demo state for any music-club tenant.
@immutable
final class MusicClubFanNote {
  /// Creates a [MusicClubFanNote].
  const MusicClubFanNote({required this.timestampLabel, required this.body});

  /// Track timestamp such as `1:12`.
  final String timestampLabel;

  /// Short fan note body.
  final String body;
}

/// Keys for the reusable music-club Listening Party card.
abstract final class MusicClubListeningPartyKeys {
  /// Root pinned card.
  static const card = ValueKey<String>('music-club-listening-party-card');

  /// Timestamp field for a new fan note.
  static const timestampInput = ValueKey<String>('music-club-fan-note-timestamp');

  /// Body field for a new fan note.
  static const noteInput = ValueKey<String>('music-club-fan-note-body');

  /// Adds the timestamped fan note to demo state.
  static const addNote = ValueKey<String>('music-club-fan-note-add');
}

/// Pinned Listening Party and Tracklist Notes card reusable by any music-club tenant.
class MusicClubListeningPartyCard extends StatefulWidget {
  /// Creates the music-club listening-party card.
  const MusicClubListeningPartyCard({
    super.key,
    required this.tracks,
    this.initialNotes = const [],
  });

  /// Sample tracklist shown on first paint.
  final List<MusicClubTrack> tracks;

  /// Seed timestamped fan notes.
  final List<MusicClubFanNote> initialNotes;

  @override
  State<MusicClubListeningPartyCard> createState() => _MusicClubListeningPartyCardState();
}

class _MusicClubListeningPartyCardState extends State<MusicClubListeningPartyCard> {
  late final TextEditingController _timestamp;
  late final TextEditingController _note;
  late List<MusicClubFanNote> _notes;

  @override
  void initState() {
    super.initState();
    _timestamp = TextEditingController(text: '1:12');
    _note = TextEditingController();
    _notes = [...widget.initialNotes];
  }

  @override
  void dispose() {
    _timestamp.dispose();
    _note.dispose();
    super.dispose();
  }

  void _addNote() {
    final timestamp = _timestamp.text.trim();
    final body = _note.text.trim();
    if (timestamp.isEmpty || body.isEmpty) return;
    setState(() {
      _notes = [..._notes, MusicClubFanNote(timestampLabel: timestamp, body: body)];
      _note.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: MusicClubListeningPartyKeys.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: .circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const .all(14),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text('Listening Party & Tracklist Notes', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              'Pinned music-club notes. Sample tracks only.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            for (final track in widget.tracks)
              Padding(
                padding: const .only(bottom: 4),
                child: Text('${track.durationLabel}  ${track.title}'),
              ),
            const SizedBox(height: 8),
            Text('Fan notes', style: theme.textTheme.labelMedium),
            for (final note in _notes)
              Padding(
                padding: const .only(top: 4),
                child: Text('${note.timestampLabel} · ${note.body}'),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 72,
                  child: TextField(
                    key: MusicClubListeningPartyKeys.timestampInput,
                    controller: _timestamp,
                    decoration: const .new(
                      isDense: true,
                      labelText: 'Time',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: MusicClubListeningPartyKeys.noteInput,
                    controller: _note,
                    decoration: const .new(
                      isDense: true,
                      labelText: 'Timestamped fan note',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addNote(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: .centerRight,
              child: FilledButton.tonal(
                key: MusicClubListeningPartyKeys.addNote,
                onPressed: _addNote,
                child: const Text('Add fan note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
