import 'place.dart';

/// 여행 일정: 날마다 갈 곳을 순서대로 담아둬요.
/// 한 장소는 일정 전체에서 한 번만 들어가요.
class Trip {
  Trip([List<List<Place>>? days])
      : days = (days == null || days.isEmpty) ? [<Place>[]] : days;

  /// days[0] 이 1일째. 날은 항상 하나 이상 있어요.
  final List<List<Place>> days;

  int get placeCount => days.fold(0, (n, d) => n + d.length);

  /// 그 장소가 들어있는 날(0부터). 없으면 null.
  int? dayOf(String placeId) {
    for (var i = 0; i < days.length; i++) {
      if (days[i].any((p) => p.id == placeId)) return i;
    }
    return null;
  }

  /// [day] 날의 맨 끝에 담아요. [day] 가 날 수와 같으면 새 날을 만들어요.
  /// 이미 다른 날에 있던 곳이면 그 날에서 옮겨와요.
  void add(Place place, int day) {
    assert(day >= 0 && day <= days.length);
    remove(place.id);
    if (day >= days.length) days.add(<Place>[]);
    days[day].add(place);
  }

  void remove(String placeId) {
    for (final d in days) {
      d.removeWhere((p) => p.id == placeId);
    }
  }

  /// [day] 날의 [index] 번째 장소를 [delta] 칸 옮겨요. (-1 = 앞으로, +1 = 뒤로)
  void move(int day, int index, int delta) {
    final list = days[day];
    final to = index + delta;
    if (index < 0 || index >= list.length || to < 0 || to >= list.length) return;
    list.insert(to, list.removeAt(index));
  }

  void addDay() => days.add(<Place>[]);

  /// 날을 통째로 지워요. 마지막 남은 하루는 비우기만 해요.
  void removeDay(int day) {
    if (days.length == 1) {
      days.first.clear();
    } else {
      days.removeAt(day);
    }
  }

  Map<String, dynamic> toJson() => {
        'days': [
          for (final d in days) [for (final p in d) p.toJson()],
        ],
      };

  static Trip fromJson(Map<String, dynamic> j) {
    final raw = j['days'];
    if (raw is! List) return Trip();
    return Trip([
      for (final d in raw)
        [
          if (d is List)
            for (final p in d)
              if (p is Map<String, dynamic>) ?Place.fromJson(p),
        ],
    ]);
  }
}
