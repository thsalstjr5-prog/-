import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/services/trip_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('담은 일정이 앱을 다시 켜도 남아있다', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await TripStore.load();
    a.add(const Place(id: '7', type: PlaceType.restaurant, title: '국밥', lat: 35.1, lng: 129.1), 0);
    a.addDay();
    a.add(const Place(id: '8', type: PlaceType.attraction, title: '해변', lat: 35.2, lng: 129.2), 1);
    await Future<void>.delayed(Duration.zero);

    final b = await TripStore.load();
    expect(b.days.length, 2);
    expect(b.days[0].single.title, '국밥');
    expect(b.dayOf('8'), 1);
  });

  test('날을 지우면 고른 날이 범위 안으로 돌아온다', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await TripStore.load();
    s.addDay();
    expect(s.selectedDay, 1);
    s.removeDay(1);
    expect(s.selectedDay, 0);
  });

  test('다녀온 곳은 따로 남고, 다시 누르면 취소된다', () async {
    SharedPreferences.setMockInitialValues({});
    const p = Place(id: '9', type: PlaceType.attraction, title: '불국사', lat: 35.79, lng: 129.33);
    final a = await TripStore.load();
    a.add(p, 0);
    a.toggleVisited(p);
    a.remove('9');
    await Future<void>.delayed(Duration.zero);

    final b = await TripStore.load();
    expect(b.isVisited('9'), isTrue);
    expect(b.visitedPlaces.single.title, '불국사');
    b.toggleVisited(p);
    expect(b.isVisited('9'), isFalse);
  });
}
