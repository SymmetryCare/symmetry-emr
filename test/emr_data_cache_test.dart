import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';

void main() {
  setUp(EmrDataCache.clear);

  test('nothing cached means load (and show a skeleton)', () {
    expect(EmrDataCache.peek<List<int>>('k'), isNull);
    expect(EmrDataCache.needsRefresh('k'), isTrue);
  });

  test('cached data is returned at once and is fresh', () {
    EmrDataCache.put('k', [1, 2]);
    expect(EmrDataCache.peek<List<int>>('k'), [1, 2]);
    expect(EmrDataCache.needsRefresh('k'), isFalse);
  });

  test('a saved change makes it stale but keeps it to show', () {
    EmrDataCache.put('k', [1]);
    EmrDataVersion.bump();
    expect(EmrDataCache.needsRefresh('k'), isTrue);
    expect(EmrDataCache.peek<List<int>>('k'), [1]);
  });

  test('older than maxAge is stale', () {
    EmrDataCache.put('k', [1]);
    expect(EmrDataCache.needsRefresh('k', maxAge: const Duration(microseconds: -1)), isTrue);
  });

  test('only writes count as changes', () {
    expect(EmrDataVersion.changesData('GET', '/a', 200), isFalse);
    expect(EmrDataVersion.changesData('PATCH', '/visit/1', 200), isTrue);
    expect(EmrDataVersion.changesData('PATCH', '/visit/1', 500), isFalse);
    expect(EmrDataVersion.changesData('POST', '/notification/read', 200), isFalse);
  });
}
