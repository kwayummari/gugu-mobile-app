import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/screens/models/dashboard/dashboard.dart';
import 'package:gugu/src/screens/models/orders/allOrders.dart';
import 'package:gugu/src/screens/models/bottomNavigationBar/bottomNavigationBar.dart';
import 'package:gugu/src/widgets/app_input_text.dart';
import 'package:gugu/src/widgets/app_card.dart';
import 'multi_service_order_test.dart' show FakeGateway;

class SearchGateway extends FakeGateway {
  int calls = 0;
  bool fail = false;
  @override
  Future<dynamic> getStyles(BuildContext context) async {
    calls++;
    if (fail) throw Exception('Network unavailable');
    return {'hairStyle': services};
  }

  @override
  Future<dynamic> getHairDresserById(BuildContext context, String id) async => {
    'hairDresser': [
      {'hairdresserId': 10, 'hairDresserName': 'Alpha Worker'},
      {'hairdresserId': 11, 'hairDresserName': 'Bravo Worker'},
      {'hairdresserId': 12, 'hairDresserName': 'Charlie Worker'},
    ],
  };
}

class ProbePage extends StatefulWidget {
  final int id;
  final Map<int, int> starts;
  const ProbePage({super.key, required this.id, required this.starts});
  @override
  State<ProbePage> createState() => _ProbePageState();
}

class _ProbePageState extends State<ProbePage> {
  int count = 0;
  @override
  void initState() {
    super.initState();
    widget.starts[widget.id] = (widget.starts[widget.id] ?? 0) + 1;
  }

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed:
          () => setState(() {
            count++;
          }),
      child: Text('Page ${widget.id}: $count'),
    ),
  );
}

void main() {
  testWidgets(
    'service search filters locally, clears, and shows an honest no-match state',
    (tester) async {
      final gateway = SearchGateway();
      gateway.services[1]['name'] = 'Kuosha Nywele';
      await tester.pumpWidget(MaterialApp(home: Dashboard(gateway: gateway)));
      await tester.pumpAndSettle();
      expect(find.text('Braids'), findsOneWidget);
      expect(find.text('Price unavailable'), findsNothing);
      await tester.enterText(find.byType(TextField), '  WASH  ');
      await tester.pumpAndSettle();
      expect(find.text('Kuosha Nywele'), findsOneWidget);
      expect(find.text('Braids'), findsNothing);
      expect(gateway.calls, 1);
      await tester.enterText(find.byType(TextField), 'no such service');
      await tester.pumpAndSettle();
      expect(find.text('No services match your search.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Braids'), findsOneWidget);
      expect(gateway.calls, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('service errors are retryable and not an endless skeleton', (
    tester,
  ) async {
    final gateway = SearchGateway()..fail = true;
    await tester.pumpWidget(MaterialApp(home: Dashboard(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load services.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gateway.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Braids'), findsOneWidget);
    expect(gateway.calls, 2);
  });
  for (final entry
      in {
        1: 'Search hairdressers',
        2: 'Search washers',
        3: 'Search wachambuzi',
      }.entries) {
    testWidgets(
      '${entry.value} filters cards and preserves selection after clearing',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ContentsById(
              styleId: entry.key,
              name: 'Service',
              amount: '5000',
              gateway: SearchGateway(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.widgetWithText(TextFormField, entry.value);
        await tester.enterText(field, '  bRaVo  ');
        await tester.pumpAndSettle();
        expect(find.text('Bravo Worker'), findsOneWidget);
        expect(find.text('Alpha Worker'), findsNothing);
        await tester.tap(find.text('Bravo Worker'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Alpha Worker'), findsOneWidget);
        expect(
          tester
              .widgetList<AppCard>(find.byType(AppCard))
              .where((card) => card.selected)
              .length,
          1,
        );
        await tester.enterText(field, 'no match');
        await tester.pumpAndSettle();
        expect(find.text('No workers match your search.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'the existing field respects custom validation and search is optional',
    (tester) async {
      final key = GlobalKey<FormState>();
      final controller = TextEditingController(text: 'accepted');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: key,
              child: AppInputText(
                textfieldcontroller: controller,
                label: 'Custom',
                validate:
                    (value) => value == 'accepted' ? null : 'Invalid value',
              ),
            ),
          ),
        ),
      );
      expect(key.currentState!.validate(), isTrue);
      await tester.enterText(find.byType(TextField), 'wrong');
      expect(key.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Invalid value'), findsOneWidget);
    },
  );
  testWidgets('bottom tabs initialize lazily and retain state when returning', (
    tester,
  ) async {
    final starts = <int, int>{};
    await tester.pumpWidget(
      MaterialApp(
        home: BottomNavigation(
          pages: [for (var i = 0; i < 4; i++) ProbePage(id: i, starts: starts)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(starts, {0: 1});
    await tester.tap(find.text('Page 0: 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    expect(starts, {0: 1, 1: 1});
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Page 0: 1'), findsOneWidget);
    expect(starts, {0: 1, 1: 1});
    expect(tester.takeException(), isNull);
  });
}
