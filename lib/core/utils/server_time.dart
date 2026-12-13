/// Timestamps from the API.
abstract final class ServerTime {
  static final RegExp _zone = RegExp(r'(?:[Zz]|[+-]\d{2}:?\d{2})$');
  static final RegExp _dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Parses an API timestamp into local time.
  ///
  /// Per the backend (mobile API doc §7, corrected 2026-11-19):
  ///
  /// * no offset (`2026-11-19T16:26:14.553115`, almost every field and the
  ///   envelope `timestamp`) is **UTC** — `DateTime.parse` alone would read
  ///   it as device-local time, six hours early in Bangladesh;
  /// * a `Z` or an explicit offset (campaign `startAt`, `endAt`,
  ///   `campaignEndAt`) is kept as sent;
  /// * a date with no time (`yyyy-MM-dd`) is a Bangladesh calendar day and
  ///   is not converted: it comes back as local midnight of that same date.
  static DateTime? parse(Object? raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return null;
    if (_dateOnly.hasMatch(text)) return DateTime.tryParse(text);
    if (_zone.hasMatch(text)) return DateTime.tryParse(text)?.toLocal();
    return DateTime.tryParse('${text}Z')?.toLocal();
  }
}
