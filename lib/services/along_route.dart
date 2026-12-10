import 'dart:math' as math;

import '../models/place.dart';
import '../models/regions.dart';

/// 가는 길 한 구간: "천안 근처, 출발 후 약 80km" 와 그 주변 장소들.
class AlongGroup {
  AlongGroup({required this.near, required this.km, required this.places});

  final String near;
  final int km;
  final List<Place> places;
}

/// 좌표 주변 장소를 가져오는 함수 (TourApi.nearby 를 감싸서 넘겨요).
typedef NearbyFetch = Future<List<Place>> Function(double lat, double lng, int radiusM);

/// 출발지와 도착지를 잇는 직선 위에서 일정 간격으로 점을 찍어요.
/// 출발 바로 근처와 도착지 근처는 빼요 (가는 "길" 에 있는 곳만).
/// 실제 도로가 아니라 직선이라 조금 비껴갈 수 있어서 반경을 넉넉히 잡아요.
List<({double lat, double lng, int km})> alongPoints(
  double fromLat,
  double fromLng,
  double toLat,
  double toLng, {
  int maxPoints = 10,
}) {
  final total = distanceKm(fromLat, fromLng, toLat, toLng);
  if (total < 40) return const [];
  final step = math.max(25.0, total / (maxPoints + 1));
  final pts = <({double lat, double lng, int km})>[];
  for (var d = step; d < total - 15; d += step) {
    final t = d / total;
    pts.add((
      lat: fromLat + (toLat - fromLat) * t,
      lng: fromLng + (toLng - fromLng) * t,
      km: d.round(),
    ));
  }
  return pts;
}

/// 가는 길 구간마다 주변 장소를 모아요. 같은 장소는 처음 나온 구간에만.
Future<List<AlongGroup>> findAlongRoute({
  required double fromLat,
  required double fromLng,
  required double toLat,
  required double toLng,
  required NearbyFetch fetch,
  int radiusM = 15000,
  int perGroup = 8,
  void Function(int done, int total)? onProgress,
}) async {
  final pts = alongPoints(fromLat, fromLng, toLat, toLng);
  final seen = <String>{};
  final groups = <AlongGroup>[];
  for (var i = 0; i < pts.length; i++) {
    final p = pts[i];
    onProgress?.call(i, pts.length);
    List<Place> found;
    try {
      found = await fetch(p.lat, p.lng, radiusM);
    } catch (_) {
      found = const [];
    }
    final fresh = <Place>[];
    for (final f in found) {
      if (seen.add(f.id)) fresh.add(f);
    }
    // 사진 있는 곳(대표 관광지일 때가 많아요)을 앞으로.
    fresh.sort((a, b) => (b.imageUrl.isEmpty ? 0 : 1) - (a.imageUrl.isEmpty ? 0 : 1));
    if (fresh.isEmpty) continue;
    final near = nearestRegion(p.lat, p.lng).name;
    // 같은 지역 이름이 이어지면 한 묶음으로.
    if (groups.isNotEmpty && groups.last.near == near) {
      final g = groups.last;
      final room = perGroup * 2 - g.places.length;
      if (room > 0) g.places.addAll(fresh.take(room));
    } else {
      groups.add(AlongGroup(near: near, km: p.km, places: fresh.take(perGroup).toList()));
    }
  }
  onProgress?.call(pts.length, pts.length);
  return groups;
}
