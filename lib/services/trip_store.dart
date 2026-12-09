import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';
import '../models/trip.dart';

/// 일정을 들고 있다가 바뀔 때마다 폰 안에 저장해요. (서버로 보내지 않아요)
class TripStore extends ChangeNotifier {
  TripStore._(this._prefs, this._trip);

  static const _key = 'trip_v1';

  final SharedPreferences _prefs;
  final Trip _trip;
  int _selectedDay = 0;

  static Future<TripStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    var trip = Trip();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        trip = Trip.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return TripStore._(prefs, trip);
  }

  List<List<Place>> get days => _trip.days;
  int get placeCount => _trip.placeCount;
  int? dayOf(String placeId) => _trip.dayOf(placeId);

  /// 지도에 동선을 그릴 날(0부터).
  int get selectedDay => _selectedDay.clamp(0, _trip.days.length - 1);
  List<Place> get selectedPlaces => _trip.days[selectedDay];

  void selectDay(int day) {
    if (day == _selectedDay) return;
    _selectedDay = day;
    notifyListeners();
  }

  void add(Place p, int day) {
    _trip.add(p, day);
    _selectedDay = day;
    _changed();
  }

  void remove(String placeId) {
    _trip.remove(placeId);
    _changed();
  }

  void move(int day, int index, int delta) {
    _trip.move(day, index, delta);
    _changed();
  }

  void addDay() {
    _trip.addDay();
    _selectedDay = _trip.days.length - 1;
    _changed();
  }

  void removeDay(int day) {
    _trip.removeDay(day);
    if (_selectedDay >= _trip.days.length) _selectedDay = _trip.days.length - 1;
    _changed();
  }

  void _changed() {
    notifyListeners();
    _prefs.setString(_key, jsonEncode(_trip.toJson()));
  }
}

/// 동선 색(파랑). 맛집 주황·관광지 초록과 헷갈리지 않게.
const routeColor = Color(0xFF1971C2);

String dayLabel(int day) => '${day + 1}일째';
