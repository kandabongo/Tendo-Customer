/// TENDO CORPORATE — pure, testable helpers for the company-paid transport screens.
/// The server decides fares, eligibility and status; these only format and explain.

/// Booking modes accepted by the backend.
const String kCorporateModeTaxi = "taxi";
const String kCorporateModeSharedFlexible = "shared_flexible";
const String kCorporateModeSharedRoute = "shared_route";

/// Company-paid message shown wherever a fare is displayed.
const String kCompanyPaysNote =
    "Paid by your company. You will not be charged.";

/// Format integer ngwee as Kwacha with two decimals (e.g. 12345 -> "K123.45").
String corporateMoney(int? minor, {String symbol = "K"}) {
  final m = minor ?? 0;
  final negative = m < 0;
  final abs = negative ? -m : m;
  final whole = abs ~/ 100;
  final cents = (abs % 100).toString().padLeft(2, "0");
  final grouped = whole.toString().replaceAllMapped(
        RegExp(r"(\d)(?=(\d{3})+$)"),
        (match) => "${match.group(1)},",
      );
  return "${negative ? "-" : ""}$symbol$grouped.$cents";
}

/// Human label for a corporate booking status.
String corporateStatusLabel(String? status) {
  switch (status) {
    case "authorizing":
      return "Checking company approval";
    case "pending_approval":
      return "Waiting for manager approval";
    case "confirmed":
      return "Confirmed";
    case "completed":
      return "Completed";
    case "cancelled":
      return "Cancelled";
    case "rejected":
      return "Not approved";
    case "failed":
      return "Could not be booked";
    case "expired":
      return "Expired";
    default:
      return status ?? "";
  }
}

/// Whether the employee may still cancel the booking (mirrors the server rule).
bool corporateCanCancel(String? status) =>
    status == "pending_approval" || status == "confirmed";

/// Whether a booking is finished (no further updates expected).
bool corporateIsFinal(String? status) => const [
      "completed",
      "cancelled",
      "rejected",
      "failed",
      "expired",
    ].contains(status);

/// Shared rides are booked for now only; a schedule is refused before calling the API.
String? corporateScheduleBlock({required String mode, required bool scheduled}) {
  if (scheduled && mode != kCorporateModeTaxi) {
    return "Shared rides can only be booked for now. To travel later, schedule a taxi.";
  }
  return null;
}

/// Earliest and latest allowed scheduled pickup (server: now+5 min .. 30 days).
bool corporateScheduleWithinWindow(DateTime pickup, {DateTime? now}) {
  final n = now ?? DateTime.now();
  return !pickup.isBefore(n.add(const Duration(minutes: 5))) &&
      !pickup.isAfter(n.add(const Duration(days: 30)));
}

/// Server date format for scheduled_for (company timezone, Africa/Lusaka): "Y-m-d H:i".
String corporateScheduleString(DateTime local) {
  String two(int v) => v.toString().padLeft(2, "0");
  return "${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}";
}

/// Role labels for the membership card.
String corporateRoleLabel(String? role) {
  switch (role) {
    case "owner":
      return "Owner";
    case "finance_admin":
      return "Finance admin";
    case "transport_admin":
      return "Transport admin";
    case "assist_admin":
      return "Assist admin";
    case "branch_manager":
      return "Branch manager";
    case "department_manager":
      return "Department manager";
    case "employee":
      return "Employee";
    default:
      return (role ?? "").replaceAll("_", " ");
  }
}

/// Approval / refusal reasons from the server (CorporatePolicyService), in plain words.
String corporateApprovalReason(String code) {
  switch (code) {
    case "over_max_amount":
      return "Above the maximum per trip";
    case "over_approval_threshold":
      return "Above the amount that needs approval";
    case "approval_required_by_policy":
      return "Your company approves every trip";
    case "over_budget":
      return "Over budget";
    case "day_not_permitted":
      return "Not allowed on this day";
    case "time_not_permitted":
      return "Outside allowed hours";
    case "daily_booking_limit_reached":
      return "Daily trip limit reached";
    case "destination_not_approved":
      return "Destination not approved by your company";
    case "category_not_permitted":
      return "Vehicle type not allowed by your company";
    case "service_not_permitted":
      return "Transport is not enabled for you";
    case "company_not_active":
      return "Company account is not active";
    case "member_not_active":
      return "Your company access is not active";
    default:
      return code.replaceAll("_", " ");
  }
}

/// Recurring journey weekdays (ISO 1=Mon .. 7=Sun) as short labels.
String corporateDays(List<int> days) {
  const names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  final sorted = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
  if (sorted.length == 5 && sorted.first == 1 && sorted.last == 5) return "Weekdays";
  if (sorted.length == 7) return "Every day";
  return sorted.map((d) => names[d - 1]).join(", ");
}

/// A simple unique idempotency key for one booking attempt (retries reuse it).
String corporateIdempotencyKey(int userId, DateTime at, int salt) =>
    "app-$userId-${at.millisecondsSinceEpoch}-$salt";
