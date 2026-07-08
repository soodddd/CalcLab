import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'history_model.dart';

/// Persists [HistoryEntry] records to SharedPreferences as a JSON string.
///
/// Robustness features:
/// - All read/write operations are serialized through an internal lock so
///   concurrent calls (e.g. user double-tapping the save button) cannot
///   race and lose data.
/// - A corrupted JSON payload in storage causes `_readAll` to fall back to
///   an empty list instead of throwing, so the history feature stays usable
///   and self-heals on the next successful write.
/// - Each record's `fromJson` is wrapped in a try/catch so a single
///   malformed entry does not poison the whole list.
/// - When the record count exceeds [_maxRecords], the oldest entries are
///   dropped automatically to keep SharedPreferences payload small.
class HistoryStore {
  static const String _key = 'calclab_history';

  /// Hard cap on the number of stored records. SharedPreferences is meant
  /// for small key/value blobs; thousands of records would slow every write
  /// and risk hitting platform size limits.
  static const int _maxRecords = 1000;

  /// Singleton SharedPreferences future. `getInstance` is internally cached
  /// by the plugin, but storing the future avoids re-awaiting the cache
  /// lookup on every operation.
  Future<SharedPreferences>? _prefsFuture;

  Future<SharedPreferences> _prefs() {
    return _prefsFuture ??= SharedPreferences.getInstance();
  }

  // ── Serializing lock ────────────────────────────────────────────────
  // A Future chain that resolves in order. Each call to `_withLock`
  // appends its action to the tail of this chain and returns a Future that
  // completes when the action finishes (success or failure). This turns
  // all read-modify-write operations into an atomic queue, preventing the
  // race where two concurrent `add` calls both read the old list, each
  // append a different entry, and the second write clobbers the first.
  Future<void> _lock = Future<void>.value();

  Future<T> _withLock<T>(Future<T> Function() action) {
    final next = _lock.then((_) => action());
    // Swallow errors on the chain itself so a failing action does not
    // poison subsequent operations. The caller still sees the error via
    // the returned `next` future.
    _lock = next.then((_) {}, onError: (_) {});
    return next;
  }

  /// Adds [entry] to the store. If [HistoryEntry.group] is null, it defaults
  /// to the date portion (`yyyy-MM-dd`) of [HistoryEntry.timestamp].
  Future<void> add(HistoryEntry entry) async {
    await _withLock(() async {
      final prefs = await _prefs();
      final list = await _readAll(prefs);
      final normalized = entry.group == null
          ? entry.copyWith(group: _formatDate(entry.timestamp))
          : entry;
      list.add(normalized);
      _enforceMax(list);
      await _writeAll(prefs, list);
    });
  }

  /// Returns all entries sorted by timestamp descending.
  Future<List<HistoryEntry>> getAll() async {
    return _withLock(() async {
      final prefs = await _prefs();
      final list = await _readAll(prefs);
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  /// Returns entries grouped by date string, with groups sorted descending.
  Future<Map<String, List<HistoryEntry>>> getGroupedByDate() async {
    final all = await getAll();
    final map = <String, List<HistoryEntry>>{};
    for (final entry in all) {
      final key = entry.group ?? _formatDate(entry.timestamp);
      map.putIfAbsent(key, () => <HistoryEntry>[]).add(entry);
    }
    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final k in sortedKeys) k: map[k]!};
  }

  /// Updates [entry] (matched by id). No-op if no entry with the same id.
  Future<void> update(HistoryEntry entry) async {
    await _withLock(() async {
      final prefs = await _prefs();
      final list = await _readAll(prefs);
      final idx = list.indexWhere((e) => e.id == entry.id);
      if (idx >= 0) {
        list[idx] = entry;
        await _writeAll(prefs, list);
      }
    });
  }

  /// Deletes the entry with the given [id]. No-op if not found.
  Future<void> delete(String id) async {
    await _withLock(() async {
      final prefs = await _prefs();
      final list = await _readAll(prefs);
      list.removeWhere((e) => e.id == id);
      await _writeAll(prefs, list);
    });
  }

  /// Removes all entries.
  Future<void> clear() async {
    await _withLock(() async {
      final prefs = await _prefs();
      await prefs.remove(_key);
    });
  }

  /// Removes all entries whose [HistoryEntry.group] equals [group] (or whose
  /// date-formatted timestamp matches [group] when group is null).
  Future<void> deleteByGroup(String group) async {
    await _withLock(() async {
      final prefs = await _prefs();
      final list = await _readAll(prefs);
      list.removeWhere((e) => (e.group ?? _formatDate(e.timestamp)) == group);
      await _writeAll(prefs, list);
    });
  }

  /// Reads all records from storage. Returns an empty list when:
  /// - the key is missing/empty
  /// - the stored JSON cannot be decoded (corruption)
  /// - the top-level JSON value is not a List
  ///
  /// Individual malformed records are skipped rather than aborting the whole
  /// load, so one bad entry cannot make the entire history inaccessible.
  Future<List<HistoryEntry>> _readAll(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <HistoryEntry>[];
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      // Corrupted JSON: treat as empty so the app stays usable and the next
      // successful write repairs the key.
      return <HistoryEntry>[];
    }
    if (decoded is! List) return <HistoryEntry>[];
    final result = <HistoryEntry>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      try {
        result.add(HistoryEntry.fromJson(item));
      } catch (_) {
        // Skip the malformed record; keep the rest.
      }
    }
    return result;
  }

  Future<void> _writeAll(SharedPreferences prefs, List<HistoryEntry> list) {
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    return prefs.setString(_key, encoded);
  }

  /// Trims the list to [_maxRecords] by dropping the oldest entries
  /// (in-place). Sorted comparison is by timestamp ascending so the most
  /// recent records are kept.
  void _enforceMax(List<HistoryEntry> list) {
    if (list.length <= _maxRecords) return;
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final removeCount = list.length - _maxRecords;
    list.removeRange(0, removeCount);
  }

  static String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
