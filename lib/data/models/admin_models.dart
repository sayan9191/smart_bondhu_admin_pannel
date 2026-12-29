class DashboardStats {
  const DashboardStats({
    required this.totalUsers,
    required this.totalBookings,
    required this.bookingsToday,
    required this.newUsersToday,
    required this.pendingBookings,
    required this.completedBookings,
    required this.totalRevenue,
    required this.revenueToday,
    required this.activeVendors,
    this.periodStart,
    this.periodEnd,
  });

  final int totalUsers;
  final int totalBookings;
  final int bookingsToday;
  final int newUsersToday;
  final int pendingBookings;
  final int completedBookings;
  final double totalRevenue;
  final double revenueToday;
  final int activeVendors;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalUsers: json['total_users'] as int,
      totalBookings: json['total_bookings'] as int,
      bookingsToday: json['bookings_today'] as int,
      newUsersToday: json['new_users_today'] as int,
      pendingBookings: json['pending_bookings'] as int,
      completedBookings: json['completed_bookings'] as int,
      totalRevenue: double.parse(json['total_revenue'].toString()),
      revenueToday: double.parse(json['revenue_today'].toString()),
      activeVendors: json['active_vendors'] as int,
      periodStart: json['period_start'] != null
          ? DateTime.parse(json['period_start'] as String)
          : null,
      periodEnd: json['period_end'] != null
          ? DateTime.parse(json['period_end'] as String)
          : null,
    );
  }
}

class RevenueChartData {
  const RevenueChartData({
    required this.points,
    this.periodStart,
    this.periodEnd,
  });

  final List<RevenuePoint> points;
  final DateTime? periodStart;
  final DateTime? periodEnd;
}

class RevenuePoint {
  const RevenuePoint({
    required this.date,
    required this.revenue,
    required this.bookings,
  });

  final DateTime date;
  final double revenue;
  final int bookings;

  factory RevenuePoint.fromJson(Map<String, dynamic> json) {
    return RevenuePoint(
      date: DateTime.parse(json['date'] as String),
      revenue: double.parse(json['revenue'].toString()),
      bookings: json['bookings'] as int,
    );
  }
}

class Paginated<T> {
  const Paginated({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    return Paginated(
      items: (json['items'] as List<dynamic>)
          .map((e) => fromJsonT(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      totalPages: json['total_pages'] as int,
    );
  }
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.phone,
    required this.fullName,
    required this.role,
    required this.isActive,
    required this.isVerified,
    required this.createdAt,
    required this.bookingsCount,
  });

  final String id;
  final String? email;
  final String? phone;
  final String? fullName;
  final String role;
  final bool isActive;
  final bool isVerified;
  final DateTime createdAt;
  final int bookingsCount;

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      fullName: json['full_name'] as String?,
      role: json['role'] as String,
      isActive: json['is_active'] as bool,
      isVerified: json['is_verified'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      bookingsCount: json['bookings_count'] as int,
    );
  }
}

class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.bookingNumber,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.serviceName,
    required this.addressSummary,
    required this.scheduledAt,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    this.vendorName,
    this.quantity = 1,
    this.postalCode,
    this.cancelReason,
    this.hasPartners = true,
  });

  final String id;
  final String bookingNumber;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String serviceName;
  final String? addressSummary;
  final DateTime scheduledAt;
  final String status;
  final double totalAmount;
  final DateTime createdAt;
  final String? vendorName;
  final int quantity;

  /// "3 bikes", "2 trees". Keep the rules the same as `BookingUnit` in the customer app.
  String get quantityText {
    final name = serviceName.toLowerCase();
    final unit = _units.entries.where((e) => e.value.hasMatch(name)).firstOrNull?.key ?? 'worker';
    return quantity == 1 ? '1 $unit' : '$quantity ${unit}s';
  }

  /// The first match wins.
  static final _units = {
    'bike': RegExp(r'\bbikes?\b'),
    'car': RegExp(r'\bcars?\b|\bwash\b|premium deep cleaning'),
    'tree': RegExp(r'harvest|\btrees?\b'),
    'hour': RegExp(r'per hour extra|extra hour'),
    'driver': RegExp(r'\bdriv(er|ers|ing|e)\b|pickup'),
    'cook': RegExp(r'\bcook|\d persons\b|breakfast|\bmenu\b'),
    'helper': RegExp(r'\bhelpers?\b'),
  };
  final String? postalCode;
  final String? cancelReason;

  /// False while the server has no partner feature yet.
  final bool hasPartners;

  bool get canAssignPartner =>
      hasPartners && const {'pending', 'confirmed', 'assigned', 'in_progress'}.contains(status);

  factory AdminBooking.fromJson(Map<String, dynamic> json) {
    return AdminBooking(
      id: json['id'] as String,
      bookingNumber: json['booking_number'] as String,
      customerName: json['customer_name'] as String?,
      customerEmail: json['customer_email'] as String?,
      customerPhone: json['customer_phone'] as String?,
      serviceName: json['service_name'] as String,
      addressSummary: json['address_summary'] as String?,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String).toLocal(),
      status: json['status'] as String,
      totalAmount: double.parse(json['total_amount'].toString()),
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      vendorName: json['vendor_name'] as String?,
      quantity: json['quantity'] as int? ?? 1,
      postalCode: json['postal_code'] as String?,
      cancelReason: json['cancel_reason'] as String?,
      hasPartners: json.containsKey('vendor_name'),
    );
  }
}

/// A discount code.
class Offer {
  Offer.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        code = j['code'] as String,
        isPercent = (j['coupon_type'] as String? ?? '').startsWith('percent'),
        value = _amount(j['value']) ?? 0,
        minOrder = _amount(j['min_order_amount']),
        maxDiscount = _amount(j['max_discount']),
        isActive = j['is_active'] as bool? ?? true,
        description = j['description'] as String?;

  final String id;
  final String code;
  final bool isPercent;
  final double value;
  final double? minOrder;
  final double? maxDiscount;
  final bool isActive;
  final String? description;

  String get discountText => isPercent
      ? '${_short(value)}% off${maxDiscount == null ? '' : ', up to ₹${_short(maxDiscount!)}'}'
      : '₹${_short(value)} off';
  String get minimumText => minOrder == null ? 'No minimum order' : 'Orders from ₹${_short(minOrder!)}';

  static double? _amount(dynamic v) => v == null ? null : double.tryParse(v.toString());
  static String _short(double n) => n.toStringAsFixed(n == n.roundToDouble() ? 0 : 2);
}

/// A text card in the Rewards section of the customer app.
class Reward {
  const Reward({required this.title, this.detail = ''});

  Reward.fromJson(Map<String, dynamic> j)
      : title = j['title'] as String? ?? '',
        detail = j['detail'] as String? ?? '';

  final String title;
  final String detail;

  Map<String, dynamic> toJson() => {'title': title, 'detail': detail};
}

class AppSettings {
  const AppSettings({
    required this.maintenanceMode,
    required this.maintenanceMessage,
    this.canPauseBooking = false,
    this.bookingPaused = false,
    this.bookingPausedMessage = '',
    required this.forceUpdate,
    required this.minAndroidVersion,
    required this.minIosVersion,
    required this.androidStoreUrl,
    required this.iosStoreUrl,
    this.rewards,
    this.latestAndroidVersion = '1.0.0',
    this.reminderEnabled = true,
    this.reminderAfterHours = 3,
    this.pushReady = false,
  });

  /// Newest version in the Play Store; older apps offer an update.
  final String latestAndroidVersion;
  final bool reminderEnabled;
  final int reminderAfterHours;

  /// False while the server cannot reach phones.
  final bool pushReady;

  /// Whether customers must have the newest version.
  bool get mustUpdate => latestAndroidVersion != '1.0.0' && minAndroidVersion == latestAndroidVersion;

  /// The oldest version that keeps working after [latest] is saved.
  String minVersionFor(String latest, {required bool must}) {
    if (must) return latest;
    // Switching it off for the same version takes the lock away again;
    // an optional newer version keeps the earlier limit.
    return latest == latestAndroidVersion && mustUpdate ? '1.0.0' : minAndroidVersion;
  }

  final bool maintenanceMode;
  final String maintenanceMessage;
  /// False when the server is too old to stop all booking.
  final bool canPauseBooking;
  final bool bookingPaused;
  final String bookingPausedMessage;
  final bool forceUpdate;
  final String minAndroidVersion;
  final String minIosVersion;
  final String androidStoreUrl;
  final String iosStoreUrl;

  /// Null when the server is too old to store rewards.
  final List<Reward>? rewards;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        maintenanceMode: json['maintenance_mode'] as bool? ?? false,
        maintenanceMessage: json['maintenance_message'] as String? ?? '',
        canPauseBooking: json.containsKey('booking_paused'),
        bookingPaused: json['booking_paused'] as bool? ?? false,
        bookingPausedMessage: json['booking_paused_message'] as String? ?? '',
        forceUpdate: json['force_update'] as bool? ?? false,
        minAndroidVersion: json['min_android_version'] as String? ?? '1.0.0',
        minIosVersion: json['min_ios_version'] as String? ?? '1.0.0',
        androidStoreUrl: json['android_store_url'] as String? ?? '',
        iosStoreUrl: json['ios_store_url'] as String? ?? '',
        latestAndroidVersion: json['latest_android_version'] as String? ?? '1.0.0',
        reminderEnabled: json['reminder_enabled'] as bool? ?? true,
        reminderAfterHours: (json['reminder_after_hours'] as num?)?.toInt() ?? 3,
        pushReady: json['push_ready'] as bool? ?? false,
        rewards: (json['rewards'] as List<dynamic>?)
            ?.map((e) => Reward.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );

  AppSettings copyWith({
    bool? maintenanceMode,
    String? maintenanceMessage,
    bool? bookingPaused,
    String? bookingPausedMessage,
    String? latestAndroidVersion,
    String? minAndroidVersion,
    bool? reminderEnabled,
    int? reminderAfterHours,
  }) =>
      AppSettings(
        maintenanceMode: maintenanceMode ?? this.maintenanceMode,
        maintenanceMessage: maintenanceMessage ?? this.maintenanceMessage,
        canPauseBooking: canPauseBooking,
        bookingPaused: bookingPaused ?? this.bookingPaused,
        bookingPausedMessage: bookingPausedMessage ?? this.bookingPausedMessage,
        forceUpdate: forceUpdate,
        latestAndroidVersion: latestAndroidVersion ?? this.latestAndroidVersion,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderAfterHours: reminderAfterHours ?? this.reminderAfterHours,
        pushReady: pushReady,
        minAndroidVersion: minAndroidVersion ?? this.minAndroidVersion,
        minIosVersion: minIosVersion,
        androidStoreUrl: androidStoreUrl,
        iosStoreUrl: iosStoreUrl,
        rewards: rewards,
      );

  Map<String, dynamic> toUpdateJson() => {
        'booking_paused': bookingPaused,
        'booking_paused_message': bookingPausedMessage,
        'maintenance_mode': maintenanceMode,
        'maintenance_message': maintenanceMessage,
        // Apps up to 1.2.0 lock everybody out while this is on; the versions do the work.
        'force_update': false,
        'latest_android_version': latestAndroidVersion,
        'min_android_version': minAndroidVersion,
        'reminder_enabled': reminderEnabled,
        'reminder_after_hours': reminderAfterHours,
      };
}

class BroadcastResult {
  const BroadcastResult({required this.recipients, required this.delivered});

  final int recipients;

  /// Phones that got it.
  final int delivered;

  factory BroadcastResult.fromJson(Map<String, dynamic> json) => BroadcastResult(
        recipients: json['recipients'] as int? ?? 0,
        delivered: json['delivered'] as int? ?? 0,
      );
}

class AdminCatalogService {
  const AdminCatalogService({
    required this.id,
    required this.name,
    required this.slug,
    required this.basePrice,
    required this.durationMinutes,
    required this.isActive,
    this.description,
    this.nameBn,
    this.descriptionBn,
    this.imageUrl,
    this.isPaused = false,
    this.pauseMessage,
    this.maxQuantity = 1,
    this.priceIsStarting = false,
    this.canPause = true,
  });

  final String id;
  final String name;
  final String slug;
  final double basePrice;
  final int durationMinutes;
  final bool isActive;
  final String? description;
  final String? nameBn;
  final String? descriptionBn;
  final String? imageUrl;
  final bool isPaused;
  final String? pauseMessage;
  final int maxQuantity;
  final bool priceIsStarting;

  /// False while the server cannot store a pause, worker limit or "Starting" price.
  final bool canPause;

  factory AdminCatalogService.fromJson(Map<String, dynamic> json) => AdminCatalogService(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        basePrice: double.parse(json['base_price'].toString()),
        durationMinutes: json['duration_minutes'] as int,
        isActive: json['is_active'] as bool? ?? true,
        description: json['description'] as String?,
        nameBn: json['name_bn'] as String?,
        descriptionBn: json['description_bn'] as String?,
        imageUrl: json['image_url'] as String?,
        isPaused: json['is_paused'] as bool? ?? false,
        pauseMessage: json['pause_message'] as String?,
        maxQuantity: json['max_quantity'] as int? ?? 1,
        priceIsStarting: json['price_is_starting'] as bool? ?? false,
        canPause: json.containsKey('is_paused'),
      );
}

class AdminCatalogSubCategory {
  const AdminCatalogSubCategory({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.services,
    this.isActive = true,
    this.nameBn,
  });

  final bool isActive;
  final String? nameBn;

  final String id;
  final String categoryId;
  final String name;
  final String slug;
  final List<AdminCatalogService> services;

  factory AdminCatalogSubCategory.fromJson(Map<String, dynamic> json) => AdminCatalogSubCategory(
        id: json['id'] as String,
        categoryId: json['category_id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        nameBn: json['name_bn'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        services: (json['services'] as List<dynamic>? ?? [])
            .map((e) => AdminCatalogService.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AdminCatalogCategory {
  const AdminCatalogCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.isActive,
    required this.subCategories,
    this.description,
    this.nameBn,
    this.descriptionBn,
    this.imageUrl,
    this.canTranslate = true,
    this.isPaused = false,
    this.pauseMessage,
    this.canPause = true,
  });

  final bool canPause;
  final String? description;
  final String? nameBn;
  final String? descriptionBn;
  final String? imageUrl;

  /// False while the server cannot store Bengali texts.
  final bool canTranslate;
  final bool isPaused;
  final String? pauseMessage;

  final String id;
  final String name;
  final String slug;
  final bool isActive;
  final List<AdminCatalogSubCategory> subCategories;

  /// Customers find at least one service when they open this category.
  bool get hasVisibleServices => subCategories.any((sub) => sub.isActive && sub.services.any((s) => s.isActive));

  factory AdminCatalogCategory.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>;
    final subs = (json['sub_categories'] as List<dynamic>? ?? [])
        .map((e) => AdminCatalogSubCategory.fromJson(e as Map<String, dynamic>))
        .toList();
    return AdminCatalogCategory(
      id: category['id'] as String,
      name: category['name'] as String,
      slug: category['slug'] as String,
      isActive: category['is_active'] as bool? ?? true,
      description: category['description'] as String?,
      nameBn: category['name_bn'] as String?,
      descriptionBn: category['description_bn'] as String?,
      imageUrl: category['image_url'] as String?,
      canTranslate: category.containsKey('name_bn'),
      isPaused: category['is_paused'] as bool? ?? false,
      pauseMessage: category['pause_message'] as String?,
      canPause: category.containsKey('is_paused'),
      subCategories: subs,
    );
  }
}
