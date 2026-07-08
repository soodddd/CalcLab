import 'dart:math';

/// Type of history entry, corresponds to the operation that produced it.
enum HistoryEntryType { calculation, statistics, cleaning, regression }

/// A single history record.
///
/// Records are persisted by [HistoryStore] to SharedPreferences as JSON.
class HistoryEntry {
  /// Unique identifier (timestamp + counter + random).
  final String id;

  /// Category of the entry.
  final HistoryEntryType type;

  /// Expression entered or operation description.
  final String expression;

  /// Result of the operation (string form, preserves significant figures).
  final String result;

  /// When the entry was created.
  final DateTime timestamp;

  /// Optional group name. Defaults to date string `yyyy-MM-dd` when set by
  /// [HistoryStore.add].
  final String? group;

  /// Optional user note.
  final String? note;

  HistoryEntry({
    required this.id,
    required this.type,
    required this.expression,
    required this.result,
    required this.timestamp,
    this.group,
    this.note,
  });

  /// Monotonic counter appended to IDs to guarantee uniqueness even when
  /// two entries are created within the same millisecond.
  static int _counter = 0;

  /// Generates a unique id using the current timestamp, a monotonic counter
  /// and a random number. The counter protects against same-millisecond
  /// collisions; the random number protects against counter reset across
  /// process restarts.
  static String generateId() {
    final rng = Random();
    final ms = DateTime.now().millisecondsSinceEpoch;
    final cnt = (_counter + 1) & 0xFFFF; // 16-bit wrap
    _counter = cnt;
    final rnd = rng.nextInt(0x100000000);
    return '${ms.toRadixString(36)}-'
        '${cnt.toRadixString(36).padLeft(4, '0')}-'
        '${rnd.toRadixString(36).padLeft(6, '0')}';
  }

  /// Convenience factory that auto-generates the [id] and uses [DateTime.now]
  /// as the [timestamp].
  factory HistoryEntry.create({
    required HistoryEntryType type,
    required String expression,
    required String result,
    String? group,
    String? note,
  }) {
    return HistoryEntry(
      id: generateId(),
      type: type,
      expression: expression,
      result: result,
      timestamp: DateTime.now(),
      group: group,
      note: note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'expression': expression,
        'result': result,
        'timestamp': timestamp.toIso8601String(),
        'group': group,
        'note': note,
      };

  /// Parses a [HistoryEntry] from a JSON map.
  ///
  /// Defensive: missing/null fields fall back to safe defaults rather than
  /// throwing `TypeError`. An unknown `type` string or an unparseable
  /// `timestamp` still throws (caught by [HistoryStore._readAll] which
  /// skips the malformed record instead of poisoning the whole list).
  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final id = _asString(json['id']) ?? '';
    final type = _parseType(json['type']) ?? HistoryEntryType.calculation;
    final expression = _asString(json['expression']) ?? '';
    final result = _asString(json['result']) ?? '';
    final timestamp = _parseTimestamp(json['timestamp']) ?? DateTime.now();
    final group = _asString(json['group']);
    final note = _asString(json['note']);
    return HistoryEntry(
      id: id,
      type: type,
      expression: expression,
      result: result,
      timestamp: timestamp,
      group: group,
      note: note,
    );
  }

  static String? _asString(dynamic v) {
    if (v == null) return null;
    if (v is String) return v;
    // Coerce numbers and bools to their string form so a slightly off-by-
    // schema record (e.g. id stored as int) does not crash the load.
    return v.toString();
  }

  static HistoryEntryType? _parseType(dynamic v) {
    if (v is! String) return null;
    for (final t in HistoryEntryType.values) {
      if (t.name == v) return t;
    }
    return null;
  }

  static DateTime? _parseTimestamp(dynamic v) {
    if (v is! String) return null;
    try {
      return DateTime.parse(v);
    } catch (_) {
      return null;
    }
  }

  /// Returns a copy of this entry with the given fields replaced.
  ///
  /// Nullable fields ([group], [note]) use a sentinel pattern so callers
  /// can explicitly set them to null by passing `null` (e.g. to clear a
  /// note), distinct from omitting the argument (which keeps the old value).
  HistoryEntry copyWith({
    String? id,
    HistoryEntryType? type,
    String? expression,
    String? result,
    DateTime? timestamp,
    Object? group = _sentinel,
    Object? note = _sentinel,
  }) {
    return HistoryEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      expression: expression ?? this.expression,
      result: result ?? this.result,
      timestamp: timestamp ?? this.timestamp,
      group: identical(group, _sentinel) ? this.group : group as String?,
      note: identical(note, _sentinel) ? this.note : note as String?,
    );
  }

  static const _sentinel = Object();
}
