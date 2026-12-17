import 'package:flutter/material.dart';
import 'package:fuodz/view_models/new_parcel.vm.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// SendIt auto-match status screen.
///
/// Replaces the old courier-selection step. The customer never picks a courier;
/// the server auto-matches one. This view only reflects the state:
///   searching  -> spinner
///   assigned   -> brief confirmation (the VM auto-advances to recipient)
///   unavailable-> no courier for this route + retry / change route
///   error      -> message + retry
class CourierMatchingView extends StatelessWidget {
  const CourierMatchingView({required this.vm, Key? key}) : super(key: key);
  final NewParcelViewModel vm;

  @override
  Widget build(BuildContext context) {
    switch (vm.matchStatus) {
      case "unavailable":
        return _state(
          context,
          icon: Icons.sentiment_dissatisfied,
          color: Colors.orange,
          title: "No courier available".tr(),
          message:
              "No courier is available for this route right now. Please try again shortly."
                  .tr(),
          retry: true,
        );
      case "error":
        return _state(
          context,
          icon: Icons.error_outline,
          color: Colors.red,
          title: "Something went wrong".tr(),
          message: vm.matchError ?? "Please try again.".tr(),
          retry: true,
        );
      case "assigned":
        return _state(
          context,
          icon: Icons.check_circle,
          color: Colors.green,
          title: "Courier assigned".tr(),
          message: "Taking you to the next step...".tr(),
          retry: false,
        );
      case "searching":
      default:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                "Searching for a courier...".tr(),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  "We are matching you with an available courier for your parcel."
                      .tr(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _state(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    required bool retry,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: color),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54)),
          ),
          const SizedBox(height: 24),
          if (retry)
            ElevatedButton(
              onPressed: vm.autoMatchCourier,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                child: Text("Try again"),
              ),
            ),
          TextButton(
            onPressed: () => vm.nextForm(1),
            child: Text("Change pickup / drop-off".tr()),
          ),
        ],
      ),
    );
  }
}
