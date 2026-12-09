import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/screens/plan_screen.dart';
import 'package:mom_travel_map/services/trip_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Place _p(String id, String title) =>
    Place(id: id, type: PlaceType.attraction, title: title, lat: 35, lng: 129);

void main() {
  testWidgets('▲ 로 순서를 바꾸고 ✕ 로 뺀다, 날 추가하면 탭이 생긴다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await TripStore.load();
    store.add(_p('1', '불국사'), 0);
    store.add(_p('2', '석굴암'), 0);

    await tester.pumpWidget(MaterialApp(home: PlanScreen(store: store)));
    expect(find.text('1일째 (2)'), findsOneWidget);

    await tester.tap(find.byTooltip('앞으로').last);
    await tester.pump();
    expect(store.days[0].map((p) => p.title), ['석굴암', '불국사']);

    await tester.tap(find.byTooltip('빼기').first);
    await tester.pump();
    expect(store.days[0].map((p) => p.title), ['불국사']);

    await tester.tap(find.text('날 추가'));
    await tester.pumpAndSettle();
    expect(find.text('2일째 (0)'), findsOneWidget);
    expect(find.textContaining('아직 담은 곳이 없어요'), findsOneWidget);
  });
}
