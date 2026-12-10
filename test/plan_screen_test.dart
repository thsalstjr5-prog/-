import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/screens/plan_screen.dart';
import 'package:mom_travel_map/services/trip_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Place _p(String id, String title) =>
    Place(id: id, type: PlaceType.attraction, title: title, lat: 35, lng: 129);

void main() {
  testWidgets('▲ 로 순서를 바꾸고 빼기로 빼고, 날을 추가하면 빈 날이 보인다', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await TripStore.load();
    store.add(_p('1', '불국사'), 0);
    store.add(_p('2', '석굴암'), 0);

    await tester.pumpWidget(MaterialApp(home: PlanScreen(store: store)));
    expect(find.text('2곳'), findsOneWidget);
    expect(find.text('언제 떠나세요?'), findsOneWidget);

    await tester.tap(find.byTooltip('앞으로').last);
    await tester.pump();
    expect(store.days[0].map((p) => p.title), ['석굴암', '불국사']);

    await tester.tap(find.text('일정에서 빼기').first);
    await tester.pump();
    expect(store.days[0].map((p) => p.title), ['불국사']);

    await tester.tap(find.text('날 추가'));
    await tester.pumpAndSettle();
    expect(store.selectedDay, 1);
    expect(find.text('이 날은 아직 비어 있어요'), findsOneWidget);
  });

  testWidgets('첫날을 정하면 날짜와 기간이 보인다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await TripStore.load();
    store.addDay();
    store.setStartDate(DateTime(2026, 12, 19));
    store.selectDay(0);

    await tester.pumpWidget(MaterialApp(home: PlanScreen(store: store)));
    expect(find.text('12월 19일 (토)부터 1박 2일'), findsOneWidget);
    expect(find.text('12월 19일 (토)'), findsOneWidget);
  });

  testWidgets('빈 날 칸을 누르면 그 날을 고른 채 지도로 돌아간다', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await TripStore.load();
    store.add(_p('1', '불국사'), 0);
    store.addDay();
    store.selectDay(0);

    Object? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.push<Object>(
              context, MaterialPageRoute(builder: (_) => PlanScreen(store: store))),
          child: const Text('열기'),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2일째').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 날은 아직 비어 있어요'));
    await tester.pumpAndSettle();

    expect(result, PlanScreen.findPlaces);
    expect(store.selectedDay, 1);
  });
}
