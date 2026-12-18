// Presentation and budget policy, keyed by the existing catalog IDs.
// No Firestore schema changes. Existing numeric fields remain compatible.
const dayloActivityEmojis = <String, String>{
  'nature_04': '🚶',
  'creative_04': '✏️',
  'photo_04': '📷',
  'nature_01': '🧺',
  'nature_02': '🚶',
  'nature_03': '🌱',
  'food_01': '☕',
  'food_02': '🍽️',
  'food_03': '🍳',
  'art_01': '🏛️',
  'art_02': '🖼️',
  'art_03': '🎭',
  'sports_01': '🏸',
  'sports_02': '🚲',
  'sports_03': '🧗',
  'wellness_01': '🧘',
  'wellness_02': '💆',
  'wellness_03': '🌿',
  'creative_01': '🏺',
  'creative_02': '🎨',
  'creative_03': '🧶',
  'entertainment_01': '🎬',
  'entertainment_02': '🎤',
  'entertainment_03': '🎵',
  'shopping_01': '👕',
  'shopping_02': '🛍️',
  'shopping_03': '🧵',
  'travel_01': '🗺️',
  'travel_02': '🧳',
  'travel_03': '🚌',
  'learning_01': '📚',
  'learning_02': '💡',
  'learning_03': '📖',
  'social_01': '🤝',
  'social_02': '🎲',
  'social_03': '👥',
  'photo_01': '📸',
  'photo_02': '🤳',
  'photo_03': '📷',
};
// Free means the suggested activity itself can be completed without paying.
// Travel, parking, purchases, equipment rental and venue tickets are excluded.
const _free = {
  'nature_04', 'creative_04', 'photo_04',
  'nature_02',
  'nature_03',
  'wellness_01',
  'wellness_03',
  'creative_02',
  'learning_03',
  'photo_01',
};
const _optional = {'nature_01', 'shopping_01', 'shopping_02', 'shopping_03'};
const _paidUnknown = {
  'creative_01',
  'creative_03',
  'wellness_02',
  'sports_03',
  'travel_03',
  'photo_03',
};
const _variable = {
  'art_01',
  'art_02',
  'sports_02',
  'travel_01',
  'learning_01',
  'learning_02',
  'social_01',
  'social_03',
  'entertainment_03',
};

enum DayloPriceKind { free, optional, estimated, paidUnknown, variable }

DayloPriceKind dayloPriceKind(String id, num? minimum, num? maximum) {
  if (_free.contains(id)) return DayloPriceKind.free;
  if (_optional.contains(id)) return DayloPriceKind.optional;
  if (_paidUnknown.contains(id)) return DayloPriceKind.paidUnknown;
  if (_variable.contains(id)) return DayloPriceKind.variable;
  if (minimum == null ||
      maximum == null ||
      minimum < 0 ||
      maximum < minimum ||
      maximum == 0) {
    return DayloPriceKind.variable;
  }
  return DayloPriceKind.estimated;
}

String dayloEmoji(String id, {String? source, String? title}) {
  final direct = dayloActivityEmojis[id];
  if (direct != null) return direct;
  if (source == 'miniDrop') return '✨';
  if (source == 'sharedLore') return '👥';
  return '🎯';
}

String dayloDataTitle(
  Map<String, dynamic>? input, {
  String fallback = 'Quest',
}) {
  final data = input ?? const <String, dynamic>{};
  final title = data['title']?.toString() ?? fallback;
  return '${dayloEmoji(data['activityId']?.toString() ?? '', source: data['source']?.toString(), title: title)} $title';
}

String dayloMoney(num value) {
  final digits = value.round().toString();
  return 'Rp${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
}

String dayloPriceLabel(
  String id,
  num? minimum,
  num? maximum, {
  int multiplier = 1,
}) {
  switch (dayloPriceKind(id, minimum, maximum)) {
    case DayloPriceKind.free:
      return 'Free';
    case DayloPriceKind.optional:
      return 'Free activity · Optional spending';
    case DayloPriceKind.paidUnknown:
      return 'Paid · Check price';
    case DayloPriceKind.variable:
      return 'Price varies · Check price';
    case DayloPriceKind.estimated:
      final low = minimum! * multiplier;
      final high = maximum! * multiplier;
      final amount = low == high
          ? dayloMoney(low)
          : '${dayloMoney(low)}–${dayloMoney(high)}';
      return 'Est. $amount${multiplier > 1 ? ' total' : ' / person'}';
  }
}

// Overlap policy: the activity can have an affordable option in either bracket.
// Unknown prices remain excluded from specific budgets.
bool dayloMatchesRange(
  String id,
  num? minimum,
  num? maximum,
  num low,
  num high, {
  int multiplier = 1,
}) {
  final kind = dayloPriceKind(id, minimum, maximum);
  if (low == 0 && high == 0) {
    return kind == DayloPriceKind.free || kind == DayloPriceKind.optional;
  }
  if (kind == DayloPriceKind.free || kind == DayloPriceKind.optional) {
    return low == 0;
  }
  if (kind != DayloPriceKind.estimated) return false;
  return minimum! * multiplier <= high && maximum! * multiplier >= low;
}

bool dayloMatchesBudget(
  String id,
  num? minimum,
  num? maximum,
  String budget, {
  int multiplier = 1,
}) {
  if (budget == 'any') return true;
  switch (budget) {
    case 'free':
      return dayloMatchesRange(
        id,
        minimum,
        maximum,
        0,
        0,
        multiplier: multiplier,
      );
    case 'student':
      return dayloMatchesRange(
        id,
        minimum,
        maximum,
        1,
        100000,
        multiplier: multiplier,
      );
    case 'little':
      return dayloMatchesRange(
        id,
        minimum,
        maximum,
        100001,
        500000,
        multiplier: multiplier,
      );
    case 'main':
      return dayloMatchesRange(
        id,
        minimum,
        maximum,
        500001,
        double.infinity,
        multiplier: multiplier,
      );
    default:
      return false;
  }
}

// Legacy compatibility only. Explore should pass both estimates instead.
bool dayloMatchesBudgetMaximum(String id, num maximum, String budget) =>
    dayloMatchesBudget(id, maximum, maximum, budget);

String dayloDataPrice(Map<String, dynamic>? input) {
  final data = input ?? const <String, dynamic>{};
  if (data['source'] == 'miniDrop') return 'Free';
  final id = data['activityId']?.toString() ?? '';
  if (id.isEmpty) return 'Price not set';
  final minimum = data['minCost'];
  final maximum = data['maxCost'];
  return dayloPriceLabel(
    id,
    minimum is num ? minimum : null,
    maximum is num ? maximum : null,
  );
}
