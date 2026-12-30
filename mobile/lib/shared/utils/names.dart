// How names from the plan and the exercise list read on the screen.

/// "Push — Chest / Shoulders" → ("Push", "Chest, shoulders"): a short title, and what it trains below.
(String, String?) splitSessionName(String name) {
  final parts = name.split(RegExp(r'\s+[—–]\s+'));
  if (parts.length != 2) return (name, null);
  final focus = parts[1].split(RegExp(r'\s*/\s*')).join(', ').toLowerCase();
  return (parts[0], focus[0].toUpperCase() + focus.substring(1));
}

const _keepCapitals = {
  'Arnold',
  'Bulgarian',
  'Romanian',
  'Russian',
  'Pallof',
  'Pendlay',
  'Smith',
  'EZ-Bar',
  'Z-Press',
  'EZ'
};

/// An exercise name inside a sentence: "barbell back squat", "Romanian deadlift".
String nameInSentence(String name) =>
    [for (final w in name.split(' ')) _keepCapitals.contains(w) ? w : w.toLowerCase()].join(' ');

/// [text] going on in the middle of a sentence.
String lowerFirst(String text) => text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);
