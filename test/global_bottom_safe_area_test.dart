import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/main.dart';

void main() {
  testWidgets('ZaatraApp reserves bottom system nav bar space without double-padding',
      (tester) async {
    double? childBottomPadding;
    const markerKey = Key('bottom_marker');

    // Simulate an Android 3-button navigation bar (48px bottom inset at 1.0 DPR)
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      ZaatraApp(
        initialScreen: Builder(
          builder: (context) {
            childBottomPadding = MediaQuery.of(context).padding.bottom;
            return const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(key: markerKey, height: 20, width: 100),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();

    // Child bottom edge stops 48px above the physical screen bottom (800 - 48 = 752)
    expect(tester.getBottomRight(find.byKey(markerKey)).dy, 752);
    // Descendant SafeArea / MediaQuery sees 0 bottom padding (no double-padding)
    expect(childBottomPadding, 0);

    // Simulate software keyboard open (padding.bottom drops to 0)
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    // Marker sits flush above keyboard (800 - 300 = 500) with no extra nav-bar gap
    expect(tester.getBottomRight(find.byKey(markerKey)).dy, 500);
  });
}
