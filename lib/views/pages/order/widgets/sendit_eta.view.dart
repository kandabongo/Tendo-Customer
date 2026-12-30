import 'package:fuodz/extensions/dynamic.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/services/http.service.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

/// SendIt multi-order: the server's ETA for this parcel, taking into account
/// other stops on the courier's route. Renders nothing when the feature is off,
/// the order has no courier yet, or the courier's position is unknown.
class SendItEtaInfo {
  final bool enabled;
  final bool positionKnown;
  final int stopsBefore;
  final String? nextStop;
  final int? pickupEtaMinutes;
  final int? dropoffEtaMinutes;

  SendItEtaInfo({
    required this.enabled,
    required this.positionKnown,
    required this.stopsBefore,
    this.nextStop,
    this.pickupEtaMinutes,
    this.dropoffEtaMinutes,
  });

  factory SendItEtaInfo.fromJson(Map<String, dynamic> j) => SendItEtaInfo(
        enabled: j["success"] == true && j["enabled"] == true,
        positionKnown: j["position_known"] == true,
        stopsBefore: int.tryParse("${j["stops_before_next"]}") ?? 0,
        nextStop: j["next_stop"]?.toString(),
        pickupEtaMinutes: int.tryParse("${j["pickup_eta_minutes"]}"),
        dropoffEtaMinutes: int.tryParse("${j["dropoff_eta_minutes"]}"),
      );

  bool get showCard => enabled && positionKnown && dropoffEtaMinutes != null;

  /// e.g. "Your courier has 1 other stop before collecting your parcel."
  String get stopsLine {
    if (stopsBefore <= 0) {
      return nextStop == "pickup"
          ? "Your courier is heading to collect your parcel.".tr()
          : "Your courier is heading to you.".tr();
    }
    return (nextStop == "pickup"
            ? "Your courier has %s other stop(s) before collecting your parcel."
            : "Your courier has %s other stop(s) before reaching you.")
        .tr()
        .fill([stopsBefore]);
  }
}

class SendItEtaRequest extends HttpService {
  Future<SendItEtaInfo> eta(int orderId) async {
    final apiResult = await get("${Api.orders}/$orderId/sendit/eta");
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.body is Map) {
      return SendItEtaInfo.fromJson(Map<String, dynamic>.from(apiResponse.body));
    }
    throw "${apiResponse.message}";
  }
}

class SendItEtaView extends StatefulWidget {
  const SendItEtaView({required this.orderId, Key? key}) : super(key: key);
  final int orderId;

  @override
  State<SendItEtaView> createState() => _SendItEtaViewState();
}

class _SendItEtaViewState extends State<SendItEtaView> {
  SendItEtaInfo? info;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final i = await SendItEtaRequest().eta(widget.orderId);
      if (mounted) setState(() => info = i);
    } catch (_) {
      if (mounted) setState(() => info = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = info;
    if (i == null || !i.showCard) return const SizedBox.shrink();
    final arrival = DateTime.now().add(Duration(minutes: i.dropoffEtaMinutes!));
    final hh = arrival.hour.toString().padLeft(2, '0');
    final mm = arrival.minute.toString().padLeft(2, '0');
    return VStack([
      HStack([
        Icon(Icons.schedule, color: Colors.green.shade800, size: 20),
        8.widthBox,
        "Estimated delivery about %s (%s min)".tr().fill(["$hh:$mm", i.dropoffEtaMinutes]).text.semiBold.make().expand(),
      ]),
      4.heightBox,
      i.stopsLine.text.sm.gray700.make(),
    ]).p12().box.color(Colors.green.shade50).border(color: Colors.green.shade200).roundedSM.make().py4();
  }
}
