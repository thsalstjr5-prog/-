import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/services/tour_api.dart';

void main() {
  test('맛집·관광지만 남기고 나머지 종류는 버린다', () {
    const body = '''
{"response":{"header":{"resultCode":"0000","resultMsg":"OK"},
"body":{"items":{"item":[
 {"contentid":"1","contenttypeid":"39","title":"할매국밥","mapx":"129.07","mapy":"35.17","addr1":"부산 중구","tel":"051-000-0000","firstimage":"http://img/a.jpg"},
 {"contentid":"2","contenttypeid":"12","title":"해운대","mapx":"129.16","mapy":"35.16","addr1":"부산 해운대구"},
 {"contentid":"3","contenttypeid":"32","title":"호텔","mapx":"129.1","mapy":"35.1"},
 {"contentid":"4","contenttypeid":"12","title":"좌표없음","mapx":"","mapy":""}
]},"numOfRows":10,"pageNo":1,"totalCount":4}}}''';
    final places = TourApi.parseList(body);
    expect(places.map((p) => p.title), ['할매국밥', '해운대']);
    expect(places.first.type, PlaceType.restaurant);
    expect(places.first.lat, 35.17);
    expect(places.first.lng, 129.07);
    expect(places.first.imageUrl, 'https://img/a.jpg');
    expect(places.last.type, PlaceType.attraction);
  });

  test('결과가 하나일 때 item 이 객체로 와도 읽는다', () {
    const body = '{"response":{"header":{"resultCode":"0000"},"body":{"items":{"item":'
        '{"contentid":"9","contenttypeid":"12","title":"불국사","mapx":"129.33","mapy":"35.79"}}}}}';
    expect(TourApi.parseList(body).single.title, '불국사');
  });

  test('결과가 없으면 빈 목록', () {
    const body = '{"response":{"header":{"resultCode":"0000"},"body":{"items":"","totalCount":0}}}';
    expect(TourApi.parseList(body), isEmpty);
  });

  test('키 오류(XML 응답)는 알기 쉬운 메시지로', () {
    const body = '<OpenAPI_ServiceResponse><cmmMsgHeader><returnAuthMsg>SERVICE_KEY_IS_NOT_REGISTERED_ERROR</returnAuthMsg></cmmMsgHeader></OpenAPI_ServiceResponse>';
    expect(() => TourApi.parseList(body), throwsA(isA<TourApiException>()));
  });
}
