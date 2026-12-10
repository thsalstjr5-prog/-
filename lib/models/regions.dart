import 'dart:math' as math;

/// 출발지·도착지로 고르는 지역 (시청·군청 근처 좌표).
/// 따로 주소 검색 API 를 쓰지 않으려고 앱 안에 넣어 둬요.
class Region {
  const Region(this.name, this.lat, this.lng);

  final String name;
  final double lat;
  final double lng;
}

const regions = <Region>[
  Region('서울', 37.5665, 126.9780),
  Region('인천', 37.4563, 126.7052),
  Region('수원', 37.2636, 127.0286),
  Region('파주', 37.7600, 126.7800),
  Region('평택', 36.9921, 127.1129),
  Region('이천', 37.2720, 127.4350),
  Region('여주', 37.2984, 127.6370),
  Region('가평', 37.8315, 127.5105),
  Region('양평', 37.4917, 127.4876),
  Region('춘천', 37.8813, 127.7298),
  Region('홍천', 37.6970, 127.8888),
  Region('원주', 37.3422, 127.9202),
  Region('평창', 37.3705, 128.3903),
  Region('정선', 37.3807, 128.6608),
  Region('영월', 37.1836, 128.4617),
  Region('태백', 37.1641, 128.9856),
  Region('강릉', 37.7519, 128.8761),
  Region('속초', 38.2070, 128.5918),
  Region('양양', 38.0754, 128.6190),
  Region('동해', 37.5247, 129.1143),
  Region('삼척', 37.4499, 129.1652),
  Region('청주', 36.6424, 127.4890),
  Region('충주', 36.9910, 127.9259),
  Region('제천', 37.1326, 128.1910),
  Region('단양', 36.9846, 128.3655),
  Region('천안', 36.8151, 127.1139),
  Region('아산', 36.7898, 127.0019),
  Region('당진', 36.8898, 126.6459),
  Region('서산', 36.7848, 126.4503),
  Region('태안', 36.7456, 126.2979),
  Region('보령', 36.3333, 126.6127),
  Region('공주', 36.4466, 127.1190),
  Region('부여', 36.2757, 126.9098),
  Region('논산', 36.1872, 127.0987),
  Region('금산', 36.1088, 127.4881),
  Region('세종', 36.4800, 127.2890),
  Region('대전', 36.3504, 127.3845),
  Region('전주', 35.8242, 127.1480),
  Region('군산', 35.9676, 126.7366),
  Region('익산', 35.9483, 126.9577),
  Region('무주', 36.0070, 127.6608),
  Region('남원', 35.4164, 127.3904),
  Region('광주', 35.1595, 126.8526),
  Region('담양', 35.3211, 126.9882),
  Region('곡성', 35.2820, 127.2920),
  Region('구례', 35.2025, 127.4627),
  Region('순천', 34.9507, 127.4872),
  Region('여수', 34.7604, 127.6622),
  Region('광양', 34.9407, 127.6959),
  Region('보성', 34.7715, 127.0800),
  Region('고흥', 34.6110, 127.2850),
  Region('강진', 34.6420, 126.7670),
  Region('해남', 34.5733, 126.5992),
  Region('완도', 34.3110, 126.7550),
  Region('목포', 34.8118, 126.3922),
  Region('대구', 35.8714, 128.6014),
  Region('김천', 36.1398, 128.1136),
  Region('구미', 36.1195, 128.3446),
  Region('상주', 36.4109, 128.1590),
  Region('문경', 36.5865, 128.1867),
  Region('안동', 36.5684, 128.7294),
  Region('영주', 36.8057, 128.6240),
  Region('봉화', 36.8931, 128.7325),
  Region('청송', 36.4359, 129.0571),
  Region('영덕', 36.4150, 129.3650),
  Region('울진', 36.9930, 129.4004),
  Region('포항', 36.0190, 129.3435),
  Region('경주', 35.8562, 129.2247),
  Region('울산', 35.5384, 129.3114),
  Region('부산', 35.1796, 129.0756),
  Region('양산', 35.3350, 129.0373),
  Region('김해', 35.2285, 128.8894),
  Region('밀양', 35.5038, 128.7467),
  Region('창원', 35.2280, 128.6811),
  Region('합천', 35.5666, 128.1658),
  Region('거창', 35.6867, 127.9095),
  Region('함양', 35.5205, 127.7251),
  Region('산청', 35.4156, 127.8734),
  Region('진주', 35.1800, 128.1076),
  Region('하동', 35.0674, 127.7513),
  Region('남해', 34.8376, 127.8924),
  Region('통영', 34.8544, 128.4331),
  Region('거제', 34.8806, 128.6211),
  Region('제주', 33.4996, 126.5312),
  Region('서귀포', 33.2541, 126.5600),
];

/// 두 지점 사이 거리 (km)
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// 그 좌표에서 가장 가까운 지역
Region nearestRegion(double lat, double lng) {
  var best = regions.first;
  var bestD = double.infinity;
  for (final r in regions) {
    final d = distanceKm(lat, lng, r.lat, r.lng);
    if (d < bestD) {
      bestD = d;
      best = r;
    }
  }
  return best;
}
