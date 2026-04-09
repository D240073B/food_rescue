import 'package:cloud_firestore/cloud_firestore.dart';

class FoodBank {
  final String? id;
  final String name;
  final String address;
  final String description;
  final double latitude;
  final double longitude;
  final String operatingHours;
  final String contactNumber;
  final List<String> acceptedCategories;
  final bool isActive;
  final DateTime? createdAt;

  FoodBank({
    this.id,
    required this.name,
    required this.address,
    this.description = '',
    required this.latitude,
    required this.longitude,
    this.operatingHours = '',
    this.contactNumber = '',
    this.acceptedCategories = const [],
    this.isActive = true,
    this.createdAt,
  });

  /// Serialize to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'operatingHours': operatingHours,
      'contactNumber': contactNumber,
      'acceptedCategories': acceptedCategories,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Deserialize from Firestore document
  factory FoodBank.fromMap(String id, Map<String, dynamic> data) {
    return FoodBank(
      id: id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      description: data['description'] ?? '',
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      operatingHours: data['operatingHours'] ?? '',
      contactNumber: data['contactNumber'] ?? '',
      acceptedCategories: List<String>.from(data['acceptedCategories'] ?? []),
      isActive: data['isActive'] ?? true,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}
