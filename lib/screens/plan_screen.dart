import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../services/trip_store.dart';

/// 날짜별 갈 곳 목록. ▲▼ 로 순서를 바꾸고 ✕ 로 빼요.
/// 장소를 누르면 지도로 돌아가 그 곳을 보여줘요 (그 장소를 돌려줌).
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.store});

  final TripStore store;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> with TickerProviderStateMixin {
  TripStore get store => widget.store;
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = _makeTabs();
    store.addListener(_onStore);
  }

  TabController _makeTabs() {
    final c = TabController(
      length: store.days.length,
      initialIndex: store.selectedDay,
      vsync: this,
    );
    c.addListener(() {
      if (!c.indexIsChanging) store.selectDay(c.index);
    });
    return c;
  }

  void _onStore() {
    // 날을 더하거나 지우면 탭을 새로 만들어요.
    if (_tabs.length != store.days.length) {
      _tabs.dispose();
      _tabs = _makeTabs();
    }
    setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_onStore);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = store.days;
    return Scaffold(
      appBar: AppBar(
        title: const Text('여행 일정'),
        actions: [
          TextButton.icon(
            onPressed: store.addDay,
            icon: const Icon(Icons.add),
            label: const Text('날 추가'),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: days.length > 3,
          tabs: [
            for (var i = 0; i < days.length; i++)
              Tab(text: '${dayLabel(i)} (${days[i].length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          for (var i = 0; i < days.length; i++) _DayList(store: store, day: i),
        ],
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  const _DayList({required this.store, required this.day});

  final TripStore store;
  final int day;

  Future<void> _confirmRemoveDay(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(store.days.length == 1
            ? '${dayLabel(day)} 일정을 모두 비울까요?'
            : '${dayLabel(day)}을 통째로 지울까요?\n담아둔 곳도 같이 빠져요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('아니요')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('지우기')),
        ],
      ),
    );
    if (ok == true) store.removeDay(day);
  }

  @override
  Widget build(BuildContext context) {
    final places = store.days[day];
    final canRemoveDay = store.days.length > 1 || places.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      children: [
        if (places.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48, horizontal: 16),
            child: Text(
              '아직 담은 곳이 없어요.\n지도에서 핀을 누르고 "담기"를 눌러 주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.black54),
            ),
          ),
        for (var i = 0; i < places.length; i++)
          _PlaceRow(
            number: i + 1,
            place: places[i],
            onTap: () => Navigator.pop(context, places[i]),
            onUp: i == 0 ? null : () => store.move(day, i, -1),
            onDown: i == places.length - 1 ? null : () => store.move(day, i, 1),
            onRemove: () => store.remove(places[i].id),
          ),
        if (canRemoveDay) ...[
          const SizedBox(height: 24),
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmRemoveDay(context),
              icon: const Icon(Icons.delete_outline),
              label: Text(store.days.length == 1 ? '이 날 비우기' : '${dayLabel(day)} 지우기'),
              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            ),
          ),
        ],
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.number,
    required this.place,
    required this.onTap,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final int number;
  final Place place;
  final VoidCallback onTap;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(children: [
            NumberBadge(number: number),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(place.type.icon, size: 18, color: place.type.color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(place.title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ]),
                if (place.address.isNotEmpty)
                  Text(place.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54)),
              ]),
            ),
            IconButton(
              tooltip: '앞으로',
              iconSize: 32,
              onPressed: onUp,
              icon: const Icon(Icons.arrow_upward),
            ),
            IconButton(
              tooltip: '뒤로',
              iconSize: 32,
              onPressed: onDown,
              icon: const Icon(Icons.arrow_downward),
            ),
            IconButton(
              tooltip: '빼기',
              iconSize: 28,
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 동선 순서 번호 동그라미. 목록과 지도 핀에 같이 써요.
class NumberBadge extends StatelessWidget {
  const NumberBadge({super.key, required this.number, this.size = 34});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: routeColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size * 0.5),
      ),
    );
  }
}
