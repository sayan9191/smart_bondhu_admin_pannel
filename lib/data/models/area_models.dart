class AreaPincode {
  const AreaPincode({required this.pincode, required this.isActive});

  final String pincode;
  final bool isActive;

  factory AreaPincode.fromJson(Map<String, dynamic> json) =>
      AreaPincode(pincode: json['pincode'] as String, isActive: json['is_active'] as bool);
}

class ServiceArea {
  const ServiceArea({
    required this.id,
    required this.name,
    required this.city,
    required this.district,
    required this.state,
    required this.isActive,
    required this.pincodes,
    required this.partnerCount,
    required this.waitingCount,
  });

  final String id;
  final String name;
  final String city;
  final String district;
  final String state;
  final bool isActive;
  final List<AreaPincode> pincodes;
  final int partnerCount;
  final int waitingCount;

  factory ServiceArea.fromJson(Map<String, dynamic> json) => ServiceArea(
        id: json['id'] as String,
        name: json['name'] as String,
        city: json['city'] as String,
        district: json['district'] as String,
        state: json['state'] as String,
        isActive: json['is_active'] as bool,
        pincodes: (json['pincodes'] as List<dynamic>)
            .map((e) => AreaPincode.fromJson(e as Map<String, dynamic>))
            .toList(),
        partnerCount: json['partner_count'] as int? ?? 0,
        waitingCount: json['waiting_count'] as int? ?? 0,
      );
}

class AreaServiceRow {
  const AreaServiceRow({
    required this.serviceId,
    required this.serviceName,
    required this.categoryName,
    required this.isAvailable,
    required this.partnerCount,
  });

  final String serviceId;
  final String serviceName;
  final String categoryName;
  final bool isAvailable;
  final int partnerCount;

  factory AreaServiceRow.fromJson(Map<String, dynamic> json) => AreaServiceRow(
        serviceId: json['service_id'] as String,
        serviceName: json['service_name'] as String,
        categoryName: json['category_name'] as String,
        isAvailable: json['is_available'] as bool,
        partnerCount: json['partner_count'] as int,
      );
}

class ServicePartner {
  const ServicePartner({
    required this.id,
    required this.name,
    required this.phone,
    required this.status,
    required this.isAvailable,
    required this.serviceIds,
    required this.areaIds,
  });

  final String id;
  final String name;
  final String? phone;
  final String status;
  final bool isAvailable;
  final List<String> serviceIds;
  final List<String> areaIds;

  factory ServicePartner.fromJson(Map<String, dynamic> json) => ServicePartner(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String?,
        status: json['status'] as String,
        isAvailable: json['is_available'] as bool,
        serviceIds: (json['service_ids'] as List<dynamic>).cast<String>(),
        areaIds: (json['area_ids'] as List<dynamic>).cast<String>(),
      );
}

class WaitlistEntry {
  const WaitlistEntry({
    required this.name,
    required this.phone,
    required this.pincode,
    required this.city,
    required this.serviceName,
    required this.hasAppAccount,
    required this.notified,
    required this.createdAt,
  });

  final String? name;
  final String? phone;
  final String pincode;
  final String? city;
  final String? serviceName;
  final bool hasAppAccount;
  final bool notified;
  final DateTime createdAt;

  factory WaitlistEntry.fromJson(Map<String, dynamic> json) => WaitlistEntry(
        name: json['name'] as String?,
        phone: json['phone'] as String?,
        pincode: json['pincode'] as String,
        city: json['city'] as String?,
        serviceName: json['service_name'] as String?,
        hasAppAccount: json['has_app_account'] as bool,
        notified: json['notified_at'] != null,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}
