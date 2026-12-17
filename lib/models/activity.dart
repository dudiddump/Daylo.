import '../core/constants/activity_presentation.dart';

class Activity {
  final String id;
  final String title;
  final String category;
  final String description;
  final int minCost;
  final int maxCost;
  final String duration;
  final String mapsQuery;
  final List<String> companions;

  const Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.minCost,
    required this.maxCost,
    required this.duration,
    required this.mapsQuery,
    this.companions = const ['solo', 'duo', 'group'],
  });

  String formatPrice(int price) {
    if (price == 0) return 'Rp0';

    if (price >= 1000 && price % 1000 == 0) {
      return 'Rp${price ~/ 1000}K';
    }

    return 'Rp$price';
  }

  // DAYLO_ACTIVITY_PRESENTATION
  String get emoji => dayloEmoji(id);
  String get displayTitle => '$emoji $title';
  String get priceLabel => dayloPriceLabel(id, minCost, maxCost);

  String totalPriceLabel(int people) => dayloPriceLabel(
    id, minCost, maxCost, multiplier: people,
  ).replaceFirst(' / person', ' total');
}
