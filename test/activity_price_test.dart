import 'package:flutter_test/flutter_test.dart';
import 'package:daylo/core/constants/activity_presentation.dart';
void main() {
  test('Movie cost overlaps both budget brackets', () {
    expect(dayloMatchesBudget('entertainment_01', 35000, 150000, 'student'), isTrue);
    expect(dayloMatchesBudget('entertainment_01', 35000, 150000, 'little'), isTrue);
    expect(dayloMatchesBudget('entertainment_01', 35000, 150000, 'free'), isFalse);
  });
  test('Unknown paid activities do not display a false zero', () {
    expect(dayloPriceLabel('creative_01', 0, 0, multiplier: 2), 'Paid · Check price');
    expect(dayloMatchesBudget('creative_01', 0, 0, 'free'), isFalse);
  });
  test('Total budget multiplies both endpoints', () {
    expect(dayloPriceLabel('food_01', 25000, 100000, multiplier: 2), 'Est. Rp50.000–Rp200.000 total');
    expect(dayloMatchesRange('food_01', 25000, 100000, 1, 49999, multiplier: 2), isFalse);
  });
}
