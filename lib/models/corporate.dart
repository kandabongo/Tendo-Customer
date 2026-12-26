/// TENDO CORPORATE — models for company-paid transport. Parsing is tolerant: unknown or
/// missing fields fall back to safe defaults so a server change never crashes the screen.

int _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse("${v ?? ""}") ?? 0;
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse("$v");
}

String? _str(dynamic v) => v == null ? null : "$v";

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> _list(dynamic v) => v is List ? v : const [];

class CorporateCompanyRef {
  final int id;
  final String name;
  final String status;

  CorporateCompanyRef({this.id = 0, this.name = "", this.status = ""});

  bool get isActive => status == "active";

  factory CorporateCompanyRef.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateCompanyRef(
      id: _int(j["id"]),
      name: _str(j["name"]) ?? "",
      status: _str(j["status"]) ?? "",
    );
  }
}

class CorporateMembership {
  final int memberId;
  final CorporateCompanyRef company;
  final String role;
  final String status;
  final String? branch;
  final String? department;
  final List<String> permissions;

  CorporateMembership({
    required this.memberId,
    required this.company,
    this.role = "employee",
    this.status = "active",
    this.branch,
    this.department,
    this.permissions = const [],
  });

  bool get isActive => status == "active";
  bool get canBook => isActive && permissions.contains("book_services");
  bool get canApprove => isActive && permissions.contains("approve_bookings");
  bool get canManageMembers => isActive && permissions.contains("manage_members");
  bool has(String permission) => isActive && permissions.contains(permission);

  /// Any company-management permission (owner, admins, managers) — shows "Manage company".
  bool get canManageAnything => const [
        "manage_company",
        "manage_branches",
        "manage_departments",
        "manage_members",
        "manage_finance",
        "view_finance",
        "manage_transport",
        "view_reports",
      ].any(has);

  factory CorporateMembership.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateMembership(
      memberId: _int(j["member_id"]),
      company: CorporateCompanyRef.fromJson(j["company"]),
      role: _str(j["role"]) ?? "employee",
      status: _str(j["status"]) ?? "active",
      branch: _str(_map(j["branch"])["name"]),
      department: _str(_map(j["department"])["name"]),
      permissions: _list(j["permissions"]).map((e) => "$e").toList(),
    );
  }
}

class CorporateInvitation {
  final int memberId;
  final CorporateCompanyRef company;
  final String role;
  final String? inviteName;

  CorporateInvitation({
    required this.memberId,
    required this.company,
    this.role = "employee",
    this.inviteName,
  });

  factory CorporateInvitation.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateInvitation(
      memberId: _int(j["member_id"]),
      company: CorporateCompanyRef.fromJson(j["company"]),
      role: _str(j["role"]) ?? "employee",
      inviteName: _str(j["invite_name"]),
    );
  }
}

class CorporateAllowanceLine {
  final String scope;
  final String service;
  final String period;
  final int limitMinor;
  final int usedMinor;
  final int remainingMinor;

  CorporateAllowanceLine({
    this.scope = "",
    this.service = "",
    this.period = "",
    this.limitMinor = 0,
    this.usedMinor = 0,
    this.remainingMinor = 0,
  });

  factory CorporateAllowanceLine.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateAllowanceLine(
      scope: _str(j["scope"]) ?? "",
      service: _str(j["service"]) ?? "",
      period: _str(j["period"]) ?? "",
      limitMinor: _int(j["limit_minor"]),
      usedMinor: _int(j["used_minor"]),
      remainingMinor: _int(j["remaining_minor"]),
    );
  }
}

class CorporateAllowance {
  final bool companyActive;
  final bool transportEligible;
  final List<CorporateAllowanceLine> lines;

  CorporateAllowance({
    this.companyActive = false,
    this.transportEligible = false,
    this.lines = const [],
  });

  List<CorporateAllowanceLine> get transportLines =>
      lines.where((l) => l.service == "transport" || l.service == "all").toList();

  factory CorporateAllowance.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateAllowance(
      companyActive: j["company_active"] == true,
      transportEligible: _map(j["eligible"])["transport"] == true,
      lines: _list(j["allowances"]).map((e) => CorporateAllowanceLine.fromJson(e)).toList(),
    );
  }
}

class CorporateQuote {
  final int fareMinor;
  final int holdMinor;
  final bool eligible;

  CorporateQuote({this.fareMinor = 0, this.holdMinor = 0, this.eligible = false});

  factory CorporateQuote.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateQuote(
      fareMinor: _int(j["fare_minor"]),
      holdMinor: _int(j["hold_minor"]),
      eligible: j["eligible"] == true,
    );
  }
}

class CorporateBooking {
  final int id;
  final String mode;
  final String status;
  final int? orderId;
  final String? orderCode;
  final int fareMinor;
  final int chargedMinor;
  final String? fare;
  final String? charged;
  final bool needsApproval;
  final bool canCancel;
  final String? pickupAddress;
  final String? dropoffAddress;
  final String? scheduledFor;
  final String? failureReason;
  final int? sharedTripId;
  final String? createdAt;

  CorporateBooking({
    required this.id,
    this.mode = "taxi",
    this.status = "",
    this.orderId,
    this.orderCode,
    this.fareMinor = 0,
    this.chargedMinor = 0,
    this.fare,
    this.charged,
    this.needsApproval = false,
    this.canCancel = false,
    this.pickupAddress,
    this.dropoffAddress,
    this.scheduledFor,
    this.failureReason,
    this.sharedTripId,
    this.createdAt,
  });

  bool get isTaxi => mode == "taxi";

  factory CorporateBooking.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateBooking(
      id: _int(j["id"]),
      mode: _str(j["mode"]) ?? "taxi",
      status: _str(j["status"]) ?? "",
      orderId: _intOrNull(j["order_id"]),
      orderCode: _str(j["order_code"]),
      fareMinor: _int(j["fare_minor"]),
      chargedMinor: _int(j["charged_minor"]),
      fare: _str(j["fare"]),
      charged: _str(j["charged"]),
      needsApproval: j["needs_approval"] == true,
      canCancel: j["can_cancel"] == true,
      pickupAddress: _str(_map(j["pickup"])["address"]),
      dropoffAddress: _str(_map(j["dropoff"])["address"]),
      scheduledFor: _str(j["scheduled_for"]),
      failureReason: _str(j["failure_reason"]),
      sharedTripId: _intOrNull(j["shared_trip_id"]),
      createdAt: _str(j["created_at"]),
    );
  }
}

class CorporateApprovalRequest {
  final int id;
  final String status;
  final int amountMinor;
  final List<String> reasons;
  final String? employeeName;
  final String? branch;
  final String? department;
  final String? createdAt;

  CorporateApprovalRequest({
    required this.id,
    this.status = "pending",
    this.amountMinor = 0,
    this.reasons = const [],
    this.employeeName,
    this.branch,
    this.department,
    this.createdAt,
  });

  factory CorporateApprovalRequest.fromJson(dynamic json) {
    final j = _map(json);
    final member = _map(j["member"]);
    return CorporateApprovalRequest(
      id: _int(j["id"]),
      status: _str(j["status"]) ?? "pending",
      amountMinor: _int(j["amount_minor"]),
      reasons: _list(j["approval_reasons"]).map((e) => "$e").toList(),
      employeeName: _str(_map(j["employee"])["name"]),
      branch: _str(_map(member["branch"])["name"]),
      department: _str(_map(member["department"])["name"]),
      createdAt: _str(j["created_at"]),
    );
  }
}

class CorporateFareOverrun {
  final int id;
  final int bookingId;
  final String status;
  final String? employee;
  final String? authorised;
  final String? finalFare;
  final String? amount;
  final String? reason;

  CorporateFareOverrun({
    required this.id,
    this.bookingId = 0,
    this.status = "pending",
    this.employee,
    this.authorised,
    this.finalFare,
    this.amount,
    this.reason,
  });

  bool get isPending => status == "pending";

  factory CorporateFareOverrun.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateFareOverrun(
      id: _int(j["id"]),
      bookingId: _int(j["booking_id"]),
      status: _str(j["status"]) ?? "pending",
      employee: _str(j["employee"]),
      authorised: _str(j["authorised"]),
      finalFare: _str(j["final"]),
      amount: _str(j["amount"]),
      reason: _str(j["reason"]),
    );
  }
}

class CorporateRecurringJourney {
  final int id;
  final String journeyType;
  final String mode;
  final List<int> days;
  final String pickupTime;
  final bool isActive;
  final String? pickupAddress;
  final String? dropoffAddress;

  CorporateRecurringJourney({
    required this.id,
    this.journeyType = "morning",
    this.mode = "taxi",
    this.days = const [],
    this.pickupTime = "",
    this.isActive = true,
    this.pickupAddress,
    this.dropoffAddress,
  });

  factory CorporateRecurringJourney.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateRecurringJourney(
      id: _int(j["id"]),
      journeyType: _str(j["journey_type"]) ?? "morning",
      mode: _str(j["mode"]) ?? "taxi",
      days: _list(j["days"]).map((e) => _int(e)).toList(),
      pickupTime: (_str(j["pickup_time"]) ?? "").length >= 5
          ? (_str(j["pickup_time"]) ?? "").substring(0, 5)
          : (_str(j["pickup_time"]) ?? ""),
      isActive: j["is_active"] == true || j["is_active"] == 1,
      pickupAddress: _str(_map(j["pickup"])["address"]),
      dropoffAddress: _str(_map(j["dropoff"])["address"]),
    );
  }
}
