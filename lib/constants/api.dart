import 'package:fuodz/services/auth.service.dart';

class Api {
  static const defaultBaseUrl = "https://login.letstwende.com/api";
  static const buildBaseUrl = String.fromEnvironment(
    "api",
    defaultValue: defaultBaseUrl,
  );

  static String get baseUrl {
    return buildBaseUrl.endsWith("/")
        ? buildBaseUrl.substring(0, buildBaseUrl.length - 1)
        : buildBaseUrl;
    // return "http://192.168.100.3:8000/api";
  }

  static const appSettings = "/app/settings";
  static const appOnboardings = "/app/onboarding?type=customer";
  static const faqs = "/app/faqs?type=customer";

  static const accountDelete = "/account/delete";
  static const tokenSync = "/device/token/sync";
  static const login = "/login";
  static const qrlogin = "/login/qrcode";
  static const register = "/register";
  static const registerPhone = "/register/phone";
  static const linkPhone = "/account/link-phone";
  static const logout = "/logout";
  static const forgotPassword = "/password/reset/init";
  static const verifyPhoneAccount = "/verify/phone";
  static const updateProfile = "/profile/update";
  static const updatePassword = "/profile/password/update";
  //
  static const sendOtp = "/otp/send";
  static const verifyOtp = "/otp/verify";
  static const verifyFirebaseOtp = "/otp/firebase/verify";
  static const socialLogin = "/social/login";

  //
  static const banners = "/banners";
  static const categories = "/categories";
  static const products = "/products";
  static const services = "/services";
  // Assist multi-service — providers (approved + active) offering a canonical service
  static const assistServiceProviders = "/assist/services"; // /{id}/providers
  static const bestProducts = "/products?type=best";
  static const forYouProducts = "/products?type=you";
  static const vendorTypes = "/vendor/types";
  static const vendors = "/vendors";
  static const vendorReviews = "/vendor/reviews";
  static const topVendors = "/vendors?type=top";
  static const bestVendors = "/vendors?type=best";

  static const search = "/search";
  static const tags = "/tags";
  static const searchData = "/search/data";
  static const favourites = "/favourites";
  static const favouriteVendors = "/favourite/vendors";
  static const favouriteProperties = "/favourite/properties";

  //cart & checkout
  static const coupons = "/coupons";
  static const deliveryAddresses = "/delivery/addresses";
  static const paymentMethods = "/payment/methods";
  static const orders = "/orders";
  static const trackOrder = "/track/order";
  static const syncDriverLocation = "/orders/{order}/driver/location/sync";
  static const packageOrders = "/package/orders";
  static const packageOrderSummary = "/package/order/summary";
  static const generalOrderDeliveryFeeSummary =
      "/general/order/delivery/fee/summary";
  static const generalOrderSummary = "/general/order/summary";
  static const serviceOrderSummary = "/service/order/summary";
  static const chat = "/chat/notification";
  static const rating = "/rating";

  //packages
  static const packageTypes = "/package/types";
  static const packageVendors = "/package/order/vendors";
  static const packageOrderMatch = "/package/order/match";
  static const packageVendorPricings = "/package/vendor/{id}/pricings";
  static const packageVendorAreaOfOperations =
      "/package/vendor/{id}/area/of/operations";

  //Taxi booking
  static const vehicleTypes = "/vehicle/types";
  static const vehicleTypePricing = "/vehicle/types/pricing";
  static const newTaxiBooking = "/taxi/book/order";
  static const currentTaxiBooking = "/taxi/current/order";
  static const lastRatebleTaxiBooking = "/taxi/rateable/order";
  static const cancelTaxiBooking = "/taxi/order/cancel";
  static const taxiDriverInfo = "/taxi/driver/info";
  static const taxiLocationAvailable = "/taxi/location/available";
  static const taxiTripLocationHistory = "/taxi/location/history";
  static const taxiOrderSummary = "/taxi/order/summary";

  //Shared Rides (feature-gated server-side; disabled by default)
  static const sharedRideQuote = "/taxi/shared/quote";
  static const sharedRideBook = "/taxi/shared/book";
  static const sharedRideTrip = "/taxi/shared/trip"; // /{id}/status
  // append /{passengerId}/cancel
  static const sharedRidePassenger = "/taxi/shared/passenger";

  //Route-Based Shared Rides — customer discovery (feature-gated server-side via
  //routesEnabled; endpoints return {routesEnabled:false, routes:[]} when off).
  static const sharedRoutes = "/taxi/shared/routes"; // GET list; /{id}; /{id}/stops; /{id}/quote
  static const sharedRoutesSearch = "/taxi/shared/routes/search"; // POST pickup+destination
  // A route booking reuses sharedRideBook with a shared_route_id + stop ids.

  //wallet
  static const walletBalance = "/wallet/balance";
  static const walletTopUp = "/wallet/topup";
  static const walletTransactions = "/wallet/transactions";
  static const myWalletAddress = "/wallet/my/address";
  static const walletAddressesSearch = "/wallet/address/search";
  static const walletTransfer = "/wallet/address/transfer";

  //loyaltypoints
  static const myLoyaltyPoints = "/loyalty/point/my";
  static const loyaltyPointsWithdraw = "/loyalty/point/my/withdraw";
  static const loyaltyPointsReport = "/loyalty/point/my/report";

  //property booking
  static const propertyTypes = "/property-types";
  static const properties = "/properties";
  static const property = "/properties/{id}";
  static const propertyReviews = "/properties/{id}/reviews";
  static const propertySimilar = "/properties/{id}/similar";
  static const propertyAmenities = "/property/amenities";
  static const propertyReportReasons = "/property/report/reasons";
  static const reportPropertyListing = "/property/report";
  static const propertyBookings = "/property/bookings";
  static const propertyBookingCancel = "/property/bookings/{id}/cancel";

  //map
  static const geocoderForward = "/geocoder/forward";
  static const geocoderReserve = "/geocoder/2/reserve";
  static const geocoderPlaceDetails = "/geocoder/place/details";

  //reviews
  static const productReviewSummary = "/product/review/summary";
  static const productReviews = "/product/reviews";
  static const productBoughtFrequent = "/product/frequent";

  //flash sales
  static const flashSales = "/flash/sales";
  static const externalRedirect = "/external/redirect";

  //
  static const cancellationReasons = "/cancellation/reasons";

  // Other pages
  static String get privacyPolicy {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/privacy/policy";
  }

  static String get terms {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/terms";
  }

  static String get paymentTerms {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/payment/terms";
  }

  static String get refundTerms {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/refund/terms";
  }

  static String get cancelTerms {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/cancel/terms";
  }

  static String get shippingTerms {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/shipping/terms";
  }

  static String get contactUs {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/pages/contact";
  }

  static String get inappSupport {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/support/chat";
  }

  static String get appShareLink {
    final webUrl = baseUrl.replaceAll('/api', '');
    return "$webUrl/preview/share";
  }

  // TENDO CORPORATE (GA) — company-paid transport. Server-authoritative: the app never sends a
  // fare; every endpoint returns {enabled:false} while Corporate is switched off.
  static const corporateMe = "/corporate/me";
  static const corporateInvitations = "/corporate/invitations"; // GET; POST /{memberId}/accept
  static const corporateCompanies = "/corporate/companies"; // /{id}/my-allowance, /{id}/transport/...
  static const corporateBookings = "/corporate/transport/bookings"; // /{id}/cancel
  static const corporateApprovals = "/corporate/approvals"; // /{requestId}/approve|reject|cancel
  static const corporateFareOverruns = "/corporate/transport/fare-overruns"; // /{id}/approve|reject
  static const corporateRecurring = "/corporate/transport/recurring"; // /{id}/deactivate

  static Future<String> redirectAuth({String? url, String? route}) async {
    final userToken = await AuthServices.getAuthBearerToken();
    final webUrl = "$baseUrl/external/web/redirect";
    return "$webUrl?token=$userToken&route=$route&url=$url";
  }
}
