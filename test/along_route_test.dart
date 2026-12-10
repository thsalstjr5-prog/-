import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/models/regions.dart';
import 'package:mom_travel_map/services/along_route.dart';

void main() {
  final seoul = regions.firstWhere((r) => r.name == '서울');
  final yeosu = regions.firstWhere((r) => r.name == '여수');

  test('서울→여수: 출발·도착 근처는 빼고 길 위에 점을 찍는다', () {
    final pts = alongPoints(seoul.lat, seoul.lng, yeosu.lat, yeosu.lng);
    expect(pts.length, inInclusiveRange(8, 10));
    expect(pts.first.km, greaterThanOrEqualTo(25));
    final total = distanceKm(seoul.lat, seoul.lng, yeosu.lat, yeosu.lng);
    expect(pts.last.km, lessThan(total - 15));
    // 점은 남쪽으로 내려가요.
    expect(pts.first.lat, greaterThan(pts.last.lat));
  });

  test('가까우면 추천할 길이 없다', () {
    expect(alongPoints(37.56, 126.97, 37.45, 126.70), isEmpty);
  });

  test('구간마다 장소를 모으고, 같은 장소는 한 번만, 지역 이름을 붙인다', () async {
    var n = 0;
    final groups = await findAlongRoute(
      fromLat: seoul.lat,
      fromLng: seoul.lng,
      toLat: yeosu.lat,
      toLng: yeosu.lng,
      fetch: (lat, lng, r) async {
        n++;
        return [
          Place(id: 'same', type: PlaceType.attraction, title: '어디든', lat: lat, lng: lng),
          Place(id: 'p$n', type: PlaceType.attraction, title: '명소$n', lat: lat, lng: lng),
        ];
      },
    );
    final all = groups.expand((g) => g.places).toList();
    expect(all.where((p) => p.id == 'same').length, 1);
    expect(all.length, n + 1);
    expect(groups.map((g) => g.near), isNot(contains('서울')));
    expect(groups.first.km, lessThan(groups.last.km));
  });
}
