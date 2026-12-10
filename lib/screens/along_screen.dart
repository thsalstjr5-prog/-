import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../models/regions.dart';
import '../services/along_route.dart';
import '../services/tour_api.dart';
import '../theme.dart';

/// 출발지·도착지 하나 (지역 또는 내 위치)
class Spot {
  const Spot(this.name, this.lat, this.lng);
  final String name;
  final double lat;
  final double lng;
}

/// 화면 확인용: 마지막 결과를 미리 넣어 둬요.
@visibleForTesting
void debugSetAlongResult(Spot from, Spot to, List<AlongGroup> groups) {
  _Last.from = from;
  _Last.to = to;
  _Last.groups = groups;
}

/// 마지막으로 찾은 결과. 장소를 보러 지도에 갔다 와도 목록이 남아 있게.
class _Last {
  static Spot? from;
  static Spot? to;
  static bool withFood = false;
  static List<AlongGroup>? groups;
}

/// "가는 길 여행지": 예) 서울에서 여수 가는 길에 들를 만한 곳.
/// 장소를 누르면 그 장소를 돌려줘요 (지도에서 보여주고 일정에 담을 수 있게).
class AlongScreen extends StatefulWidget {
  const AlongScreen({super.key, this.here});

  /// 내 위치 (모르면 null)
  final Spot? here;

  @override
  State<AlongScreen> createState() => _AlongScreenState();
}

class _AlongScreenState extends State<AlongScreen> {
  final _api = TourApi();
  late Spot? _from = _Last.from ?? widget.here;
  Spot? _to = _Last.to;
  bool _withFood = _Last.withFood;
  List<AlongGroup>? _groups = _Last.groups;
  bool _loading = false;
  int _done = 0;
  int _total = 0;
  String? _error;

  Future<void> _pick(bool isFrom) async {
    final picked = await showModalBottomSheet<Spot>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RegionPicker(
        title: isFrom ? '어디서 출발하세요?' : '어디로 가세요?',
        here: isFrom ? widget.here : null,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
      } else {
        _to = picked;
      }
      _groups = null;
      _error = null;
    });
  }

  Future<void> _find() async {
    final from = _from, to = _to;
    if (from == null || to == null) return;
    if (distanceKm(from.lat, from.lng, to.lat, to.lng) < 40) {
      setState(() => _error = '두 곳이 가까워서 가는 길에 들를 곳을 따로 찾기 어려워요.\n도착지 근처를 지도에서 둘러보세요.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _groups = null;
      _done = 0;
    });
    final types = {PlaceType.attraction, if (_withFood) PlaceType.restaurant};
    final groups = await findAlongRoute(
      fromLat: from.lat,
      fromLng: from.lng,
      toLat: to.lat,
      toLng: to.lng,
      fetch: (lat, lng, r) =>
          _api.nearby(lat: lat, lng: lng, radius: r, types: types, rowsPerType: 12, arrange: 'Q'),
      onProgress: (d, t) {
        if (mounted) {
          setState(() {
            _done = d;
            _total = t;
          });
        }
      },
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _groups = groups;
      if (groups.isEmpty) _error = '가는 길에서 여행지를 찾지 못했어요.\n인터넷 연결을 확인하거나 다른 곳으로 해 보세요.';
    });
    _Last.from = from;
    _Last.to = to;
    _Last.withFood = _withFood;
    _Last.groups = groups;
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    return Scaffold(
      appBar: AppBar(title: const Text('가는 길 여행지')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _SpotBox(
            label: '출발',
            value: _from?.name,
            hint: '출발할 곳 고르기',
            icon: Icons.trip_origin_rounded,
            onTap: _loading ? null : () => _pick(true),
          ),
          const SizedBox(height: 10),
          _SpotBox(
            label: '도착',
            value: _to?.name,
            hint: '가는 곳 고르기',
            icon: Icons.flag_rounded,
            onTap: _loading ? null : () => _pick(false),
          ),
          const SizedBox(height: 6),
          CheckboxListTile(
            value: _withFood,
            onChanged: _loading ? null : (v) => setState(() => _withFood = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text('맛집도 같이 보기', style: TextStyle(fontSize: 17)),
          ),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: (_from == null || _to == null || _loading) ? null : _find,
            icon: const Icon(Icons.alt_route_rounded),
            label: const Text('가는 길 여행지 찾기'),
          ),
          const SizedBox(height: 8),
          const Text('출발지와 도착지를 잇는 길 근처에서 찾아요. 실제 도로와 조금 다를 수 있어요.',
              style: TextStyle(fontSize: 14, color: Palette.inkSoft, height: 1.4)),
          const SizedBox(height: 20),
          if (_loading) ...[
            LinearProgressIndicator(
              value: _total == 0 ? null : _done / _total,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 10),
            const Text('가는 길을 따라 찾고 있어요…',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 17)),
          ],
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Palette.line, width: 1.5),
              ),
              child: Text(_error!, style: const TextStyle(fontSize: 17, height: 1.5)),
            ),
          if (groups != null && groups.isNotEmpty) ...[
            Text('${_from!.name} → ${_to!.name} 가는 길',
                style: const TextStyle(fontFamily: titleFont, fontSize: 22, color: Palette.ink)),
            const SizedBox(height: 4),
            const Text('눌러서 지도에서 보고 일정에 담아 보세요',
                style: TextStyle(fontSize: 15, color: Palette.inkSoft)),
            for (var i = 0; i < groups.length; i++) _GroupView(index: i + 1, group: groups[i]),
          ],
        ],
      ),
    );
  }
}

class _SpotBox extends StatelessWidget {
  const _SpotBox({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Palette.line, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(children: [
            Icon(icon, color: Palette.route, size: 28),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontSize: 16, color: Palette.inkSoft)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(value ?? hint,
                  style: TextStyle(
                    fontFamily: titleFont,
                    fontSize: 22,
                    color: value == null ? Palette.inkSoft : Palette.ink,
                  )),
            ),
            const Icon(Icons.chevron_right_rounded, color: Palette.inkSoft),
          ]),
        ),
      ),
    );
  }
}

class _GroupView extends StatelessWidget {
  const _GroupView({required this.index, required this.group});

  final int index;
  final AlongGroup group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: Palette.route,
            child: Text('$index',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text('${group.near} 근처',
                    style: const TextStyle(fontFamily: titleFont, fontSize: 21, color: Palette.ink)),
                Text('출발 후 약 ${group.km}km',
                    style: const TextStyle(fontSize: 15, color: Palette.inkSoft)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < group.places.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 84, color: Palette.line),
              _PlaceRow(place: group.places[i]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: place.type.color.withValues(alpha: 0.12),
      child: Icon(place.type.icon, color: place.type.color, size: 28),
    );
    return InkWell(
      onTap: () => Navigator.pop(context, place),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 58,
              height: 58,
              child: place.imageUrl.isEmpty
                  ? fallback
                  : Image.network(place.imageUrl,
                      fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(place.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                [place.type.label, if (place.address.isNotEmpty) place.address].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: Palette.inkSoft),
              ),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Palette.inkSoft),
        ]),
      ),
    );
  }
}

/// 지역 고르기: 이름 일부를 쓰면 걸러져요.
class _RegionPicker extends StatefulWidget {
  const _RegionPicker({required this.title, this.here});

  final String title;
  final Spot? here;

  @override
  State<_RegionPicker> createState() => _RegionPickerState();
}

class _RegionPickerState extends State<_RegionPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = regions.where((r) => r.name.contains(_q.trim())).toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.title,
                style: const TextStyle(fontFamily: titleFont, fontSize: 22, color: Palette.ink)),
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _q = v),
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                hintText: '지역 이름 (예: 여수)',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Palette.sky,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView(controller: scroll, children: [
            if (widget.here != null && _q.trim().isEmpty)
              ListTile(
                leading: const Icon(Icons.my_location_rounded, color: Palette.route),
                title: const Text('내 위치에서 출발',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Palette.route)),
                onTap: () => Navigator.pop(context, widget.here),
              ),
            for (final r in list)
              ListTile(
                title: Text(r.name, style: const TextStyle(fontSize: 18)),
                onTap: () => Navigator.pop(context, Spot(r.name, r.lat, r.lng)),
              ),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('목록에 없는 곳이에요. 가까운 큰 도시 이름으로 찾아 주세요.',
                    style: TextStyle(fontSize: 16, color: Palette.inkSoft)),
              ),
          ]),
        ),
      ]),
    );
  }
}
