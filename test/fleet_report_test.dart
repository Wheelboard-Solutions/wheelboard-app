import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelboard/screens/CompanyTransport/fleet_report_screen.dart';
import 'package:wheelboard/services/fleet_report_service.dart';

class _Reports extends FleetReportService {
  final calls = <String>[];
  bool fail = false;

  @override
  Future<FleetReport> fetch(String month) async {
    calls.add(month);
    if (fail) throw Exception('offline');
    return FleetReport.fromJson({
      'month': month,
      'previousMonth': '2026-11',
      'fleetName': 'Fleet for $month',
      'accountId': 'F123',
      'sections': [
        {
          'title': 'Core Performance & Financial Metrics',
          'rows': [
            {
              'label': 'Fleet Uptime',
              'value': '95%',
              'previous': '91%',
              'improvement': '4 pp',
            },
            {'label': 'Maintenance savings', 'value': '—'},
          ],
        },
      ],
      'notes': ['Unavailable data is shown with a dash.'],
    });
  }
}

void main() {
  test('month changes at IST midnight even across a year boundary', () {
    expect(
      fleetReportingMonth(DateTime.utc(2026, 12, 31, 18, 29)),
      DateTime.utc(2026, 12),
    );
    expect(
      fleetReportingMonth(DateTime.utc(2026, 12, 31, 18, 30)),
      DateTime.utc(2027, 1),
    );
  });

  testWidgets(
    'renders comparisons and navigates without requesting future months',
    (tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _Reports();
      await tester.pumpWidget(
        MaterialApp(home: FleetReportScreen(service: service)),
      );
      await tester.pumpAndSettle();
      expect(find.text('95%'), findsOneWidget);
      expect(find.textContaining('91%'), findsOneWidget);
      expect(find.text('Improvement · 4 pp'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Save or share PDF'), findsOneWidget);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(service.calls, hasLength(1));
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(service.calls[1], isNot(service.calls.first));
      expect(find.text('Fleet for ${service.calls.last}'), findsOneWidget);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(service.calls.last, service.calls.first);
    },
  );

  testWidgets('failed report can be retried for the selected month', (
    tester,
  ) async {
    final service = _Reports()..fail = true;
    await tester.pumpWidget(
      MaterialApp(home: FleetReportScreen(service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save or share PDF'), findsNothing);
    service.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(service.calls, [service.calls.first, service.calls.first]);
    expect(find.text('Save or share PDF'), findsOneWidget);
  });
}
