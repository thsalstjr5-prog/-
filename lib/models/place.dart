import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// 앱에서 다루는 장소 종류. 맛집과 관광지만 보여줘요.
enum PlaceType {
  restaurant('39', '맛집', Palette.persimmon, Icons.restaurant),
  attraction('12', '관광지', Palette.pine, Icons.landscape);

  const PlaceType(this.contentTypeId, this.label, this.color, this.icon);

  /// 한국관광공사 TourAPI 의 관광타입 ID
  final String contentTypeId;
  final String label;
  final Color color;
  final IconData icon;

  static PlaceType? fromContentTypeId(String id) {
    for (final t in values) {
      if (t.contentTypeId == id) return t;
    }
    return null;
  }
}

class Place {
  const Place({
    required this.id,
    required this.type,
    required this.title,
    required this.lat,
    required this.lng,
    this.address = '',
    this.tel = '',
    this.imageUrl = '',
  });

  final String id;
  final PlaceType type;
  final String title;
  final double lat;
  final double lng;
  final String address;
  final String tel;
  final String imageUrl;

  /// 폰에 저장할 때 쓰는 형태.
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.contentTypeId,
        'title': title,
        'lat': lat,
        'lng': lng,
        'address': address,
        'tel': tel,
        'imageUrl': imageUrl,
      };

  /// 저장해 둔 값을 다시 Place 로. 알 수 없는 종류면 null.
  static Place? fromJson(Map<String, dynamic> j) {
    final type = PlaceType.fromContentTypeId('${j['type'] ?? ''}');
    final lat = (j['lat'] as num?)?.toDouble();
    final lng = (j['lng'] as num?)?.toDouble();
    final id = '${j['id'] ?? ''}';
    if (type == null || lat == null || lng == null || id.isEmpty) return null;
    return Place(
      id: id,
      type: type,
      title: '${j['title'] ?? ''}',
      lat: lat,
      lng: lng,
      address: '${j['address'] ?? ''}',
      tel: '${j['tel'] ?? ''}',
      imageUrl: '${j['imageUrl'] ?? ''}',
    );
  }

  /// TourAPI 목록 응답의 item 하나를 Place 로 바꿔요.
  /// 맛집·관광지가 아니거나 좌표가 없으면 null.
  static Place? fromTourItem(Map<String, dynamic> item) {
    final type = PlaceType.fromContentTypeId('${item['contenttypeid'] ?? ''}');
    final lng = double.tryParse('${item['mapx'] ?? ''}');
    final lat = double.tryParse('${item['mapy'] ?? ''}');
    final id = '${item['contentid'] ?? ''}';
    if (type == null || lat == null || lng == null || id.isEmpty) return null;
    if (lat == 0 || lng == 0) return null;
    final addr = [item['addr1'], item['addr2']]
        .map((e) => '${e ?? ''}'.trim())
        .where((e) => e.isNotEmpty)
        .join(' ');
    return Place(
      id: id,
      type: type,
      title: '${item['title'] ?? ''}'.trim(),
      lat: lat,
      lng: lng,
      address: addr,
      tel: '${item['tel'] ?? ''}'.trim(),
      imageUrl: '${item['firstimage'] ?? ''}'.replaceFirst('http://', 'https://'),
    );
  }
}
