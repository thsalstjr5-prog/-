import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/services/navigation.dart';

void main() {
  test('네이버 지도 길안내 주소에 도착지와 앱 이름이 들어간다', () {
    const p = Place(id: '1', type: PlaceType.attraction, title: '불국사 & 석굴암', lat: 35.79, lng: 129.33);
    final s = naverNaviUri(p).toString();
    expect(s, startsWith('nmap://navigation?'));
    expect(s, contains('dlat=35.79'));
    expect(s, contains('dlng=129.33'));
    expect(s, contains('appname=com.momtravel.map'));
    expect(naverNaviUri(p).queryParameters['dname'], '불국사 & 석굴암');
  });
}
