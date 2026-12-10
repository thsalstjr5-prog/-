import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/screens/along_screen.dart';
import 'package:mom_travel_map/services/along_route.dart';

void main() {
  testWidgets('가는 길 목록을 보여주고, 누르면 그 장소를 돌려준다 (좁은 폰, 큰 글씨)', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 760 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    debugSetAlongResult(const Spot('서울', 37.56, 126.97), const Spot('여수', 34.76, 127.66), [
      AlongGroup(near: '구례', km: 260, places: [
        const Place(id: '1', type: PlaceType.attraction, title: '화엄사', lat: 35.25, lng: 127.49,
            address: '전남 구례군 마산면 화엄사로 539'),
      ]),
    ]);
    Object? result;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.push<Place>(
                context, MaterialPageRoute(builder: (_) => const AlongScreen())),
            child: const Text('열기'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('서울 → 여수 가는 길'), findsOneWidget);
    expect(find.text('구례 근처'), findsOneWidget);
    await tester.tap(find.text('화엄사'));
    await tester.pumpAndSettle();
    expect((result as Place).title, '화엄사');
  });
}
