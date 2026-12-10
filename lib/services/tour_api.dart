import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/place.dart';

class TourApiException implements Exception {
  TourApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 한국관광공사 국문 관광정보 서비스(KorService2) 에서
/// 맛집(39)과 관광지(12)만 가져와요.
class TourApi {
  TourApi({http.Client? client, String? serviceKey})
      : _client = client ?? http.Client(),
        _serviceKey = _normalizeKey(serviceKey ?? AppConfig.tourApiKey);

  static const _base = 'https://apis.data.go.kr/B551011/KorService2';

  final http.Client _client;
  final String _serviceKey;

  /// 공공데이터포털은 Encoding/Decoding 두 가지 키를 줘요.
  /// Encoding 키를 넣어도 동작하도록 한 번 풀어줘요.
  static String _normalizeKey(String key) {
    final k = key.trim();
    if (!k.contains('%')) return k;
    try {
      return Uri.decodeComponent(k);
    } catch (_) {
      return k;
    }
  }

  /// 좌표 주변(반경 m)의 장소를 종류별로 가져와요.
  Future<List<Place>> nearby({
    required double lat,
    required double lng,
    required int radius,
    required Set<PlaceType> types,
    int rowsPerType = 100,
    String arrange = 'E', // 거리순. 'Q' 는 사진 있는 곳만 (수정일순)
  }) async {
    final results = await Future.wait(types.map((t) => _list('locationBasedList2', {
          'mapX': lng.toStringAsFixed(6),
          'mapY': lat.toStringAsFixed(6),
          'radius': radius.clamp(100, 20000).toString(),
          'contentTypeId': t.contentTypeId,
          'arrange': arrange,
          'numOfRows': '$rowsPerType',
        })));
    return results.expand((e) => e).toList();
  }

  /// 이름이나 지역으로 검색해요. (예: "경주", "해운대 밀면")
  Future<List<Place>> search(String keyword, {required Set<PlaceType> types}) async {
    final results = await Future.wait(types.map((t) => _list('searchKeyword2', {
          'keyword': keyword,
          'contentTypeId': t.contentTypeId,
          'arrange': 'O', // 제목순
          'numOfRows': '30',
        })));
    return results.expand((e) => e).toList();
  }

  Future<List<Place>> _list(String op, Map<String, String> params) async {
    if (_serviceKey.isEmpty) {
      throw TourApiException('관광정보 API 키가 설정되지 않았어요.');
    }
    final uri = Uri.parse('$_base/$op').replace(queryParameters: {
      'serviceKey': _serviceKey,
      'MobileOS': 'AND',
      'MobileApp': 'MomTravelMap',
      '_type': 'json',
      'pageNo': '1',
      ...params,
    });
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw TourApiException('인터넷 연결을 확인해 주세요.');
    }
    if (res.statusCode != 200) {
      throw TourApiException('관광정보를 불러오지 못했어요. (${res.statusCode})');
    }
    return parseList(utf8.decode(res.bodyBytes));
  }

  /// 응답 본문을 Place 목록으로 바꿔요. 테스트를 위해 공개.
  static List<Place> parseList(String body) {
    final dynamic json;
    try {
      json = jsonDecode(body);
    } catch (_) {
      // 키 오류 등은 XML 로 와요.
      if (body.contains('SERVICE_KEY')) {
        throw TourApiException('관광정보 API 키가 올바르지 않아요.');
      }
      throw TourApiException('관광정보 응답을 읽지 못했어요.');
    }
    final response = json is Map ? json['response'] : null;
    final header = response is Map ? response['header'] : null;
    final code = header is Map ? '${header['resultCode']}' : '';
    if (code.isNotEmpty && code != '0000' && code != '00') {
      throw TourApiException('관광정보 오류: ${header['resultMsg']}');
    }
    final body0 = response is Map ? response['body'] : null;
    final items = body0 is Map ? body0['items'] : null;
    final item = items is Map ? items['item'] : null;
    final list = item is List ? item : (item is Map ? [item] : const []);
    return list
        .whereType<Map>()
        .map((e) => Place.fromTourItem(Map<String, dynamic>.from(e)))
        .whereType<Place>()
        .toList();
  }
}
