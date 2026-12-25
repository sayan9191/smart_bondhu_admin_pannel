import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/data/models/area_models.dart';

class AdminApi {
  AdminApi(this._client);

  final ApiClient _client;

  /// False for a server from before admin login, which needs no session.
  Future<bool> serverHasLogin() async {
    try {
      await _client.dio.post<dynamic>('/auth/admin/login', data: const <String, dynamic>{});
    } on DioException catch (e) {
      return e.response?.statusCode != 404;
    }
    return true;
  }

  /// Returns the session token.
  Future<String> login(String email, String password) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/auth/admin/login',
      data: {'email': email, 'password': password},
    );
    return response.data!['access_token'] as String;
  }

  Future<DashboardStats> getDashboardStats({
    String? startDate,
    String? endDate,
  }) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '/admin/dashboard/stats',
      queryParameters: {
        if (startDate != null) 'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
      },
    );
    return DashboardStats.fromJson(response.data!);
  }

  Future<RevenueChartData> getRevenueChart({
    int? days,
    String? startDate,
    String? endDate,
  }) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '/admin/dashboard/revenue',
      queryParameters: {
        if (days != null) 'days': days,
        if (startDate != null) 'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
      },
    );
    final data = response.data!;
    final points = (data['points'] as List<dynamic>)
        .map((e) => RevenuePoint.fromJson(e as Map<String, dynamic>))
        .toList();
    return RevenueChartData(
      points: points,
      periodStart: data['period_start'] != null
          ? DateTime.parse(data['period_start'] as String)
          : null,
      periodEnd: data['period_end'] != null
          ? DateTime.parse(data['period_end'] as String)
          : null,
    );
  }

  Future<String> exportOrdersReport({
    String? startDate,
    String? endDate,
  }) async {
    final response = await _client.dio.get<String>(
      '/admin/dashboard/export',
      queryParameters: {
        if (startDate != null) 'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
      },
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  }

  Future<Paginated<AdminUser>> getUsers({int page = 1, String search = ''}) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '/admin/users',
      queryParameters: {
        'page': page,
        'page_size': 20,
        if (search.isNotEmpty) 'search': search,
      },
    );
    return Paginated.fromJson(response.data!, AdminUser.fromJson);
  }

  Future<AdminUser> updateUser(String userId, {bool? isActive, String? role}) async {
    final response = await _client.dio.patch<Map<String, dynamic>>(
      '/admin/users/$userId',
      data: {
        if (isActive != null) 'is_active': isActive,
        if (role != null) 'role': role,
      },
    );
    return AdminUser.fromJson(response.data!);
  }

  Future<Paginated<AdminBooking>> getBookings({
    int page = 1,
    String? status,
    String search = '',
  }) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '/admin/bookings',
      queryParameters: {
        'page': page,
        'page_size': 20,
        if (status != null && status.isNotEmpty) 'status': status,
        if (search.isNotEmpty) 'search': search,
      },
    );
    return Paginated.fromJson(response.data!, AdminBooking.fromJson);
  }

  Future<AdminBooking> updateBookingStatus(
    String bookingId,
    String status, {
    String? notes,
  }) async {
    final response = await _client.dio.patch<Map<String, dynamic>>(
      '/admin/bookings/$bookingId/status',
      data: {
        'status': status,
        if (notes != null) 'notes': notes,
      },
    );
    return AdminBooking.fromJson(response.data!);
  }

  Future<AppSettings> getAppSettings() async {
    final response = await _client.dio.get<Map<String, dynamic>>('/admin/settings');
    return AppSettings.fromJson(response.data!);
  }

  Future<AppSettings> updateAppSettings(AppSettings settings) async {
    final response = await _client.dio.patch<Map<String, dynamic>>(
      '/admin/settings',
      data: settings.toUpdateJson(),
    );
    return AppSettings.fromJson(response.data!);
  }

  Future<BroadcastResult> broadcastNotification({
    required String title,
    required String body,
    String notificationType = 'promotion',
    String? screen,
    String? code,
  }) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/admin/notifications/broadcast',
      data: {
        'title': title,
        'body': body,
        'notification_type': notificationType,
        if (screen != null) 'screen': screen,
        if (code != null) 'code': code,
      },
    );
    return BroadcastResult.fromJson(response.data!);
  }

  Future<List<AdminCatalogCategory>> getCatalog() async {
    final response = await _client.dio.get<Map<String, dynamic>>('/admin/catalog');
    final categories = response.data!['categories'] as List<dynamic>;
    return categories
        .map((e) => AdminCatalogCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Uploads an image file (picked from the gallery) to the backend, which
  /// compresses it and stores it, then returns the public image URL to save
  /// in a category or service's `image_url`.
  Future<String> uploadCatalogImage(String filePath) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/admin/catalog/upload',
      data: form,
    );
    return response.data!['image_url'] as String;
  }

  Future<void> createCategory({
    required String name,
    required String slug,
    String? imageUrl,
  }) async {
    await _client.dio.post('/admin/catalog/categories', data: {
      'name': name,
      'slug': slug,
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
    });
  }

  Future<void> createSubCategory({
    required String categoryId,
    required String name,
    required String slug,
  }) async {
    await _client.dio.post('/admin/catalog/sub-categories', data: {
      'category_id': categoryId,
      'name': name,
      'slug': slug,
    });
  }

  Future<void> createService({
    required String subCategoryId,
    required String name,
    required String slug,
    required double basePrice,
    required int durationMinutes,
    String? description,
    String? imageUrl,
    int maxQuantity = 1,
    bool priceIsStarting = false,
  }) async {
    await _client.dio.post('/admin/catalog/services', data: {
      'sub_category_id': subCategoryId,
      'name': name,
      'slug': slug,
      'base_price': basePrice,
      'duration_minutes': durationMinutes,
      'max_quantity': maxQuantity,
      'price_is_starting': priceIsStarting,
      if (description != null && description.isNotEmpty) 'description': description,
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
    });
  }

  /// Pause / resume or hide / show. [kind] is `categories`, `sub-categories`
  /// or `services` (sub-categories can be hidden but not paused).
  Future<void> setCatalogState(
    String kind,
    String id, {
    bool? isActive,
    bool? isPaused,
    String? pauseMessage,
  }) async {
    await _client.dio.patch('/admin/catalog/$kind/$id', data: {
      if (isActive != null) 'is_active': isActive,
      if (isPaused != null) 'is_paused': isPaused,
      if (pauseMessage != null) 'pause_message': pauseMessage,
    });
  }

  Future<void> updateCategory(String id, {String? name, String? imageUrl, String? description}) async {
    await _client.dio.patch('/admin/catalog/categories/$id', data: {
      if (description != null) 'description': description,
      if (name != null && name.isNotEmpty) 'name': name,
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
    });
  }

  Future<void> updateSubCategory(String id, {String? name}) async {
    await _client.dio.patch('/admin/catalog/sub-categories/$id', data: {
      if (name != null && name.isNotEmpty) 'name': name,
    });
  }

  Future<void> updateService(
    String id, {
    String? name,
    double? basePrice,
    int? durationMinutes,
    String? description,
    String? imageUrl,
    int? maxQuantity,
    bool? priceIsStarting,
  }) async {
    await _client.dio.patch('/admin/catalog/services/$id', data: {
      if (name != null && name.isNotEmpty) 'name': name,
      if (basePrice != null) 'base_price': basePrice,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      if (maxQuantity != null) 'max_quantity': maxQuantity,
      if (priceIsStarting != null) 'price_is_starting': priceIsStarting,
      if (description != null) 'description': description,
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
    });
  }

  Future<void> deleteCategory(String id) async {
    await _client.dio.delete('/admin/catalog/categories/$id');
  }

  Future<void> deleteSubCategory(String id) async {
    await _client.dio.delete('/admin/catalog/sub-categories/$id');
  }

  Future<void> deleteService(String id) async {
    await _client.dio.delete('/admin/catalog/services/$id');
  }

  // ---------------- Service areas, partners, waitlist ----------------
  Future<List<T>> _list<T>(String path, T Function(Map<String, dynamic>) parse) async {
    final response = await _client.dio.get<List<dynamic>>(path);
    return (response.data ?? []).map((e) => parse(e as Map<String, dynamic>)).toList();
  }

  Future<List<ServiceArea>> getAreas() => _list('/admin/service-areas', ServiceArea.fromJson);

  /// Creates an area, or updates it when [id] is given.
  Future<void> saveArea(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _client.dio.post('/admin/service-areas', data: data);
    } else {
      await _client.dio.patch('/admin/service-areas/$id', data: data);
    }
  }

  Future<void> deleteArea(String id) async {
    await _client.dio.delete('/admin/service-areas/$id');
  }

  Future<void> setPincodeActive(String areaId, String pincode, bool isActive) async {
    await _client.dio.patch(
      '/admin/service-areas/$areaId/pincodes/$pincode',
      data: {'is_active': isActive},
    );
  }

  Future<List<AreaServiceRow>> getAreaServices(String areaId) =>
      _list('/admin/service-areas/$areaId/services', AreaServiceRow.fromJson);

  Future<List<AreaServiceRow>> setAreaServices(
    String areaId,
    List<String> serviceIds,
    bool isAvailable,
  ) async {
    final response = await _client.dio.put<List<dynamic>>(
      '/admin/service-areas/$areaId/services',
      data: {'service_ids': serviceIds, 'is_available': isAvailable},
    );
    return response.data!.map((e) => AreaServiceRow.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Returns (customers notified in the app, website sign-ups to phone).
  Future<(int, int)> notifyWaitlist(String areaId) async {
    final response =
        await _client.dio.post<Map<String, dynamic>>('/admin/service-areas/$areaId/notify-waitlist');
    return (response.data!['notified'] as int, response.data!['call_needed'] as int);
  }

  Future<List<WaitlistEntry>> getWaitlist() => _list('/admin/waitlist', WaitlistEntry.fromJson);

  Future<List<ServicePartner>> getPartners() => _list('/admin/partners', ServicePartner.fromJson);

  /// Creates a partner, or updates it when [id] is given.
  Future<void> savePartner(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _client.dio.post('/admin/partners', data: data);
    } else {
      await _client.dio.patch('/admin/partners/$id', data: data);
    }
  }

  Future<List<ServicePartner>> getPartnersForBooking(String bookingId) =>
      _list('/admin/bookings/$bookingId/partners', ServicePartner.fromJson);

  Future<void> assignPartner(String bookingId, String partnerId) async {
    await _client.dio.post('/admin/bookings/$bookingId/assign', data: {'vendor_id': partnerId});
  }

  // ---------------- Offers & rewards ----------------
  Future<List<Offer>> getOffers() async {
    final response = await _client.dio.get<List<dynamic>>('/admin/coupons');
    return (response.data ?? []).map((e) => Offer.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  /// Sends every field, so clearing an optional one really removes it.
  Future<void> saveOffer({
    String? id,
    required String code,
    required bool isPercent,
    required double value,
    double? minOrder,
    double? maxDiscount,
    String description = '',
    required bool isActive,
  }) async {
    final data = {
      'code': code,
      'coupon_type': isPercent ? 'percentage' : 'fixed',
      'value': value,
      'min_order_amount': minOrder,
      'max_discount': maxDiscount,
      'description': description.isEmpty ? null : description,
      'is_active': isActive,
    };
    id == null
        ? await _client.dio.post<dynamic>('/admin/coupons', data: data)
        : await _client.dio.patch<dynamic>('/admin/coupons/$id', data: data);
  }

  Future<void> setOfferActive(String id, bool active) =>
      _client.dio.patch<dynamic>('/admin/coupons/$id', data: {'is_active': active});

  Future<void> deleteOffer(String id) => _client.dio.delete<dynamic>('/admin/coupons/$id');

  Future<void> saveRewards(List<Reward> rewards) => _client.dio.patch<dynamic>(
        '/admin/settings',
        data: {'rewards': [for (final r in rewards) r.toJson()]},
      );
}
