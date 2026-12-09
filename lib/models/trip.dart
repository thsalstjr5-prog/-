import 'place.dart';

/// 여행 일정: 날마다 갈 곳을 순서대로 담아둬요.
/// 한 장소는 일정 전체에서 한 번만 들어가요.
class Trip {
  Trip([List<List<Place>>? days, this.startDate])
      : days = (days == null || days.isEmpty) ? [<Place>[]] : days;

  /// days[0] 이 1일째. 날은 항상 하나 이상 있어요.
  final List<List<Place>> days;

  /// 여행 첫날. 정하지 않았으면 null 이고 "1일째, 2일째" 로 보여요.
  DateTime? startDate;

  /// [day] 번째 날의 실제 날짜 (첫날을 정했을 때만).
  DateTime? dateOf(int day) {
    final s = startDate;
    if (s == null) return null;
    // 시간대·서머타임과 상관없이 하루씩 더하려고 연·월·일로 만들어요.
    return DateTime(s.year, s.month, s.day + day);
  }

  /// "12월 20일 (토)" 또는 "1일째"
  String dayLabel(int day) {
    final d = dateOf(day);
    if (d == null) return '${day + 1}일째';
    return '${d.month}월 ${d.day}일 (${weekdayKo(d)})';
  }

  /// 짧게: "20일 (토)" 또는 "1일째"
  String dayShort(int day) {
    final d = dateOf(day);
    if (d == null) return '${day + 1}일째';
    return '${d.day}일 (${weekdayKo(d)})';
  }

  static String weekdayKo(DateTime d) => const ['월', '화', '수', '목', '금', '토', '일'][d.weekday - 1];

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
        if (startDate != null)
          'start': '${startDate!.year}-${startDate!.month}-${startDate!.day}',
        'days': [
          for (final d in days) [for (final p in d) p.toJson()],
        ],
      };

  static Trip fromJson(Map<String, dynamic> j) {
    final raw = j['days'];
    if (raw is! List) return Trip();
    return Trip(_parseDays(raw), _parseDate(j['start']));
  }

  static DateTime? _parseDate(Object? v) {
    final parts = '${v ?? ''}'.split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.contains(null)) return null;
    return DateTime(parts[0]!, parts[1]!, parts[2]!);
  }

  static List<List<Place>> _parseDays(List raw) {
    return [
      for (final d in raw)
        [
          if (d is List)
            for (final p in d)
              if (p is Map<String, dynamic>) ?Place.fromJson(p),
        ],
    ];
  }
}
