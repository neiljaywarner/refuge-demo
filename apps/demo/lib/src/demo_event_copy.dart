/// Trims the input and returns a short time zone label.
///
/// Returns the input if it is 2-5 uppercase characters.
/// Returns initials if it contains multiple words starting with uppercase.
/// Otherwise returns '(Local)'.
String shortTimeZoneLabel(String timeZoneName) {
  final trimmed = timeZoneName.trim();
  // #239: never show UTC jargon to members.
  if (trimmed == 'UTC' || trimmed == 'Coordinated Universal Time') return '(Local)';
  final upperRegex = RegExp(r'^[A-Z]{2,5}$');
  if (upperRegex.hasMatch(trimmed)) {
    return trimmed;
  }

  final words = trimmed.split(RegExp(r'\s+'));
  if (words.length >= 2) {
    String initials = '';
    bool allMatch = true;
    for (final word in words) {
      if (word.isNotEmpty && word.codeUnits[0] >= 65 && word.codeUnits[0] <= 90) {
        initials += word[0];
      } else {
        allMatch = false;
        break;
      }
    }
    if (allMatch && initials.length >= 2) {
      return initials;
    }
  }

  return '(Local)';
}

/// Fictional demo numbers for uncapped online listening parties.
const Map<String, int> demoHeadcounts = {
  'wave-preshow': 142,
  'wave-countdown': 128,
  'wave-recap': 96,
};

/// Returns the headcount for a specific slotId, plus 1 if selected is true.
int demoHeadcount(String slotId, {required bool selected}) {
  final base = demoHeadcounts[slotId] ?? 0;
  return selected ? base + 1 : base;
}
