import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../services/trip_store.dart';

/// 핀을 눌렀을 때 아래에서 올라오는 장소 정보.
class PlaceSheet extends StatelessWidget {
  const PlaceSheet({super.key, required this.place, required this.store});

  final Place place;
  final TripStore store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      // 날이 많아 버튼이 길어져도 넘치지 않게 스크롤.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (place.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    place.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TypeBadge(type: place.type),
            const SizedBox(height: 6),
            Text(place.title, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (place.address.isNotEmpty) ...[
              const SizedBox(height: 8),
              _InfoRow(icon: Icons.place_outlined, text: place.address),
            ],
            if (place.tel.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(icon: Icons.call_outlined, text: place.tel),
            ],
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => _TripButtons(place: place, store: store),
            ),
          ],
        ),
      ),
    );
  }
}

/// "N일째에 담기" 버튼들. 이미 담겼으면 몇째 날인지 보여주고 빼기 버튼.
class _TripButtons extends StatelessWidget {
  const _TripButtons({required this.place, required this.store});

  final Place place;
  final TripStore store;

  static const _big = Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    final inDay = store.dayOf(place.id);
    if (inDay != null) {
      final n = store.days[inDay].indexWhere((p) => p.id == place.id) + 1;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: routeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('${dayLabel(inDay)} 일정 $n번째로 담겨 있어요',
              textAlign: TextAlign.center,
              style: const TextStyle(color: routeColor, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: _big),
          onPressed: () => store.remove(place.id),
          icon: const Icon(Icons.remove_circle_outline),
          label: const Text('일정에서 빼기'),
        ),
      ]);
    }
    final days = store.days;
    // 빈 날이 끝에 있으면 "새 날" 버튼은 필요 없어요.
    final canAddNewDay = days.last.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < days.length; i++) ...[
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: _big, backgroundColor: routeColor),
          onPressed: () => store.add(place, i),
          icon: const Icon(Icons.add_location_alt),
          label: Text('${dayLabel(i)}에 담기'),
        ),
        const SizedBox(height: 8),
      ],
      if (canAddNewDay)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: _big),
          onPressed: () => store.add(place, days.length),
          icon: const Icon(Icons.add),
          label: Text('새 날(${dayLabel(days.length)})에 담기'),
        ),
    ]);
  }
}

class TypeBadge extends StatelessWidget {
  const TypeBadge({super.key, required this.type});

  final PlaceType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: type.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(type.icon, size: 16, color: type.color),
        const SizedBox(width: 4),
        Text(type.label, style: TextStyle(color: type.color, fontWeight: FontWeight.w600)),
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
      Icon(icon, size: 20, color: Colors.black54),
      const SizedBox(width: 6),
      Expanded(child: Text(text)),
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
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('"$keyword" 검색 결과 ${results.length}곳',
              style: Theme.of(context).textTheme.titleMedium),
        ),
        Expanded(
          child: ListView.separated(
            controller: scroll,
            itemCount: results.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = results[i];
              return ListTile(
                leading: Icon(p.type.icon, color: p.type.color, size: 32),
                title: Text(p.title),
                subtitle: p.address.isEmpty ? null : Text(p.address),
                onTap: () => Navigator.pop(context, p),
              );
            },
          ),
        ),
      ]),
    );
  }
}
