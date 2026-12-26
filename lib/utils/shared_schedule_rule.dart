/// SHARED RIDES — one-off scheduling is not supported: a shared ride is booked
/// for NOW. The backend refuses schedule fields on shared bookings; the app must
/// not let a customer believe a shared ride is scheduled for later.
const String kSharedNowOnlyMessage =
    "Shared rides can only be booked for now. To travel later, schedule a taxi.";

/// Returns the message to show when the customer combines a schedule with a
/// shared ride, or null when the combination is fine.
String? sharedRideScheduleBlock({required bool scheduled, required bool shared}) =>
    (scheduled && shared) ? kSharedNowOnlyMessage : null;
