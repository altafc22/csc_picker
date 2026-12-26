const Map<String, String> _groups = {
  'a': 'àáâãäåāăąǎǟǡǻȁȃȧḁạảấầẩẫậắằẳẵặ',
  'ae': 'æ',
  'b': 'ɓḃḅḇ',
  'c': 'çćĉċčḉ',
  'd': 'ðďđɗḋḍḏḑḓ',
  'dz': 'ǆǳ',
  'e': 'èéêëēĕėęěəȅȇȩḕḗḙḛḝẹẻẽếềểễệ',
  'f': 'ḟ',
  'g': 'ĝğġģǧǵḡ',
  'h': 'ĥħȟḣḥḧḩḫẖ',
  'i': 'ìíîïĩīĭįıǐȉȋḭḯỉị',
  'ij': 'ĳ',
  'j': 'ĵǰ',
  'k': 'ķĸƙǩḱḳḵ',
  'l': 'ĺļľŀłḷḹḻḽ',
  'lj': 'ǉ',
  'm': 'ḿṁṃ',
  'n': 'ñńņňŋǹṅṇṉṋ',
  'nj': 'ǌ',
  'o': 'òóôõöøōŏőơǒǫǭȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợ',
  'oe': 'œ',
  'p': 'ṕṗ',
  'r': 'ŕŗřȑȓṙṛṝṟ',
  's': 'śŝşšſșṡṣṥṧṩẛ',
  'ss': 'ß',
  't': 'ţťŧțṫṭṯṱẗ',
  'th': 'þ',
  'u': 'ùúûüũūŭůűųưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự',
  'v': 'ṽṿ',
  'w': 'ŵẁẃẅẇẉẘ',
  'x': 'ẋẍ',
  'y': 'ýÿŷȳẏẙỳỵỷỹ',
  'z': 'źżžẑẓẕ',
};

final Map<int, String> _base = {
  for (final group in _groups.entries)
    for (final rune in group.value.runes) rune: group.key,
};

/// Reduces [text] to a form for comparing and searching: lower case, without
/// accents, apostrophes or repeated spaces. `São Tomé` becomes `sao tome`.
String foldText(String text) => _foldPlain(text) ?? _foldAny(text);

/// Handles the most common case quickly: ASCII letters with single spaces.
String? _foldPlain(String text) {
  var previous = 0x20;
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    final isLetter =
        (unit >= 0x61 && unit <= 0x7A) || (unit >= 0x41 && unit <= 0x5A);
    if (!isLetter && !(unit == 0x20 && previous != 0x20)) return null;
    previous = unit;
  }
  return previous == 0x20 ? null : text.toLowerCase();
}

String _foldAny(String text) {
  final buffer = StringBuffer();
  var pendingSpace = false;
  for (final rune in text.toLowerCase().runes) {
    // Combining marks (U+0300-036F), and the apostrophes used in place names.
    if (rune >= 0x300 && rune <= 0x36F) continue;
    if (rune == 0x27 || rune == 0x60 || rune == 0x2019 || rune == 0x2018) {
      continue;
    }
    if (rune == 0x2BB || rune == 0x2BC) continue;
    // Spaces, hyphens, dashes, commas and full stops all separate words.
    if (rune == 0x20 ||
        rune == 0xA0 ||
        rune == 0x2D ||
        rune == 0x2C ||
        rune == 0x2E ||
        (rune >= 0x2010 && rune <= 0x2015)) {
      pendingSpace = buffer.isNotEmpty;
      continue;
    }
    if (pendingSpace) {
      buffer.write(' ');
      pendingSpace = false;
    }
    final base = _base[rune];
    base == null ? buffer.writeCharCode(rune) : buffer.write(base);
  }
  return buffer.toString();
}

/// Matches an Arabic article in front of a folded name: "al ", "el ", "ash "
/// and so on.
final _article = RegExp(r'^(al|el|ad|adh|an|ar|as|ash|at|ath|az)[ -]');

/// The folded [text] without an Arabic article in front, or null if it has
/// none. The data lists some places without it: "Al-Sharqia" is "Sharqia".
String? foldWithoutArticle(String text) {
  final folded = foldText(text);
  final rest = folded.replaceFirst(_article, '').trim();
  return rest == folded || rest.isEmpty ? null : rest;
}
