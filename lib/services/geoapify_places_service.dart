import 'dart:convert';

import 'package:http/http.dart' as http;

const geoapifyKey = String.fromEnvironment('GEOAPIFY_API_KEY');

// Approximate reference points, not GPS or municipal boundaries.
const dayloAreaCenters = <String, (double, double)>{
  'All Jakarta': (106.8272, -6.1754),
  'Jakarta Selatan': (106.8120, -6.2615),
  'Jakarta Pusat': (106.8272, -6.1754),
  'Jakarta Barat': (106.7555, -6.1670),
  'Jakarta Timur': (106.9004, -6.2250),
  'Jakarta Utara': (106.8650, -6.1320),
  'Depok': (106.8186, -6.4025),
  'Bogor': (106.7956, -6.5971),
  'Tangerang': (106.6381, -6.1783),
  'Bekasi': (106.9896, -6.2383),
  'Bandung': (107.6191, -6.9175),
  'Yogyakarta': (110.3695, -7.7956),
  'Surabaya': (112.7521, -7.2575),
  'Denpasar': (115.2167, -8.6705),
  'Medan': (98.6722, 3.5952),
  'Makassar': (119.4327, -5.1477),
  'Semarang': (110.4203, -6.9667),
  'Malang': (112.6304, -7.9666),
  'Lombok (Mataram)': (116.1167, -8.5833),
  'Labuan Bajo': (119.8877, -8.4964),
  'Anyer': (105.9190, -6.0610),
  'Pangandaran': (108.6533, -7.6950),
};

// New areas chosen with the Indonesia geocoder are kept for this session.
final _customAreaCenters = <String, (double, double)>{};

String rememberDayloArea(DayloPlace place) {
  final label = place.address.trim().isNotEmpty ? place.address.trim() : place.name;
  // The ID distinguishes similarly named destinations and avoids replacing presets.
  final key = '$label [${place.id}]';
  _customAreaCenters[key] = (place.lon, place.lat);
  return key;
}

String dayloAreaLabel(String area) {
  if (!_customAreaCenters.containsKey(area)) return area;
  return area.substring(0, area.lastIndexOf(' ['));
}

(double, double)? dayloAreaCenter(String area) =>
    dayloAreaCenters[area] ?? _customAreaCenters[area];

int dayloAreaRadius(String area) {
  if (area == 'All Jakarta') return 12000;
  if (area.startsWith('Jakarta ')) return 5000;
  return 25000;
}

// Only categories with a meaningful match. Other activities retain Maps search.
const dayloPlaceCategories = <String, String>{
  'nature_05': 'beach',
  'nature_06': 'beach',
  'nature_07': 'natural.mountain,leisure.park.nature_reserve',
  'travel_04': 'camping.camp_site',
  'nature_09': 'leisure.park.garden',
  'social_04': 'beach',
  'nature_04': 'leisure.park',
  'photo_04': 'leisure.park',
  'nature_01': 'leisure.park',
  'nature_02': 'leisure.park',
  'nature_03': 'leisure.park',
  'food_01': 'catering.cafe',
  'food_02': 'catering.restaurant,catering.food_court,catering.fast_food',
  'food_03': 'catering.cafe,catering.restaurant',
  'art_01': 'entertainment.museum',
  'art_02': 'entertainment.culture.gallery',
  'sports_01': 'sport.sports_hall,sport.sports_centre',
  'sports_02': 'sport.track,leisure.park',
  'sports_03': 'sport.sports_hall,sport.sports_centre',
  'wellness_02': 'service.beauty.spa,leisure.spa',
  'shopping_01': 'commercial.second_hand',
  'shopping_03': 'commercial.marketplace',
  'social_03': 'activity.community_center,activity.events_venue',
  'art_03': 'entertainment.culture.theatre',
  'wellness_01': 'leisure.park',
  'wellness_03': 'leisure.park',
  'creative_02': 'leisure.park',
  'entertainment_01': 'entertainment.cinema',
  'shopping_02': 'commercial.shopping_mall',
  'travel_01': 'tourism.attraction',
  'learning_01': 'education.library',
  'learning_03': 'education.library',
  'photo_01': 'leisure.park,tourism.attraction',
};

class DayloPlace {
  final String name, address, id;
  final double lat, lon;
  final double? distance;
  const DayloPlace({
    required this.name,
    required this.address,
    required this.id,
    required this.lat,
    required this.lon,
    this.distance,
  });
  Uri get mapsUri => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$lat,$lon',
  });
}

class GeoapifyPlacesService {
  Future<List<DayloPlace>> searchLocation(String query) async {
    if (geoapifyKey.isEmpty) throw StateError('Place search is not connected.');
    final uri = Uri.https('api.geoapify.com', '/v1/geocode/search', {
      'text': query.trim(),
      'format': 'geojson',
      'filter': 'countrycode:id',
      'limit': '8',
      'lang': 'id',
      'apiKey': geoapifyKey,
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw StateError('Location search unavailable.');
    final decoded = jsonDecode(response.body);
    final results = <DayloPlace>[];
    for (final feature in decoded['features'] as List) {
      final p = feature['properties'] as Map;
      final lat = p['lat'], lon = p['lon'];
      if (lat is! num || lon is! num) continue;
      final address = p['formatted']?.toString() ?? '';
      final name = p['name']?.toString().trim() ?? '';
      final label = name.isEmpty ? address : name;
      if (label.isEmpty) continue;
      results.add(DayloPlace(name: label.length > 100 ? label.substring(0, 100) : label,
        address: address, id: p['place_id']?.toString() ?? '$lat,$lon',
        lat: lat.toDouble(), lon: lon.toDouble()));
    }
    return results;
  }

  Uri mapPreview(DayloPlace place) => Uri.https('maps.geoapify.com', '/v1/staticmap', {
    'style': 'osm-bright', 'width': '600', 'height': '360', 'zoom': '16',
    'center': 'lonlat:${place.lon},${place.lat}',
    'marker': 'lonlat:${place.lon},${place.lat};color:red;size:36',
    'format': 'png', 'apiKey': geoapifyKey,
  });

  Future<List<DayloPlace>> search({
    required String activityId,
    required String area,
    int offset = 0,
  }) async {
    if (geoapifyKey.isEmpty) {
      throw StateError(
        'API key not configured. Restart with GEOAPIFY_API_KEY.',
      );
    }
    final category = dayloPlaceCategories[activityId];
    if (category == null) return [];
    final center = dayloAreaCenter(area);
    if (center == null) throw StateError('Choose a valid area first.');
    final (lon, lat) = center;
    final radius = dayloAreaRadius(area);
    final uri = Uri.https('api.geoapify.com', '/v2/places', {
      'categories': category,
      'conditions': 'named',
      'filter': 'circle:$lon,$lat,$radius',
      'bias': 'proximity:$lon,$lat',
      'limit': '40',
      'offset': '$offset',
      'lang': 'id',
      'apiKey': geoapifyKey,
    });
    http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 15));
    } catch (_) {
      // Do not expose request URLs containing keys in error messages.
      throw StateError('Connection failed. Try again.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError(
        'API key rejected. Check Geoapify project and origin restrictions.',
      );
    }
    if (response.statusCode == 429) {
      throw StateError('Request limit reached. Try later.');
    }
    if (response.statusCode != 200) {
      throw StateError('Place search unavailable (${response.statusCode}).');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['features'] is! List) {
      throw StateError('Unexpected place data.');
    }
    final places = <DayloPlace>[];
    final seen = <String>{};
    for (final item in decoded['features'] as List) {
      if (item is! Map || item['properties'] is! Map) continue;
      final p = item['properties'] as Map;
      final name = p['name']?.toString().trim() ?? '';
      final latitude = p['lat'], longitude = p['lon'];
      if (name.isEmpty || latitude is! num || longitude is! num) continue;
      final id = p['place_id']?.toString() ?? '$latitude,$longitude';
      if (!seen.add(id)) continue;
      final distance = p['distance'];
      places.add(
        DayloPlace(
          name: name,
          address: p['formatted']?.toString() ?? '',
          id: id,
          lat: latitude.toDouble(),
          lon: longitude.toDouble(),
          distance: distance is num ? distance.toDouble() : null,
        ),
      );
    }
    return places;
  }
}


/// Only completed Canon Events are passed in. Do not infer visits from plans
/// or from a manual name alone (different branches may share the same name).
int countPlaceVisits(DayloPlace place, Iterable<Map<String, dynamic>> events) {
  return events.where((data) {
    final id = data['placeId']?.toString() ?? '';
    if (id.isNotEmpty && id == place.id) return true;
    final coords = (data['placeMapsQuery']?.toString() ?? '').split(',');
    if (coords.length != 2) return false;
    final lat = double.tryParse(coords[0]);
    final lon = double.tryParse(coords[1]);
    return lat != null && lon != null &&
        (lat - place.lat).abs() < .0002 &&
        (lon - place.lon).abs() < .0002 &&
        data['location']?.toString().trim().toLowerCase() ==
            place.name.trim().toLowerCase();
  }).length;
}
