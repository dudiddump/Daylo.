import 'package:flutter_test/flutter_test.dart';
import 'package:daylo/services/geoapify_places_service.dart';

void main() {
  const place = DayloPlace(name: 'Cafe A', address: 'Jakarta', id: 'a',
    lat: -6.2, lon: 106.8);
  test('counts exact IDs and matching nearby named coordinates', () {
    expect(countPlaceVisits(place, [
      {'placeId': 'a'},
      {'placeId': 'different-provider-id', 'location': 'Cafe A',
        'placeMapsQuery': '-6.20001,106.80001'},
      {'location': 'Cafe A'},
      {'placeId': 'b', 'location': 'Cafe A', 'placeMapsQuery': '-6.3,106.9'},
      {'location': 'Different cafe', 'placeMapsQuery': '-6.2,106.8'},
    ]), 2);
  });
}
