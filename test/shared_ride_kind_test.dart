import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/utils/shared_ride_kind.dart';

void main() {
  test('no route details -> flexible shared ride', () {
    final k = sharedRideKind();
    expect(k.isFixedRoute, isFalse);
    expect(k.title, "Flexible shared ride");
  });

  test('blank route name is still flexible (never a half-labelled route)', () {
    expect(sharedRideKind(routeName: "  ", boardAt: "Chelston").isFixedRoute, isFalse);
  });

  test('fixed route shows name and stops', () {
    final k = sharedRideKind(routeName: "Chelston to town", boardAt: "Chelston", getOffAt: "Town Centre");
    expect(k.isFixedRoute, isTrue);
    expect(k.title, "Fixed route · Chelston to town");
    expect(k.subtitle, "Board at Chelston, get off at Town Centre");
  });

  test('fixed route without stop names has no subtitle', () {
    final k = sharedRideKind(routeName: "Chelston to town");
    expect(k.isFixedRoute, isTrue);
    expect(k.subtitle, isNull);
  });

  test('fixed route with unknown name (Corporate trip list) is still fixed', () {
    final k = sharedRideKind(fixedRoute: true, boardAt: "Chelston", getOffAt: "Town Centre");
    expect(k.isFixedRoute, isTrue);
    expect(k.title, "Fixed route");
    expect(k.subtitle, "Board at Chelston, get off at Town Centre");
  });
}
