import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calclab/core/storage/history_model.dart';
import 'package:calclab/core/storage/history_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('add a single entry then getAll returns it', () async {
    final store = HistoryStore();
    final entry = HistoryEntry(
      id: 'test-1',
      type: HistoryEntryType.calculation,
      expression: '2+3',
      result: '5',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
    );
    await store.add(entry);

    final all = await store.getAll();
    expect(all.length, 1);
    expect(all.first.id, 'test-1');
    expect(all.first.expression, '2+3');
    expect(all.first.result, '5');
    expect(all.first.type, HistoryEntryType.calculation);
  });

  test('getAll returns entries sorted by timestamp descending', () async {
    final store = HistoryStore();
    final t1 = DateTime(2026, 7, 1, 10, 0, 0);
    final t2 = DateTime(2026, 7, 2, 10, 0, 0);
    final t3 = DateTime(2026, 7, 3, 10, 0, 0);
    await store.add(HistoryEntry(
      id: 'a',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: t1,
    ));
    await store.add(HistoryEntry(
      id: 'c',
      type: HistoryEntryType.calculation,
      expression: '3',
      result: '3',
      timestamp: t3,
    ));
    await store.add(HistoryEntry(
      id: 'b',
      type: HistoryEntryType.calculation,
      expression: '2',
      result: '2',
      timestamp: t2,
    ));

    final all = await store.getAll();
    expect(all.map((e) => e.id).toList(), ['c', 'b', 'a']);
  });

  test('getGroupedByDate groups entries by date and sorts keys desc',
      () async {
    final store = HistoryStore();
    await store.add(HistoryEntry(
      id: 'a',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: DateTime(2026, 7, 1, 10, 0, 0),
    ));
    await store.add(HistoryEntry(
      id: 'b',
      type: HistoryEntryType.calculation,
      expression: '2',
      result: '2',
      timestamp: DateTime(2026, 7, 1, 11, 0, 0),
    ));
    await store.add(HistoryEntry(
      id: 'c',
      type: HistoryEntryType.calculation,
      expression: '3',
      result: '3',
      timestamp: DateTime(2026, 7, 3, 10, 0, 0),
    ));

    final grouped = await store.getGroupedByDate();
    expect(grouped.keys.toList(), ['2026-07-03', '2026-07-01']);
    expect(grouped['2026-07-03']!.length, 1);
    expect(grouped['2026-07-01']!.length, 2);
    expect(grouped['2026-07-01']!.map((e) => e.id).toList(),
        ['b', 'a']); // within group, still desc by timestamp
  });

  test('update modifies note and persists', () async {
    final store = HistoryStore();
    final entry = HistoryEntry(
      id: 'u1',
      type: HistoryEntryType.calculation,
      expression: '1+1',
      result: '2',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
    );
    await store.add(entry);

    await store.update(entry.copyWith(note: 'my note'));

    final all = await store.getAll();
    expect(all.length, 1);
    expect(all.first.note, 'my note');
    expect(all.first.expression, '1+1');
  });

  test('delete removes only the matching entry', () async {
    final store = HistoryStore();
    await store.add(HistoryEntry(
      id: 'keep',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
    ));
    await store.add(HistoryEntry(
      id: 'drop',
      type: HistoryEntryType.calculation,
      expression: '2',
      result: '2',
      timestamp: DateTime(2026, 7, 6, 11, 0, 0),
    ));

    await store.delete('drop');

    final all = await store.getAll();
    expect(all.length, 1);
    expect(all.first.id, 'keep');
  });

  test('clear removes all entries', () async {
    final store = HistoryStore();
    await store.add(HistoryEntry(
      id: 'x',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
    ));
    await store.add(HistoryEntry(
      id: 'y',
      type: HistoryEntryType.statistics,
      expression: 'mean([1,2,3])',
      result: '2',
      timestamp: DateTime(2026, 7, 6, 11, 0, 0),
    ));

    await store.clear();

    final all = await store.getAll();
    expect(all, isEmpty);
  });

  test('JSON serialization round-trips identical data', () {
    final original = HistoryEntry(
      id: 'rt-1',
      type: HistoryEntryType.statistics,
      expression: 'mean([1,2,3])',
      result: '2.0',
      timestamp: DateTime(2026, 7, 6, 15, 30, 45),
      group: '2026-07-06',
      note: 'test note',
    );
    final json = original.toJson();
    final restored = HistoryEntry.fromJson(json);

    expect(restored.id, original.id);
    expect(restored.type, original.type);
    expect(restored.expression, original.expression);
    expect(restored.result, original.result);
    expect(restored.timestamp, original.timestamp);
    expect(restored.group, original.group);
    expect(restored.note, original.note);
  });

  test('data persists across HistoryStore instances (restart)', () async {
    final store1 = HistoryStore();
    await store1.add(HistoryEntry(
      id: 'persist-1',
      type: HistoryEntryType.calculation,
      expression: '1+1',
      result: '2',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
    ));

    // Simulate restart by creating a new instance. SharedPreferences is a
    // singleton backed by the same mock store, so data survives.
    final store2 = HistoryStore();
    final all = await store2.getAll();
    expect(all.length, 1);
    expect(all.first.id, 'persist-1');
    expect(all.first.expression, '1+1');
  });

  test('deleteByGroup removes only entries in that group', () async {
    final store = HistoryStore();
    await store.add(HistoryEntry(
      id: 'g1',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: DateTime(2026, 7, 1, 10, 0, 0),
    ));
    await store.add(HistoryEntry(
      id: 'g2',
      type: HistoryEntryType.calculation,
      expression: '2',
      result: '2',
      timestamp: DateTime(2026, 7, 3, 10, 0, 0),
    ));

    await store.deleteByGroup('2026-07-01');

    final all = await store.getAll();
    expect(all.length, 1);
    expect(all.first.id, 'g2');
  });

  test('add with null group defaults to yyyy-MM-dd date string', () async {
    final store = HistoryStore();
    final entry = HistoryEntry(
      id: 'd1',
      type: HistoryEntryType.calculation,
      expression: '1',
      result: '1',
      timestamp: DateTime(2026, 7, 6, 10, 0, 0),
      // group intentionally null
    );
    await store.add(entry);

    final all = await store.getAll();
    expect(all.first.group, '2026-07-06');
  });
}
