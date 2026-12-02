import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/models/host_property_inventory.dart';
import 'package:zaatra_app/services/host_api_service.dart';
import 'package:zaatra_app/views/screens/host_updated/host_updated.dart';
import 'package:zaatra_app/views/screens/host_updated/widgets/host_inventory_section.dart';

Json inventory(String id, List<Json> units) => {
      'success': true,
      'propertyId': id,
      'propertyName': 'Property $id',
      'unitsCount': units.length,
      'milestones': {
        for (var step = 1; step <= 3; step++)
          'step$step': {
            'title': 'Stage $step',
            'isCompleted': step == 1,
            if (step == 2) 'units': units,
          },
      },
    };

void main() {
  testWidgets('listing groups units by identity and checks the created unit ID',
      (tester) async {
    final data = inventory('P', [
      {'unitId': 'A', 'listingPurpose': 'event', 'roomName': 'Hall'},
      {'unitId': 'B', 'roomName': 'Room'},
      {'unitId': 'C', 'roomName': 'Legacy'}
    ]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HostInventorySection(
      propertyId: 'P',
      revision: 1,
      expectedUnit: 'missing',
      unitTypes: const {'B': 'stay'},
      load: (id) async => HostPropertyInventory.fromJson(data, id),
    ))));
    await tester.pumpAndSettle();
    for (final title in [
      'Event units',
      'Stay units',
      'Units with unspecified purpose',
      'Hall',
      'Room',
      'Legacy'
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.textContaining('not visible in inventory'), findsOneWidget);
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  final stay = {'unitId': 'S', 'roomName': 'Suite'};
  final event = {'unitId': 'E', 'unitName': 'Hall', 'listingPurpose': 'event'};

  test('preserves optional metadata groups and option keys', () {
    expect(HostReferenceMetadata.fromJson({}).eventMetadata, isNull);
    final meta = HostReferenceMetadata.fromJson({
      'eventMetadata': {'categories': []},
      'step3Metadata': {
        'launchModes': [
          {'key': 'sync_calendar', 'title': 'Sync'}
        ]
      }
    });
    expect(meta.eventMetadata!.categories, isEmpty);
    expect(meta.step3Metadata!.launchModes!.single.key, 'sync_calendar');
  });

  test('authenticated request uses canonical path and validates inventory',
      () async {
    HostApiService.useStaticData = false;
    SharedPreferences.setMockInitialValues({'authToken': 'test-only'});
    for (final cards in <List<Json>>[
      [],
      [stay],
      [event],
      [event, stay],
      [stay, event]
    ]) {
      final result = await http.runWithClient(
          () => HostApiService.getPropertyInventory('P'),
          () => MockClient((request) async {
                expect(request.method, 'GET');
                expect(request.url.path, '/api/hosts/properties/P/units');
                expect(request.headers['Authorization'], 'Bearer test-only');
                return http.Response(jsonEncode(inventory('P', cards)), 200);
              }));
      expect(result.units.map((e) => e.id), cards.map((e) => e['unitId']));
      if (cards.contains(stay)) {
        expect(result.units.firstWhere((e) => e.id == 'S').purpose, isNull);
      }
    }
    for (final bad in [
      inventory('wrong', []),
      inventory('P', [])..remove('milestones'),
      inventory('P', [stay, stay])
    ]) {
      expect(() => HostPropertyInventory.fromJson(bad, 'P'),
          throwsFormatException);
    }
    await http.runWithClient(() async {
      await expectLater(
          HostApiService.getPropertyInventory('P'), throwsStateError);
    }, () => MockClient((_) async => http.Response('{}', 403)));
  });

  testWidgets('deleting the second unsaved card preserves the first',
      (tester) async {
    const draft = HostUpdatedPropertyDraft(units: [
      {'roomName': 'First draft'},
      {'roomName': 'Second draft'}
    ]);
    await tester.pumpWidget(
        const MaterialApp(home: HostScreen19PostUnitHub(draft: draft)));
    final second = find.ancestor(
        of: find.text('Second draft'), matching: find.byType(Card));
    final delete = find.descendant(of: second, matching: find.text('Delete'));
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Delete')));
    await tester.pumpAndSettle();
    expect(find.text('Second draft'), findsNothing);
    expect(find.text('First draft'), findsOneWidget);
  });

  for (final postUnit in [false, true]) {
    testWidgets(
        'hub postUnit=$postUnit handles refresh, retry, property changes and missing ID',
        (tester) async {
      final pending = <Completer<HostPropertyInventory>>[];
      Future<HostPropertyInventory> load(String id) {
        final c = Completer<HostPropertyInventory>();
        pending.add(c);
        return c.future;
      }

      Future<void> show(String id) async {
        final draft = HostUpdatedPropertyDraft(propertyId: id);
        await tester.pumpWidget(MaterialApp(
            home: postUnit
                ? HostScreen19PostUnitHub(draft: draft, loadInventory: load)
                : HostScreen15PropertyHub(draft: draft, loadInventory: load)));
      }

      await show('');
      expect(pending, isEmpty);
      await show('A');
      await show('B');
      pending[1].complete(
          HostPropertyInventory.fromJson(inventory('B', [event, stay]), 'B'));
      await tester.pump();
      pending[0]
          .complete(HostPropertyInventory.fromJson(inventory('A', []), 'A'));
      await tester.pump();
      expect(find.text('Property B'), findsOneWidget);
      expect(find.text('Hall'), findsOneWidget);
      expect(find.text('Suite'), findsOneWidget);
      final second = find.byKey(const ValueKey('S'));
      expect(find.descendant(of: second, matching: find.text('Delete')),
          findsNothing);
      await tester.ensureVisible(find.text('Refresh'));
      await tester.tap(find.text('Refresh'));
      await tester.pump();
      pending.last.completeError(StateError('unauthorized'));
      await tester.pump();
      expect(find.text('Suite'), findsOneWidget);
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pump();
      pending.last
          .complete(HostPropertyInventory.fromJson(inventory('B', []), 'B'));
      await tester.pump();
      expect(find.text('No saved units yet.'), findsOneWidget);
      expect(find.byType(HostInventorySection), findsOneWidget);
    });
  }
}
