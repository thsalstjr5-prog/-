import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../screens/plan_screen.dart' show DayTile, NumberBadge;
import '../services/navigation.dart';
import '../services/trip_store.dart';
import '../theme.dart';

/// 핀을 눌렀을 때 아래에서 올라오는 장소 정보.
class PlaceSheet extends StatelessWidget {
  const PlaceSheet({super.key, required this.place, required this.store});

  final Place place;
  final TripStore store;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // 날이 많아 버튼이 길어져도 넘치지 않게 스크롤.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Photo(place: place),
            const SizedBox(height: 16),
            TypeBadge(type: place.type),
            const SizedBox(height: 8),
            Text(place.title,
                style: const TextStyle(
                    fontFamily: titleFont, fontSize: 30, color: Palette.ink, height: 1.25)),
            if (place.address.isNotEmpty) ...[
              const SizedBox(height: 10),
              _InfoRow(icon: Icons.place_rounded, text: place.address),
            ],
            if (place.tel.isNotEmpty) ...[
              const SizedBox(height: 6),
              _InfoRow(icon: Icons.call_rounded, text: place.tel),
            ],
            const SizedBox(height: 20),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GoButtons(place: place, store: store),
                  const SizedBox(height: 24),
                  _TripButtons(place: place, store: store),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 사진. 없거나 못 불러오면 그 종류 색의 옅은 바탕에 아이콘.
class _Photo extends StatelessWidget {
  const _Photo({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: place.type.color.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: Icon(place.type.icon, size: 56, color: place.type.color.withValues(alpha: 0.6)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: place.imageUrl.isEmpty ? 3.2 : 16 / 10,
        child: place.imageUrl.isEmpty
            ? fallback
            : Image.network(
                place.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

/// 길안내 버튼과 "다녀왔어요" 버튼.
class _GoButtons extends StatelessWidget {
  const _GoButtons({required this.place, required this.store});

  final Place place;
  final TripStore store;

  Future<void> _navigate(BuildContext context) async {
    final ok = await startNaverNavi(place);
    if (ok || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('네이버 지도 앱이 필요해요'),
        content: const Text('길안내는 네이버 지도 앱으로 해요.\n'
            '설치 화면을 열어 드렸어요. 설치하고 다시 눌러 주세요.'),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('알겠어요')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visited = store.isVisited(place.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 64)),
        onPressed: () => _navigate(context),
        icon: const Icon(Icons.navigation_rounded, size: 26),
        label: const Text('길안내 (네이버 지도)'),
      ),
      const SizedBox(height: 10),
      if (visited) ...[
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Palette.visited),
          onPressed: () => store.toggleVisited(place),
          icon: const Icon(Icons.check_circle_rounded),
          label: const Text('다녀왔어요'),
        ),
        const SizedBox(height: 6),
        const Text('지도에 자줏빛 핀으로 남아요 · 한 번 더 누르면 취소',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Palette.inkSoft)),
      ] else
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Palette.visited),
          onPressed: () => store.toggleVisited(place),
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('다녀왔어요'),
        ),
    ]);
  }
}

/// 어느 날에 담을지 고르는 칸들. 이미 담겼으면 어느 날 몇 번째인지와 빼기 버튼.
class _TripButtons extends StatelessWidget {
  const _TripButtons({required this.place, required this.store});

  final Place place;
  final TripStore store;

  @override
  Widget build(BuildContext context) {
    final inDay = store.dayOf(place.id);
    if (inDay != null) {
      final n = store.days[inDay].indexWhere((p) => p.id == place.id) + 1;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Palette.routeWash,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            NumberBadge(number: n, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Text('${store.dayLabel(inDay)}\n$n번째로 가요',
                  style: const TextStyle(
                      fontFamily: titleFont, fontSize: 19, color: Palette.route, height: 1.4)),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => store.remove(place.id),
          icon: const Icon(Icons.close_rounded),
          label: const Text('일정에서 빼기'),
        ),
      ]);
    }
    final days = store.days;
    // 빈 날이 끝에 있으면 "새 날" 칸은 필요 없어요.
    final canAddNewDay = days.last.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('어느 날 갈까요?',
          style: TextStyle(fontFamily: titleFont, fontSize: 20, color: Palette.ink)),
      const SizedBox(height: 4),
      const Text('누르면 그날 일정 맨 끝에 담겨요',
          style: TextStyle(fontSize: 14, color: Palette.inkSoft)),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < days.length; i++)
          DayTile(store: store, day: i, selected: false, onTap: () => store.add(place, i)),
        if (canAddNewDay)
          IntrinsicHeight(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => store.add(place, days.length),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, size: 26),
                Text('새 날', style: TextStyle(fontSize: 15)),
              ]),
            ),
          ),
      ]),
    ]);
  }
}

class TypeBadge extends StatelessWidget {
  const TypeBadge({super.key, required this.type});

  final PlaceType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: type.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(type.icon, size: 18, color: type.color),
        const SizedBox(width: 5),
        Text(type.label,
            style: TextStyle(color: type.color, fontWeight: FontWeight.w700, fontSize: 15)),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 22, color: Palette.inkSoft),
      const SizedBox(width: 8),
      Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 17, color: Palette.ink, height: 1.35))),
    ]);
  }
}

/// 검색 결과 목록. 하나를 고르면 그 장소를 돌려줘요.
class SearchResultSheet extends StatelessWidget {
  const SearchResultSheet({super.key, required this.keyword, required this.results});

  final String keyword;
  final List<Place> results;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, scroll) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text("'$keyword' 찾아보니 ${results.length}곳 있어요",
              style: const TextStyle(fontFamily: titleFont, fontSize: 21, color: Palette.ink)),
        ),
        Expanded(
          child: ListView.separated(
            controller: scroll,
            itemCount: results.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: 76, color: Palette.line),
            itemBuilder: (context, i) {
              final p = results[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: p.type.color.withValues(alpha: 0.12),
                  child: Icon(p.type.icon, color: p.type.color, size: 26),
                ),
                title: Text(p.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                subtitle: p.address.isEmpty
                    ? null
                    : Text(p.address, style: const TextStyle(color: Palette.inkSoft)),
                onTap: () => Navigator.pop(context, p),
              );
            },
          ),
        ),
      ]),
    );
  }
}
