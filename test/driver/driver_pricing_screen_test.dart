import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/core/theme/app_theme.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_pricing_screen.dart';

void main() {
  testWidgets(
    'Direct A→B ride shows only Full Route card and no Auto-sync toggle',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool publishCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DriverPricingScreen(
            draftId: 'DRF-DIRECT',
            rideDetails: const {
              'pickupLocation': 'Hyderabad',
              'destinationLocation': 'Zami Navi Pothavaram',
              'price': 500,
              'intermediatePickups': [],
            },
            onConfirmAndPublish: (_) async {
              publishCalled = true;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit price per seat'), findsOneWidget);
      expect(find.text('Direct route fare'), findsOneWidget);
      expect(find.text('FULL ROUTE'), findsOneWidget);
      expect(find.textContaining('Auto-sync'), findsNothing);
      expect(find.textContaining('From Hyderabad'), findsNothing);
      expect(find.text('Reset all'), findsNothing);
      expect(find.text('Confirm prices'), findsOneWidget);

      await tester.tap(find.text('Confirm prices'));
      await tester.pump();
      expect(publishCalled, isTrue);
    },
  );

  testWidgets(
    '4-stop ride shows 6 pairs, auto-syncs base leg edits, supports custom override & reset',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DriverPricingScreen(
            draftId: 'DRF-MULTI',
            rideDetails: const {
              'pickupLocation': 'Hyderabad',
              'destinationLocation': 'Suryapet',
              'price': 600,
              'intermediatePickups': [
                {
                  'pickupId': 'PKP-1',
                  'name': 'Secunderabad',
                  'priceFromOrigin': 100,
                },
                {
                  'pickupId': 'PKP-2',
                  'name': 'Nalgonda',
                  'priceFromOrigin': 400,
                },
              ],
            },
            onConfirmAndPublish: (_) async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('All 6 pickup–drop combinations shown'), findsOneWidget);
      expect(find.textContaining('Auto-sync'), findsNothing);
      expect(find.text('From Hyderabad (2 drops)'), findsOneWidget);

      // Base leg Hyderabad → Secunderabad (₹100): tap + to bump to ₹110
      await tester.tap(find.byIcon(Icons.add_rounded).at(1));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      // Combined fares Hyderabad → Nalgonda (₹400→₹410) & Full Route (₹600→₹610) auto-sync!
      expect(find.text('₹110'), findsOneWidget);
      expect(find.text('₹410'), findsOneWidget);
      expect(find.text('₹610'), findsOneWidget);

      // Tap Full Route price pill (₹610) to open direct edit sheet
      await tester.tap(find.text('₹610').first);
      await tester.pumpAndSettle();
      expect(find.text('Set price: Hyderabad → Suryapet'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '650');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('₹650'), findsOneWidget);
      expect(find.text('Custom · Reset'), findsOneWidget);

      // Reset single custom segment back to auto-synced ₹610
      await tester.tap(find.text('Custom · Reset'));
      await tester.pumpAndSettle();
      expect(find.text('₹610'), findsOneWidget);
      expect(find.text('Custom · Reset'), findsNothing);

      // Scroll to verify remaining origin groups are rendered
      await tester.scrollUntilVisible(
        find.text('From Secunderabad (2 drops)'),
        200,
      );
      expect(find.text('From Secunderabad (2 drops)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('From Nalgonda (1 drop)'),
        200,
      );
      expect(find.text('From Nalgonda (1 drop)'), findsOneWidget);
    },
  );
}
