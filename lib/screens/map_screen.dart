import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

import '../models/place.dart';
import '../services/tour_api.dart';
import '../widgets/place_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _seoul = NLatLng(37.5666, 126.9790);

  final _api = TourApi();
  final _searchCtrl = TextEditingController();

  NaverMapController? _map;
  final Set<PlaceType> _types = {...PlaceType.values};
  final Map<String, Place> _places = {};
  bool _loading = false;
  bool _movedSinceLoad = false;
  String? _error;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _onMapReady(NaverMapController c) async {
    _map = c;
    // 내 위치로 이동 (권한을 거절하면 서울에서 시작)
    c.setLocationTrackingMode(NLocationTrackingMode.noFollow);
    final tracker = c.myLocationTracker;
    NLatLng? here;
    try {
      here = await tracker.startLocationService().timeout(const Duration(seconds: 8));
    } catch (_) {}
    if (here != null) {
      await c.updateCamera(NCameraUpdate.scrollAndZoomTo(target: here, zoom: 13));
    }
    await _loadAroundCamera();
  }

  /// 지금 보이는 지도 범위 주변의 맛집·관광지를 불러와요.
  Future<void> _loadAroundCamera() async {
    final c = _map;
    if (c == null || _types.isEmpty) {
      await _redraw();
      return;
    }
    final screen = MediaQuery.sizeOf(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cam = await c.getCameraPosition();
      final places = await _api.nearby(
        lat: cam.target.latitude,
        lng: cam.target.longitude,
        radius: _radiusFor(cam, screen),
        types: _types,
      );
      _places
        ..clear()
        ..addEntries(places.map((p) => MapEntry(p.id, p)));
      _movedSinceLoad = false;
      await _redraw();
      if (places.isEmpty) _error = '이 근처에는 맛집·관광지 정보가 없어요.';
    } on TourApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 화면에 보이는 영역을 대략 덮는 반경(m).
  int _radiusFor(NCameraPosition cam, Size screen) {
    final metersPerPx = 156543.03392 *
        math.cos(cam.target.latitude * math.pi / 180) /
        math.pow(2, cam.zoom);
    final halfDiagonal = math.sqrt(math.pow(screen.width, 2) + math.pow(screen.height, 2)) / 2;
    return (metersPerPx * halfDiagonal).round().clamp(500, 20000);
  }

  Future<void> _redraw() async {
    final c = _map;
    if (c == null) return;
    await c.clearOverlays(type: NOverlayType.marker);
    final markers = <NMarker>{};
    for (final p in _places.values.where((p) => _types.contains(p.type))) {
      final m = NMarker(
        id: p.id,
        position: NLatLng(p.lat, p.lng),
        iconTintColor: p.type.color,
        caption: NOverlayCaption(text: p.title, textSize: 13, color: p.type.color),
        isHideCollidedCaptions: true,
      );
      m.setOnTapListener((_) => _showPlace(p));
      markers.add(m);
    }
    await c.addOverlayAll(markers);
  }

  void _showPlace(Place p) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => PlaceSheet(place: p),
    );
  }

  Future<void> _search(String keyword) async {
    keyword = keyword.trim();
    if (keyword.isEmpty || _types.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    List<Place> results = const [];
    try {
      results = await _api.search(keyword, types: _types);
    } on TourApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (!mounted || _error != null) return;
    if (results.isEmpty) {
      setState(() => _error = '"$keyword" 검색 결과가 없어요.');
      return;
    }
    final picked = await showModalBottomSheet<Place>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SearchResultSheet(keyword: keyword, results: results),
    );
    if (picked == null || _map == null) return;
    _places[picked.id] = picked;
    await _map!.updateCamera(
      NCameraUpdate.scrollAndZoomTo(target: NLatLng(picked.lat, picked.lng), zoom: 14),
    );
    await _loadAroundCamera();
    _places[picked.id] = picked;
    await _redraw();
    if (mounted) _showPlace(picked);
  }

  void _toggleType(PlaceType t) {
    setState(() {
      if (!_types.remove(t)) _types.add(t);
    });
    _loadAroundCamera();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          NaverMap(
            options: NaverMapViewOptions(
              initialCameraPosition: const NCameraPosition(target: _seoul, zoom: 12),
              locationButtonEnable: true,
              // 지도에 기본으로 나오는 가게·건물 이름은 숨기고, 앱의 맛집·관광지만 보여줘요.
              symbolScale: 0,
              contentPadding: EdgeInsets.only(top: pad.top + 120),
            ),
            onMapReady: _onMapReady,
            onCameraChange: (reason, animated) {
              if (reason == NCameraUpdateReason.gesture && !_movedSinceLoad) {
                setState(() => _movedSinceLoad = true);
              }
            },
          ),
          Positioned(
            top: pad.top + 8,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(28),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      hintText: '지역이나 이름 검색 (예: 경주)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () => _search(_searchCtrl.text),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final t in PlaceType.values) ...[
                      FilterChip(
                        avatar: Icon(t.icon, color: t.color),
                        label: Text(t.label),
                        selected: _types.contains(t),
                        onSelected: (_) => _toggleType(t),
                        backgroundColor: Colors.white,
                        selectedColor: t.color.withValues(alpha: 0.18),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const Spacer(),
                    if (_loading)
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_movedSinceLoad && !_loading)
            Positioned(
              top: pad.top + 130,
              left: 0,
              right: 0,
              child: Center(
                child: FilledButton.icon(
                  onPressed: _loadAroundCamera,
                  icon: const Icon(Icons.refresh),
                  label: const Text('이 지역에서 다시 찾기'),
                ),
              ),
            ),
          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: pad.bottom + 24,
              child: Material(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  title: Text(_error!, style: const TextStyle(color: Colors.white)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => setState(() => _error = null),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
