import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/lotto_statistics.dart';
import 'package:luckez/services/lotto_statistics_service.dart';
import 'package:luckez/pages/stats_page.dart';
import 'package:luckez/widgets/stats/number_frequency_list.dart';
import 'package:luckez/widgets/stats/stats_header.dart';
import 'package:luckez/widgets/winning_history_view.dart';

void main() {
  const rounds = [
    LottoWinningRound(round: 100, numbers: [1, 2, 3, 4, 5, 6], bonusNumber: 7),
    LottoWinningRound(
        round: 101, numbers: [1, 8, 9, 10, 11, 12], bonusNumber: 2),
  ];

  Future<void> pumpPage(
    WidgetTester tester, {
    List<LottoWinningRound> data = rounds,
    bool loading = false,
    bool error = false,
    LottoStatisticsService statisticsService = const LottoStatisticsService(),
  }) =>
      tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatsPage(
          winningRounds: data,
          isLoading: loading,
          hasError: error,
          statisticsService: statisticsService,
        )),
      ));

  Future<void> switchView(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
  }

  testWidgets('Calculates only for available frequency data', (tester) async {
    final service = _CountingStatisticsService();
    await pumpPage(tester, statisticsService: service);
    expect(service.calls, 0);
    await pumpPage(tester, loading: true, statisticsService: service);
    await switchView(tester);
    expect(service.calls, 0);
    await pumpPage(tester, error: true, statisticsService: service);
    expect(service.calls, 0);
    await pumpPage(tester, data: [], statisticsService: service);
    expect(service.calls, 0);
    await pumpPage(tester, statisticsService: service);
    expect(service.calls, 1);
    await tester.tap(find.text('보너스 포함'));
    await tester.pumpAndSettle();
    expect(service.calls, 2);
    await switchView(tester);
    await pumpPage(tester,
        data: rounds.take(1).toList(), statisticsService: service);
    expect(service.calls, 2);
    await switchView(tester);
    expect(service.calls, 3);
    final result = tester
        .widget<NumberFrequencyList>(find.byType(NumberFrequencyList))
        .statistics;
    expect(result.roundCount, 1);
    expect(result.includeBonusNumber, isTrue);
  });

  testWidgets(
      'Starts with history in newest-first order and hides bonus filter',
      (tester) async {
    await pumpPage(tester);
    expect(find.text('역대 당첨번호'), findsOneWidget);
    expect(find.text('100회 ~ 101회'), findsOneWidget);
    expect(find.byType(WinningHistoryView), findsOneWidget);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    final titles = tester
        .widgetList<Text>(find.textContaining('회 당첨번호'))
        .map((text) => text.data)
        .toList();
    expect(titles, ['101회 당첨번호', '100회 당첨번호']);
  });

  testWidgets('Both arrows switch views and retain bonus selection',
      (tester) async {
    await pumpPage(tester);
    await switchView(tester);
    expect(find.text('출현 순위'), findsOneWidget);
    await tester.tap(find.text('보너스 포함'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(WinningHistoryView), findsOneWidget);
    await switchView(tester);
    expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true});
  });

  testWidgets('Bonus option still updates frequency counts and ordering',
      (tester) async {
    await pumpPage(tester);
    await switchView(tester);
    var list =
        tester.widget<NumberFrequencyList>(find.byType(NumberFrequencyList));
    expect(list.statistics.frequencies, hasLength(45));
    expect(list.statistics.frequencies.first.number, 1);
    expect(list.statistics.frequencies.first.count, 2);
    expect(
        list.statistics.frequencies
            .singleWhere((item) => item.number == 7)
            .count,
        0);
    await tester.tap(find.text('보너스 포함'));
    await tester.pumpAndSettle();
    list = tester.widget<NumberFrequencyList>(find.byType(NumberFrequencyList));
    expect(
        list.statistics.frequencies
            .singleWhere((item) => item.number == 7)
            .count,
        1);
    expect(list.statistics.frequencies[1].number, 2);
    expect(list.statistics.frequencies[1].count, 2);
    expect(list.statistics.includeBonusNumber, isTrue);
    await tester.tap(find.text('보너스 제외'));
    await tester.pumpAndSettle();
    list = tester.widget<NumberFrequencyList>(find.byType(NumberFrequencyList));
    expect(
        list.statistics.frequencies
            .singleWhere((item) => item.number == 7)
            .count,
        0);
  });

  testWidgets('Summary and ranking preserve numeric labels and progress',
      (tester) async {
    await pumpPage(tester);
    await switchView(tester);
    expect(find.text('출현 요약'), findsOneWidget);
    expect(find.text('2회'), findsOneWidget);
    expect(find.text('0.3회'), findsOneWidget);
    expect(find.text('1번 · 2회'), findsOneWidget);
    expect(find.text('45번 · 0회'), findsOneWidget);
    expect(find.text('2회 · 100.0%'), findsOneWidget);
    expect(find.text('평균보다 +1.7회'), findsOneWidget);
    expect(
        tester
            .widgetList<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .first
            .value,
        1.0);
  });

  testWidgets('Loading state transitions to selected frequency view',
      (tester) async {
    await pumpPage(tester, loading: true);
    expect(find.text('당첨번호 불러오는 중'), findsOneWidget);
    expect(find.byType(WinningHistoryView), findsNothing);
    await switchView(tester);
    expect(find.byType(NumberFrequencyList), findsNothing);
    await pumpPage(tester);
    expect(find.byType(NumberFrequencyList), findsOneWidget);
    expect(find.text('당첨번호 불러오는 중'), findsNothing);
  });

  testWidgets('Error state recovers when valid data arrives', (tester) async {
    await pumpPage(tester, error: true);
    expect(find.text('당첨번호를 불러오지 못했어요'), findsNWidgets(2));
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    await pumpPage(tester);
    expect(find.byType(WinningHistoryView), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
  });

  testWidgets('Empty data renders safely in either view', (tester) async {
    await pumpPage(tester, data: []);
    expect(find.text('당첨번호 데이터 없음'), findsOneWidget);
    expect(find.text('당첨번호 데이터가 없어요'), findsOneWidget);
    await switchView(tester);
    expect(find.byType(NumberFrequencyList), findsNothing);
    expect(find.text('당첨번호 데이터가 없어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1024.0]) {
    testWidgets('History and frequency layouts fit width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpPage(tester);
      expect(tester.takeException(), isNull);
      await switchView(tester);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(StatsHeader)).width,
          lessThanOrEqualTo(480));
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

class _CountingStatisticsService extends LottoStatisticsService {
  int calls = 0;

  @override
  LottoStatistics calculateStatistics({
    required List<LottoWinningRound> rounds,
    required bool includeBonusNumber,
  }) {
    calls++;
    return super.calculateStatistics(
        rounds: rounds, includeBonusNumber: includeBonusNumber);
  }
}
