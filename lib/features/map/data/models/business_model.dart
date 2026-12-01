import 'package:ournego/features/map/domain/entities/business.dart';
import 'package:ournego/features/map/domain/entities/business_hours.dart';
import 'package:ournego/features/map/domain/entities/business_type.dart';

class BusinessModel extends Business {
  BusinessModel({
    required super.id,
    required super.name,
    required super.description,
    required super.ownerId,
    required super.address,
    required super.phoneNumber,
    required super.latitude,
    required super.longitude,
    required super.type,
    required super.images,
    required super.visitCount,
    required super.hours,
    super.publishedAt,
    super.verifiedAt,
  });

  factory BusinessModel.fromSupabase(
    Map<String, dynamic> data, {
    required int visitCount,
    required List<BusinessHours> hours,
  }) {
    final rawImagesList = (data['images'] as List<dynamic>? ?? const []);
    final List<String> images = rawImagesList.map((rawImage) {
      final image = rawImage as String;
      return image;
    }).toList();

    final BusinessType type =
        (data['type'] >= 0 && data['type'] < BusinessType.values.length)
        ? BusinessType.values[data['type']]
        : BusinessType.unknown;

    return BusinessModel(
      id: data['business_id'],
      name: data['name'],
      description: data['description'],
      ownerId: data['owner_id'],
      address: data['address'],
      phoneNumber: data['phone_number'],
      latitude: data['latitude'],
      longitude: data['longitude'],
      type: type,
      images: images,
      visitCount: visitCount,
      hours: hours,
      publishedAt: _date(data['published_at']),
      verifiedAt: _date(data['verified_at']),
    );
  }

  static DateTime? _date(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
}
