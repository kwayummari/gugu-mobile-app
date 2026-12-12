import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/screens/models/dashboard/dashboard.dart';
import 'package:gugu/src/screens/models/orders/allOrders.dart';
import 'package:gugu/src/utils/constants/app_const.dart';
import 'components_and_search_test.dart' show SearchGateway;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final directory = Platform.environment['GUGU_UI_FONT_DIR'];
    if (directory == null) return;
    final text = FontLoader('Roboto');
    for (final file in ['roboto-regular.ttf', 'roboto-bold.ttf']) {
      text.addFont(
        File(
          '$directory/$file',
        ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await text.load();
    final icons = FontLoader('MaterialIcons')..addFont(
      File(
        '$directory/materialicons-regular.otf',
      ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
    await icons.load();
  });
  for (final width in [320.0, 390.0, 768.0]) {
    testWidgets('service and worker cards fit $width with larger text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final key = GlobalKey();
      final theme = ThemeData(
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: AppConst.primary,
          surface: Colors.white,
        ),
      );
      Future<void> preview(String name) async {
        final directory = Platform.environment['GUGU_UI_PREVIEW_DIR'];
        if (directory == null || width != 390) return;
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$directory/$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: RepaintBoundary(
            key: key,
            child: Dashboard(gateway: SearchGateway()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Braids'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await preview('mobile-services-refined');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: RepaintBoundary(
            key: key,
            child: ContentsById(
              styleId: 1,
              name: 'Braids',
              amount: '30000',
              gateway: SearchGateway(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alpha Worker'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await preview('mobile-workers-refined');
    });
  }
}
