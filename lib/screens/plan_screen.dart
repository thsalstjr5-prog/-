import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../services/navigation.dart';
import '../services/trip_store.dart';
import '../theme.dart';

/// 여행 일정 화면.
/// 위: 출발 날짜, 날 고르기 / 가운데: 그날 갈 곳을 지도와 같은 쪽빛 선으로 이은 목록.
/// 장소를 누르면 지도로 돌아가 그곳을 보여줘요 (그 장소를 돌려줌).
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.store});

  /// 빈 날 칸을 눌렀을 때 돌려주는 값: 지도로 돌아가 담을 곳을 찾아요.
  static const findPlaces = 'findPlaces';

  final TripStore store;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  TripStore get store => widget.store;
  late final PageController _pages = PageController(initialPage: store.selectedDay);

  @override
  void initState() {
    super.initState();
    store.addListener(_onStore);
  }

  @override
  void dispose() {
    store.removeListener(_onStore);
    _pages.dispose();
    super.dispose();
  }

  void _onStore() {
    setState(() {});
    // 날을 더하거나 지워서 고른 날이 바뀌었으면 그 쪽으로 넘겨요.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pages.hasClients) return;
      final page = _pages.page?.round() ?? 0;
      if (page != store.selectedDay) {
        _pages.animateToPage(store.selectedDay,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: store.startDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: '여행 첫날을 골라 주세요',
      cancelText: '닫기',
      confirmText: '정하기',
    );
    if (picked != null) store.setStartDate(picked);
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
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: _StartDateBar(store: store, onTap: _pickStart),
        ),
        // 글씨 크기에 맞춰 높이가 정해지도록 고정 높이 대신 Row 를 스크롤.
        Align(
          alignment: Alignment.centerLeft,
          child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              DayTile(
                onGray: true,
                store: store,
                day: i,
                selected: i == store.selectedDay,
                onTap: () {
                  store.selectDay(i);
                  _pages.animateToPage(i,
                      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
                },
              ),
            ],
          ]),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: days.length,
            onPageChanged: store.selectDay,
            itemBuilder: (context, i) => _DayTimeline(store: store, day: i),
          ),
        ),
      ]),
    );
  }
}

/// 출발 날짜 줄. 안 정했으면 정하라고 권하고, 정했으면 기간을 보여줘요.
class _StartDateBar extends StatelessWidget {
  const _StartDateBar({required this.store, required this.onTap});

  final TripStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final start = store.startDate;
    final n = store.days.length;
    final String title;
    final String sub;
    if (start == null) {
      title = '언제 떠나세요?';
      sub = '첫날을 고르면 날짜와 요일로 보여드려요';
    } else {
      title = n == 1
          ? '${store.dayLabel(0)} 당일 여행'
          : '${store.dayLabel(0)}부터 ${n - 1}박 $n일';
      sub = '눌러서 날짜 바꾸기';
    }
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Palette.routeWash,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.calendar_today_rounded, color: Palette.route, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 19, color: Palette.ink, height: 1.35)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 15, color: Palette.inkSoft)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Palette.inkSoft),
          ]),
        ),
      ),
    );
  }
}

/// 날 고르기 칸. 날짜가 있으면 "20 / 토", 없으면 "1일째".
class DayTile extends StatelessWidget {
  const DayTile({
    super.key,
    required this.store,
    required this.day,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.onGray = false,
  });

  /// 회색 바탕 위에 놓일 때는 흰 칸으로 (흰 바탕 위에서는 옅은 회색 칸)
  final bool onGray;

  final TripStore store;
  final int day;
  final bool selected;
  final VoidCallback onTap;

  /// 지도 아래 막대처럼 좁은 곳에서 쓰는 작은 모양
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final date = store.dateOf(day);
    final count = store.days[day].length;
    final fg = selected ? Colors.white : Palette.ink;
    final soft = selected ? Colors.white.withValues(alpha: 0.85) : Palette.inkSoft;
    final big = compact ? 20.0 : 26.0;
    return Material(
      color: selected ? Palette.route : (onGray ? Colors.white : Palette.fill),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minWidth: compact ? 64 : 76),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14, vertical: compact ? 4 : 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (date == null)
              Text('${day + 1}일째',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: big * 0.8, color: fg, height: 1.2))
            else
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${date.day}', style: TextStyle(fontSize: big)),
                  TextSpan(
                    text: ' ${weekday(date)}',
                    style: TextStyle(fontSize: big * 0.62, color: selected ? null : weekdayColor(date)),
                  ),
                ]),
                style: TextStyle(fontWeight: FontWeight.w700, color: fg, height: 1.2),
              ),
            Text(count == 0 ? '비어 있음' : '$count곳',
                style: TextStyle(fontSize: compact ? 13 : 14, color: soft)),
          ]),
        ),
      ),
    );
  }

  /// 우리 달력처럼 토요일 파랑, 일요일 빨강.
  static Color? weekdayColor(DateTime d) => switch (d.weekday) {
        DateTime.saturday => Palette.route,
        DateTime.sunday => const Color(0xFFD6336C),
        _ => null,
      };

  static String weekday(DateTime d) => const ['월', '화', '수', '목', '금', '토', '일'][d.weekday - 1];
}

/// 하루치 목록: 왼쪽에 번호와 쪽빛 선, 오른쪽에 장소.
class _DayTimeline extends StatelessWidget {
  const _DayTimeline({required this.store, required this.day});

  final TripStore store;
  final int day;

  Future<void> _confirmRemoveDay(BuildContext context) async {
    final label = store.dayLabel(day);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(store.days.length == 1
            ? '$label 일정을 모두 비울까요?'
            : '$label 일정을 통째로 지울까요?\n담아둔 곳도 같이 빠져요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('아니요')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('지우기'),
          ),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(store.dayLabel(day),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 26, color: Palette.ink)),
        ),
        if (places.isEmpty)
          _EmptyDay(onTap: () {
            store.selectDay(day);
            Navigator.pop(context, PlanScreen.findPlaces);
          }),
        for (var i = 0; i < places.length; i++)
          _Stop(
            number: i + 1,
            place: places[i],
            isFirst: i == 0,
            isLast: i == places.length - 1,
            onTap: () => Navigator.pop(context, places[i]),
            onUp: i == 0 ? null : () => store.move(day, i, -1),
            onDown: i == places.length - 1 ? null : () => store.move(day, i, 1),
            onRemove: () => store.remove(places[i].id),
            visited: store.isVisited(places[i].id),
          ),
        if (canRemoveDay) ...[
          const SizedBox(height: 28),
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmRemoveDay(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(store.days.length == 1 ? '이 날 비우기' : '이 날 지우기'),
              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.add_location_alt_rounded, size: 48, color: Palette.route),
            const SizedBox(height: 12),
            const Text('이 날은 아직 비어 있어요',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 21, color: Palette.ink)),
            const SizedBox(height: 6),
            const Text('눌러서 지도에서 갈 곳을 골라 보세요',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Palette.inkSoft, height: 1.5)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('갈 곳 담으러 가기'),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 장소 하나. 왼쪽 줄기(번호 + 위아래로 이어지는 선)와 오른쪽 내용.
class _Stop extends StatelessWidget {
  const _Stop({
    required this.number,
    required this.place,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
    this.visited = false,
  });

  final bool visited;

  final int number;
  final Place place;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback onRemove;

  static const _rail = 44.0;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: _rail,
          child: Stack(alignment: Alignment.topCenter, children: [
            // 위아래 장소를 잇는 선
            Positioned(
              top: isFirst ? 30 : 0,
              bottom: isLast ? null : 0,
              height: isLast ? 30 : null,
              child: Container(width: 4, color: Palette.route.withValues(alpha: 0.35)),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: NumberBadge(number: number, size: 38),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(place.title,
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w800, color: Palette.ink)),
                        const SizedBox(height: 4),
                        Row(children: [
                          Icon(place.type.icon, size: 16, color: place.type.color),
                          const SizedBox(width: 4),
                          Text(place.type.label,
                              style: TextStyle(
                                  fontSize: 14,
                                  color: place.type.color,
                                  fontWeight: FontWeight.w700)),
                        ]),
                        if (place.address.isNotEmpty)
                          Text(place.address,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, color: Palette.inkSoft)),
                        if (visited)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Row(children: [
                              Icon(Icons.check_circle_rounded, size: 16, color: Palette.visited),
                              SizedBox(width: 4),
                              Text('다녀왔어요',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: Palette.visited,
                                      fontWeight: FontWeight.w700)),
                            ]),
                          ),
                        const SizedBox(height: 2),
                        Wrap(spacing: 14, children: [
                          _SmallAction(
                            icon: Icons.navigation_rounded,
                            label: '길안내',
                            color: Palette.route,
                            onPressed: () => startNaverNavi(place),
                          ),
                          _SmallAction(
                            icon: Icons.close_rounded,
                            label: '일정에서 빼기',
                            color: Palette.inkSoft,
                            onPressed: onRemove,
                          ),
                        ]),
                      ]),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      _MoveButton(icon: Icons.keyboard_arrow_up_rounded, tooltip: '앞으로', onPressed: onUp),
                      const SizedBox(height: 6),
                      _MoveButton(icon: Icons.keyboard_arrow_down_rounded, tooltip: '뒤로', onPressed: onDown),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 40),
        textStyle: Theme.of(context)
            .textTheme
            .labelLarge
            ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      icon: Icon(icon, size: 19),
      label: Text(label),
    );
  }
}

class _MoveButton extends StatelessWidget {
  const _MoveButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 30,
      style: IconButton.styleFrom(
        backgroundColor: Palette.fill,
        foregroundColor: Palette.ink,
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: Palette.line,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon),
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
        color: Palette.route,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
            fontWeight: FontWeight.w700, color: Colors.white, fontSize: size * 0.5, height: 1.1),
      ),
    );
  }
}
