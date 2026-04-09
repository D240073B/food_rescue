import 'package:cloud_firestore/cloud_firestore.dart';

/// Food category enum
enum FoodCategory { cooked, raw, packaged, beverages, bakery }

/// Donor type enum
enum DonorType { individual, restaurant, canteen, market }

/// Donation status enum
enum DonationStatus { available, reserved, pickedUp, expired }

class Donation {
  final String? id;
  final String foodName;
  final String description;
  final FoodCategory category;
  final int quantity;
  final String unit;
  final String donorName;
  final DonorType donorType;
  final DateTime? expiryTime;
  final double latitude;
  final double longitude;
  final String address;
  final DonationStatus status;
  final DateTime? createdAt;

  Donation({
    this.id,
    required this.foodName,
    this.description = '',
    required this.category,
    required this.quantity,
    this.unit = 'pcs',
    required this.donorName,
    required this.donorType,
    this.expiryTime,
    required this.latitude,
    required this.longitude,
    this.address = '',
    this.status = DonationStatus.available,
    this.createdAt,
  });

  /// Convert enum to string for Firestore storage
  static String _categoryToString(FoodCategory cat) => cat.name;
  static String _donorTypeToString(DonorType type) => type.name;
  static String _statusToString(DonationStatus status) => status.name;

  /// Parse enum from string with fallback
  static FoodCategory _categoryFromString(String? val) {
    return FoodCategory.values.firstWhere(
      (e) => e.name == val,
      orElse: () => FoodCategory.cooked,
    );
  }

  static DonorType _donorTypeFromString(String? val) {
    return DonorType.values.firstWhere(
      (e) => e.name == val,
      orElse: () => DonorType.individual,
    );
  }

  static DonationStatus _statusFromString(String? val) {
    return DonationStatus.values.firstWhere(
      (e) => e.name == val,
      orElse: () => DonationStatus.available,
    );
  }

  /// Serialize to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'foodName': foodName,
      'description': description,
      'category': _categoryToString(category),
      'quantity': quantity,
      'unit': unit,
      'donorName': donorName,
      'donorType': _donorTypeToString(donorType),
      'expiryTime': expiryTime != null ? Timestamp.fromDate(expiryTime!) : null,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': _statusToString(status),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Deserialize from Firestore document
  factory Donation.fromMap(String id, Map<String, dynamic> data) {
    return Donation(
      id: id,
      foodName: data['foodName'] ?? data['name'] ?? '',
      description: data['description'] ?? '',
      category: _categoryFromString(data['category']),
      quantity: data['quantity'] ?? 0,
      unit: data['unit'] ?? 'pcs',
      donorName: data['donorName'] ?? 'Anonymous',
      donorType: _donorTypeFromString(data['donorType']),
      expiryTime: data['expiryTime'] != null
          ? (data['expiryTime'] as Timestamp).toDate()
          : null,
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      address: data['address'] ?? '',
      status: _statusFromString(data['status']),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}
