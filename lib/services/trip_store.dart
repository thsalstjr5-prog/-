import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';
import '../models/trip.dart';

/// 일정을 들고 있다가 바뀔 때마다 폰 안에 저장해요. (서버로 보내지 않아요)
class TripStore extends ChangeNotifier {
  TripStore._(this._prefs, this._trip, this._visited);

  static const _key = 'trip_v1';
  static const _visitedKey = 'visited_v1';

  final SharedPreferences _prefs;
  final Trip _trip;

  /// 다녀온 곳 (id → 장소). 일정과 따로 남아서, 일정을 지워도 지도에 남아요.
  final Map<String, Place> _visited;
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
    final visited = <String, Place>{};
    final rawVisited = prefs.getString(_visitedKey);
    if (rawVisited != null) {
      try {
        for (final j in jsonDecode(rawVisited) as List) {
          final p = Place.fromJson(j as Map<String, dynamic>);
          if (p != null) visited[p.id] = p;
        }
      } catch (_) {}
    }
    return TripStore._(prefs, trip, visited);
  }

  List<List<Place>> get days => _trip.days;
  int get placeCount => _trip.placeCount;
  int? dayOf(String placeId) => _trip.dayOf(placeId);

  /// 여행 첫날 (정하지 않았으면 null)
  DateTime? get startDate => _trip.startDate;
  String dayLabel(int day) => _trip.dayLabel(day);
  String dayShort(int day) => _trip.dayShort(day);
  DateTime? dateOf(int day) => _trip.dateOf(day);

  void setStartDate(DateTime? d) {
    _trip.startDate = d == null ? null : DateTime(d.year, d.month, d.day);
    _changed();
  }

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

  bool isVisited(String placeId) => _visited.containsKey(placeId);
  Iterable<Place> get visitedPlaces => _visited.values;

  /// "다녀왔어요" 누르기 / 다시 누르면 취소.
  void toggleVisited(Place p) {
    if (_visited.remove(p.id) == null) _visited[p.id] = p;
    notifyListeners();
    _prefs.setString(_visitedKey, jsonEncode([for (final v in _visited.values) v.toJson()]));
  }

  void _changed() {
    notifyListeners();
    _prefs.setString(_key, jsonEncode(_trip.toJson()));
  }
}
