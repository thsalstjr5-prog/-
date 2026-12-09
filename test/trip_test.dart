import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/models/place.dart';
import 'package:mom_travel_map/models/trip.dart';

Place _p(String id) => Place(
      id: id,
      type: PlaceType.attraction,
      title: '장소$id',
      lat: 35.0 + int.parse(id) / 100,
      lng: 129.0,
      address: '부산',
    );

List<String> _ids(Trip t, int day) => t.days[day].map((p) => p.id).toList();

void main() {
  test('처음엔 빈 1일째 하나', () {
    final t = Trip();
    expect(t.days.length, 1);
    expect(t.placeCount, 0);
  });

  test('담으면 그 날 맨 끝에, 날 수와 같은 번호면 새 날', () {
    final t = Trip()
      ..add(_p('1'), 0)
      ..add(_p('2'), 0)
      ..add(_p('3'), 1);
    expect(_ids(t, 0), ['1', '2']);
    expect(_ids(t, 1), ['3']);
    expect(t.dayOf('3'), 1);
    expect(t.dayOf('9'), isNull);
  });

  test('같은 곳을 다른 날에 담으면 옮겨진다 (중복 없음)', () {
    final t = Trip()
      ..add(_p('1'), 0)
      ..add(_p('2'), 1)
      ..add(_p('1'), 1);
    expect(_ids(t, 0), isEmpty);
    expect(_ids(t, 1), ['2', '1']);
    expect(t.placeCount, 2);
  });

  test('순서 바꾸기, 끝에서는 더 안 움직인다', () {
    final t = Trip();
    for (final id in ['1', '2', '3']) {
      t.add(_p(id), 0);
    }
    t.move(0, 2, -1);
    expect(_ids(t, 0), ['1', '3', '2']);
    t.move(0, 0, -1);
    t.move(0, 2, 1);
    expect(_ids(t, 0), ['1', '3', '2']);
  });

  test('날 지우기: 마지막 하루는 비우기만', () {
    final t = Trip()
      ..add(_p('1'), 0)
      ..add(_p('2'), 1);
    t.removeDay(0);
    expect(t.days.length, 1);
    expect(_ids(t, 0), ['2']);
    t.removeDay(0);
    expect(t.days.length, 1);
    expect(t.placeCount, 0);
  });

  test('저장했다 불러오면 그대로', () {
    final t = Trip()
      ..add(_p('1'), 0)
      ..add(_p('2'), 1)
      ..add(_p('3'), 1);
    final back = Trip.fromJson(jsonDecode(jsonEncode(t.toJson())));
    expect(_ids(back, 0), ['1']);
    expect(_ids(back, 1), ['2', '3']);
    expect(back.days[1][0].title, '장소2');
    expect(back.days[1][0].lat, 35.02);
    expect(back.days[1][0].type, PlaceType.attraction);
  });

  test('망가진 저장값이면 빈 일정', () {
    expect(Trip.fromJson({'days': 'x'}).placeCount, 0);
    expect(Trip.fromJson({}).days.length, 1);
  });

  test('첫날을 정하면 날짜와 요일로, 달이 넘어가도 맞게', () {
    final t = Trip()
      ..addDay()
      ..addDay();
    expect(t.dayLabel(0), '1일째');
    t.startDate = DateTime(2026, 12, 31);
    expect(t.dayLabel(0), '12월 31일 (목)');
    expect(t.dayLabel(1), '1월 1일 (금)');
    expect(t.dayShort(2), '2일 (토)');
  });

  test('첫날도 저장된다', () {
    final t = Trip()..startDate = DateTime(2027, 3, 5);
    final back = Trip.fromJson(jsonDecode(jsonEncode(t.toJson())));
    expect(back.startDate, DateTime(2027, 3, 5));
    expect(Trip.fromJson(jsonDecode(jsonEncode(Trip().toJson()))).startDate, isNull);
  });
}
