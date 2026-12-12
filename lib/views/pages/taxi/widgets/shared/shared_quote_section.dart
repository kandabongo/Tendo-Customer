import 'package:flutter/material.dart';
import 'package:fuodz/view_models/taxi.vm.dart';
import 'package:fuodz/views/pages/taxi/widgets/shared/shared_ride_fare_view.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// SHARED RIDES — the shared price block shown under the Private/Shared
/// selector while Shared is chosen. It is the single place the shared fare is
/// shown, and it never falls back to the private price: it shows the server
/// quote, a loading state, or a clear error with Retry.
class SharedQuoteSection extends StatelessWidget {
  const SharedQuoteSection(this.vm, {Key? key}) : super(key: key);

  final TaxiViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (!vm.isSharedMode) return const SizedBox.shrink();

    if (vm.busy("sharedQuote")) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text("Getting your shared fare…".tr()),
          ],
        ),
      );
    }

    if (vm.sharedQuoteUsable) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SharedRideFareView(
          fare: vm.sharedQuote!.fare,
          pooled: vm.sharedQuote!.poolable,
        ),
      );
    }

    if (vm.selectedVehicleType == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text("Select a vehicle to see your shared fare".tr()),
      );
    }

    return Container(
      key: const Key("shared-quote-error"),
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              (vm.sharedQuoteError ?? "Shared ride price unavailable").tr(),
            ),
          ),
          TextButton(
            onPressed: vm.fetchSharedQuote,
            child: Text("Retry".tr()),
          ),
        ],
      ),
    );
  }
}
