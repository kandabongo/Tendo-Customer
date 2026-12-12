import 'package:fuodz/models/shared_ride.dart';

/// SHARED RIDES — which price the booking UI shows and whether it may book.
///
/// Pilot bug (2026-12-12): in Shared mode the Book button and vehicle list kept
/// showing the PRIVATE `taxi/order/summary` total, so Private and Shared looked
/// identically priced even though the backend's `taxi/shared/quote` returns a
/// discounted, server-authoritative per-passenger fare. These rules make the
/// shared quote the ONLY price shown in Shared mode, and never fall back to the
/// private price when the quote is missing or failed.
///
/// Pure + side-effect free so it is unit-tested directly.
class SharedFareDisplay {
  SharedFareDisplay._();

  /// A shared quote is usable only when the backend says Shared Rides is on and
  /// it carries a positive, server-computed passenger fare.
  static bool isUsable(SharedRideQuote? quote) {
    if (quote == null) return false;
    if (!quote.enabled) return false;
    return quote.fare.passengerFare > 0;
  }

  /// The amount shown on the Book button. In Shared mode this is ONLY the
  /// server quote's passenger fare (null while unavailable -> the UI shows a
  /// placeholder). In Private mode it is the unchanged private total.
  static double? bookTotal({
    required bool sharedMode,
    required double privateTotal,
    SharedRideQuote? quote,
  }) {
    if (!sharedMode) return privateTotal;
    return isUsable(quote) ? quote!.fare.passengerFare : null;
  }

  /// The crossed-out "before" amount. In Shared mode that is the fare before the
  /// pooling discount, shown only when a discount actually applies.
  static double? bookSubTotal({
    required bool sharedMode,
    required double privateSubTotal,
    SharedRideQuote? quote,
  }) {
    if (!sharedMode) return privateSubTotal;
    if (!isUsable(quote)) return null;
    final gross = quote!.fare.fareGross;
    return gross > quote.fare.passengerFare ? gross : null;
  }

  /// Whether the Book button may proceed.
  static bool canBook({
    required bool sharedMode,
    required bool hasVehicle,
    SharedRideQuote? quote,
  }) {
    if (!hasVehicle) return false;
    if (!sharedMode) return true;
    return isUsable(quote);
  }

  /// A customer-facing reason when the shared quote is unusable (null if usable).
  static String? unavailableReason(SharedRideQuote? quote) {
    if (isUsable(quote)) return null;
    if (quote == null) return "Shared ride price unavailable";
    final msg = quote.message?.trim();
    if (msg != null && msg.isNotEmpty) return msg;
    if (!quote.enabled) return "Shared rides are not available";
    return "Shared ride price unavailable";
  }
}
