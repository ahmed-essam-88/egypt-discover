import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_discover/core.dart';

void main() {
  test('normalize arabic', () {
    expect(normalize('الإسكندرية'), normalize('الاسكندريه'));
  });
  test('distance cairo-giza is small', () {
    expect(km(30.0444, 31.2357, 29.9792, 31.1342) < 20, true);
  });
}
