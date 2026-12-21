// Presentation and budget policy, keyed by the existing catalog IDs.
// No Firestore schema changes. Existing numeric fields remain compatible.
const dayloActivityEmojis = <String, String>{
  'nature_04': '🚶',
  'nature_05': '🏖️',
  'nature_06': '🌅',
  'nature_07': '🥾',
  'nature_08': '💦',
  'travel_04': '⛺',
  'travel_05': '🏝️',
  'sports_04': '🤿',
  'nature_09': '🌿',
  'travel_06': '🚗',
  'social_04': '🧤',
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
  'nature_04', 'creative_04', 'photo_04', 'social_04',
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

// Present legacy catalog copy in the current voice without rewriting saved data.
const _legacyDescriptions = <String, String>{
  'Put your phone away and take a short walk somewhere safe and nearby.': 'Taruh HP dulu, jalan santai di tempat aman dekat kamu.',
  'Take a piece of paper and sketch an everyday object without scrolling.': 'Ambil kertas, sketch benda di sekitar tanpa scrolling.',
  'Notice three interesting details nearby and capture one photo to remember.': 'Cari tiga detail menarik di sekitar, capture satu buat memory.',
  'Bring some snacks, find a cozy spot, and enjoy the golden hour.': 'Bawa snack, cari spot cozy, nikmatin golden hour.',
  'Start your day with fresh air and a peaceful walk outside.': 'Start hari kamu dengan fresh air dan jalan santai.',
  'Discover a new cafe and try something you have never ordered.': 'Cobain cafe baru dan order sesuatu yang belum pernah kamu pesan.',
  'Explore local street food and find your new favorite snack.': 'Hunting jajanan lokal, siapa tahu nemu snack favorit baru.',
  'Spend an afternoon discovering art, history, and culture.': 'Explore seni, sejarah, dan budaya di museum.',
  'Visit an art gallery and discover something that inspires you.': 'Mampir ke gallery dan cari karya yang bikin kamu inspired.',
  'Get moving and challenge your favorite people.': 'Ajak bestie main badminton dan gerak bareng.',
  'Explore a new route and enjoy the outdoors.': 'Cobain rute sepeda baru sambil nikmatin outdoor.',
  'Take a quiet moment to breathe and reconnect with yourself.': 'Ambil waktu tenang buat tarik napas dan reconnect sama diri sendiri.',
  'Give yourself a relaxing little treat.': 'Saatnya kasih diri sendiri little treat yang relaxing.',
  'Make something with your hands and take home a new memory.': 'Bikin karya pottery sendiri dan bawa pulang memory baru.',
  'Bring a notebook and draw whatever catches your eye.': 'Bawa notebook, gambar apa aja yang menarik perhatian kamu.',
  'Put your phone away and enjoy a movie on the big screen.': 'Pause scrolling, nikmatin film di layar lebar.',
  'Sing your favorite songs with your favorite people.': 'Nyanyi lagu favorit bareng orang favorit kamu.',
  'Find unique pieces and give them a second life.': 'Hunting barang unik dan kasih mereka second life.',
  'Explore new stores without committing to a purchase.': 'Lihat-lihat toko baru tanpa harus checkout.',
  'Visit a neighborhood you have never explored before.': 'Explore area kota yang belum pernah kamu datengin.',
  'Plan a short getaway and discover somewhere new.': 'Bikin short getaway ke tempat baru.',
  'Find a new book and spend some time reading offline.': 'Cari buku baru dan baca sebentar tanpa scrolling.',
  'Join a workshop and discover a skill you have always wanted.': 'Join workshop dan cobain skill yang pengin kamu pelajari.',
  'Give your time to a cause that matters to you.': 'Luangin waktu buat kegiatan sosial yang kamu peduliin.',
  'Get together and enjoy a friendly competition.': 'Kumpul bareng dan seru-seruan main board game.',
  'Capture little moments around your neighborhood.': 'Capture momen kecil di sekitar rumah atau neighborhood kamu.',
  'Make silly poses and bring home some memories.': 'Pose sesuka hati dan bawa pulang hasil photo booth.',
  'Spend a little time caring for a public green space.': 'Luangin waktu buat bantu bersihin ruang hijau publik.',
  'Try a breakfast spot you have not visited.': 'Cobain spot sarapan yang belum pernah kamu datengin.',
  'Watch a local stage performance.': 'Nonton pertunjukan panggung lokal secara langsung.',
  'Book a beginner-friendly activity or lesson.': 'Cobain kelas olahraga yang beginner-friendly.',
  'Take a gentle offline break outdoors.': 'Ambil offline break di tempat outdoor yang nyaman.',
  'Learn a new craft through an extended class.': 'Join kelas creative buat belajar craft baru.',
  'Enjoy an in-person music performance.': 'Nikmatin live music langsung di venue.',
  'Discover products from local makers.': 'Explore produk dan karya dari local makers.',
  'Discover a destination on a planned day trip.': 'Explore destinasi lewat day trip yang udah direncanain.',
  'Attend a free public talk or read a new topic.': 'Ikut public talk gratis atau baca topik baru.',
  'Meet new people through a public community event.': 'Kenalan sama orang baru di event komunitas publik.',
  'Plan a creative studio photo session.': 'Bikin plan sesi foto kreatif di studio.',
};

String dayloDataDescription(Map<String, dynamic>? data, {String fallback = ''}) {
  final value = data?['description']?.toString() ?? fallback;
  final source = data?['source'];
  if (source != 'outside' && source != 'dayDrop' && data?['activityId'] == null) return value;
  final split = value.indexOf('\n\nPlanned place: ');
  if (split >= 0) {
    final intro = value.substring(0, split);
    return (_legacyDescriptions[intro] ?? intro) + value.substring(split);
  }
  return _legacyDescriptions[value] ?? value;
}
