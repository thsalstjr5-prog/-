import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

import '../models/place.dart';
import '../services/back_guard.dart';
import '../services/tour_api.dart';
import '../services/trip_store.dart';
import '../theme.dart';
import '../widgets/place_sheet.dart';
import 'along_screen.dart';
import 'plan_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.store});

  final TripStore store;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _seoul = NLatLng(37.5666, 126.9790);

  final _api = TourApi();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  NaverMapController? _map;

  /// 내 위치 (알아냈을 때만). "가는 길 여행지" 출발지로 써요.
  NLatLng? _here;
  final Set<PlaceType> _types = {...PlaceType.values};
  final Map<String, Place> _places = {};
  bool _loading = false;
  bool _movedSinceLoad = false;
  String? _error;

  /// 지도 다시 그리기가 겹치지 않도록 줄 세워요.
  Future<void> _drawing = Future.value();

  /// 번호 핀 그림 (번호 → 그림). 한 번 만든 건 다시 써요.
  final Map<int, NOverlayImage> _numberIcons = {};

  TripStore get _trip => widget.store;

  @override
  void initState() {
    super.initState();
    _trip.addListener(_onTripChanged);
  }

  @override
  void dispose() {
    _trip.removeListener(_onTripChanged);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onTripChanged() {
    if (mounted) setState(() {});
    _redraw();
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
    _here = here;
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

  Future<void> _redraw() => _drawing = _drawing.then((_) => _draw()).catchError((Object e) {
        debugPrint('지도 그리기 실패: $e');
      });

  Future<void> _draw() async {
    final c = _map;
    if (c == null || !mounted) return;
    final route = _trip.selectedPlaces;
    final routeIds = {for (final p in route) p.id};

    // 번호 핀 그림을 먼저 준비해요.
    for (var i = 1; i <= route.length; i++) {
      if (_numberIcons.containsKey(i) || !mounted) continue;
      _numberIcons[i] = await NOverlayImage.fromWidget(
        widget: NumberBadge(number: i, size: 36),
        size: const Size(36, 36),
        context: context,
      );
    }

    await c.clearOverlays(type: NOverlayType.marker);
    await c.clearOverlays(type: NOverlayType.polylineOverlay);
    final overlays = <NAddableOverlay>{};
    for (final p in _places.values) {
      if (!_types.contains(p.type) || routeIds.contains(p.id) || _trip.isVisited(p.id)) continue;
      final m = NMarker(
        id: p.id,
        position: NLatLng(p.lat, p.lng),
        iconTintColor: p.type.color,
        caption: NOverlayCaption(text: p.title, textSize: 13, color: p.type.color),
        isHideCollidedCaptions: true,
      );
      m.setOnTapListener((_) => _showPlace(p));
      overlays.add(m);
    }

    // 다녀온 곳: 자줏빛 핀. 근처 목록에 없어도, 맛집/관광지를 꺼도 항상 남아요.
    for (final p in _trip.visitedPlaces) {
      if (routeIds.contains(p.id)) continue;
      final m = NMarker(
        id: 'visited_${p.id}',
        position: NLatLng(p.lat, p.lng),
        iconTintColor: Palette.visited,
        caption: NOverlayCaption(text: '✓ ${p.title}', textSize: 13, color: Palette.visited),
        isHideCollidedCaptions: true,
      );
      m.setZIndex(500);
      m.setOnTapListener((_) => _showPlace(p));
      overlays.add(m);
    }

    // 고른 날의 동선: 번호 핀 + 파란 선. 맛집/관광지 끄기와 상관없이 항상 보여요.
    for (var i = 0; i < route.length; i++) {
      final p = route[i];
      final m = NMarker(
        id: 'route_${p.id}',
        position: NLatLng(p.lat, p.lng),
        icon: _numberIcons[i + 1],
        anchor: const NPoint(0.5, 0.5),
        caption: NOverlayCaption(
            text: _trip.isVisited(p.id) ? '✓ ${p.title}' : p.title,
            textSize: 14,
            color: Palette.route,
            haloColor: Colors.white),
        isForceShowIcon: true,
      );
      m.setZIndex(1000 + i);
      m.setOnTapListener((_) => _showPlace(p));
      overlays.add(m);
    }
    if (route.length >= 2) {
      overlays.add(NPolylineOverlay(
        id: 'route_line',
        coords: [for (final p in route) NLatLng(p.lat, p.lng)],
        color: Palette.route.withValues(alpha: 0.85),
        width: 5,
        lineCap: NLineCap.round,
        lineJoin: NLineJoin.round,
      ));
    }
    await c.addOverlayAll(overlays);
  }

  /// 고른 날의 장소들이 한 화면에 다 보이게 지도를 옮겨요.
  Future<void> _showDay(int day) async {
    _trip.selectDay(day);
    final route = _trip.selectedPlaces;
    final c = _map;
    if (c == null || route.isEmpty) return;
    if (route.length == 1) {
      await c.updateCamera(NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(route.first.lat, route.first.lng), zoom: 14));
    } else {
      await c.updateCamera(NCameraUpdate.fitBounds(
        NLatLngBounds.from([for (final p in route) NLatLng(p.lat, p.lng)]),
        padding: const EdgeInsets.all(48),
      ));
    }
    if (mounted) setState(() => _movedSinceLoad = true);
  }

  Future<void> _openPlan() async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => PlanScreen(store: _trip)),
    );
    if (!mounted) return;
    if (result == PlanScreen.findPlaces) {
      // 빈 날을 눌렀으면: 그 날을 고른 채로 지도에서 찾게 도와줘요.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${_trip.dayLabel(_trip.selectedDay)}에 갈 곳을 찾아보세요.\n'
              '위에 지역 이름을 쓰거나, 지도의 핀을 눌러 담으면 돼요.'),
          duration: const Duration(seconds: 5),
        ));
      _searchFocus.requestFocus();
      return;
    }
    final picked = result is Place ? result : null;
    if (picked == null) {
      await _showDay(_trip.selectedDay);
      return;
    }
    await _map?.updateCamera(
      NCameraUpdate.scrollAndZoomTo(target: NLatLng(picked.lat, picked.lng), zoom: 15),
    );
    if (mounted) {
      setState(() => _movedSinceLoad = true);
      _showPlace(picked);
    }
  }

  void _showPlace(Place p) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => PlaceSheet(place: p, store: _trip),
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
    if (picked == null) return;
    await _goTo(picked);
  }

  /// 고른 장소로 지도를 옮기고, 그 주변도 불러온 뒤 장소 창을 열어요.
  Future<void> _goTo(Place picked) async {
    if (_map == null) return;
    _places[picked.id] = picked;
    await _map!.updateCamera(
      NCameraUpdate.scrollAndZoomTo(target: NLatLng(picked.lat, picked.lng), zoom: 14),
    );
    await _loadAroundCamera();
    _places[picked.id] = picked;
    await _redraw();
    if (mounted) _showPlace(picked);
  }

  Future<void> _openAlong() async {
    final here = _here;
    final picked = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => AlongScreen(
          here: here == null ? null : Spot('내 위치', here.latitude, here.longitude),
        ),
      ),
    );
    if (picked != null && mounted) await _goTo(picked);
  }

  void _toggleType(PlaceType t) {
    setState(() {
      if (!_types.remove(t)) _types.add(t);
    });
    _loadAroundCamera();
  }

  /// 뒤로가기를 실수로 한 번 눌러서 앱이 꺼지지 않게 해요.
  /// 열린 키보드나 안내 문구를 먼저 닫고, 그다음엔 2초 안에 한 번 더 눌러야 앱이 닫혀요.
  final _backGuard = BackGuard();

  void _onBack() {
    switch (_backGuard.onBack(keyboardOpen: _searchFocus.hasFocus, messageShown: _error != null)) {
      case BackAction.closeKeyboard:
        _searchFocus.unfocus();
      case BackAction.closeMessage:
        setState(() => _error = null);
      case BackAction.exit:
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        SystemNavigator.pop();
      case BackAction.warn:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text('한 번 더 누르면 앱이 닫혀요.'),
            duration: Duration(seconds: 2),
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _buildBody(pad),
    );
  }

  Widget _buildBody(EdgeInsets pad) {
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
              // 위 검색창, 아래 일정 막대에 가리지 않게.
              contentPadding: EdgeInsets.only(top: pad.top + 124, bottom: pad.bottom + 156),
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
                _Floating(
                  radius: 30,
                  child: TextField(
                    controller: _searchCtrl,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(
                      hintText: '어디로 가세요? (예: 경주)',
                      hintStyle: const TextStyle(color: Palette.inkSoft),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.search_rounded, color: Palette.route, size: 28),
                      ),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.all(6),
                        child: IconButton.filled(
                          tooltip: '찾기',
                          style: IconButton.styleFrom(backgroundColor: Palette.route),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          onPressed: () => _search(_searchCtrl.text),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(children: [
                          for (final t in PlaceType.values) ...[
                            _TypeToggle(
                              type: t,
                              on: _types.contains(t),
                              onTap: () => _toggleType(t),
                            ),
                            const SizedBox(width: 8),
                          ],
                          _AlongChip(onTap: _openAlong),
                          const SizedBox(width: 8),
                        ]),
                      ),
                    ),
                    if (_loading)
                      const _Floating(
                        radius: 22,
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 3, color: Palette.route),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_movedSinceLoad && !_loading)
            Positioned(
              top: pad.top + 136,
              left: 0,
              right: 0,
              child: Center(
                child: _Floating(
                  radius: 24,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                    onPressed: _loadAroundCamera,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('여기서 다시 찾기'),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 12,
            right: 12,
            bottom: pad.bottom + 12,
            child: _TripBar(store: _trip, onDay: _showDay, onOpen: _openPlan),
          ),
          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: pad.bottom + 170,
              child: Material(
                color: Palette.ink,
                borderRadius: BorderRadius.circular(18),
                child: ListTile(
                  title: Text(_error!,
                      style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4)),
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

/// 지도 위에 떠 있는 흰 판 (검색창, 버튼, 일정 막대 공통)
class _Floating extends StatelessWidget {
  const _Floating({required this.child, this.radius = 24});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Palette.ink.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// "가는 길 여행지" 화면을 여는 버튼.
class _AlongChip extends StatelessWidget {
  const _AlongChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Floating(
      radius: 22,
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.alt_route_rounded, size: 20, color: Palette.route),
            SizedBox(width: 6),
            Text('가는 길 여행지',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Palette.route)),
          ]),
        ),
      ),
    );
  }
}

/// 맛집 / 관광지 켜고 끄기. 켜지면 그 색으로 꽉 차요.
class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.type, required this.on, required this.onTap});

  final PlaceType type;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: Palette.ink.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 3)),
          ],
        ),
        child: Material(
          color: on ? type.color : Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(type.icon, size: 20, color: on ? Colors.white : type.color),
                const SizedBox(width: 6),
                Text(type.label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: on ? Colors.white : Palette.inkSoft,
                      decoration: on ? null : TextDecoration.lineThrough,
                      decorationColor: Palette.inkSoft,
                    )),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// 지도 아래 일정 막대: 날 고르기 + "일정 보기".
class _TripBar extends StatelessWidget {
  const _TripBar({required this.store, required this.onDay, required this.onOpen});

  final TripStore store;
  final ValueChanged<int> onDay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final days = store.days;
    final empty = store.placeCount == 0;
    return _Floating(
      radius: 28,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (empty)
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 2, 4, 10),
              child: Row(children: [
                Icon(Icons.touch_app_rounded, color: Palette.route),
                SizedBox(width: 8),
                Expanded(
                  child: Text('가고 싶은 곳의 핀을 눌러 일정에 담아 보세요',
                      style: TextStyle(fontSize: 15, color: Palette.inkSoft)),
                ),
              ]),
            )
          else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  DayTile(
                    store: store,
                    day: i,
                    compact: true,
                    selected: i == store.selectedDay,
                    onTap: () => onDay(i),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.route_rounded),
              label: Text(empty ? '여행 일정' : '여행 일정 보기 (${store.placeCount}곳)'),
            ),
          ),
        ]),
      ),
    );
  }
}
