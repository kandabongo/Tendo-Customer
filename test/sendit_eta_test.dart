import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/views/pages/order/widgets/sendit_eta.view.dart';

void main() {
  group('SendIt ETA', () {
    test('shows the card only when the server enables it and knows the position', () {
      expect(SendItEtaInfo.fromJson({"success": true, "enabled": false}).showCard, isFalse);
      expect(SendItEtaInfo.fromJson({"success": true, "enabled": true, "position_known": false, "dropoff_eta_minutes": 9}).showCard, isFalse);
      expect(SendItEtaInfo.fromJson({"success": false, "enabled": true, "position_known": true, "dropoff_eta_minutes": 9}).showCard, isFalse);
      expect(SendItEtaInfo.fromJson({"success": true, "enabled": true, "position_known": true, "dropoff_eta_minutes": 9}).showCard, isTrue);
    });

    test('parses stops before and next stop', () {
      final i = SendItEtaInfo.fromJson({
        "success": true, "enabled": true, "position_known": true,
        "stops_before_next": 2, "next_stop": "dropoff", "pickup_eta_minutes": null, "dropoff_eta_minutes": 31,
      });
      expect(i.stopsBefore, 2);
      expect(i.nextStop, "dropoff");
      expect(i.pickupEtaMinutes, isNull);
      expect(i.dropoffEtaMinutes, 31);
    });
  });
}
