import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  /// Get the current device position after handling permissions.
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    // Check / request permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
        'Location permissions are permanently denied, we cannot request permissions.',
      );
    }

    // Get the current position
    return await Geolocator.getCurrentPosition();
  }

  /// Convert latitude/longitude into a human-readable address.
  Future<String> getAddressFromCoordinates(Position position) async {
    // Geocoding package does not support web
    if (kIsWeb) {
      return "Latitude: ${position.latitude}, Longitude: ${position.longitude}";
    }

    List<Placemark> placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks[0];
      return "${place.name}, ${place.locality}, ${place.country}";
    }

    return "Unknown location";
  }

  /// Calculate distance between two coordinates in kilometres.
  /// Uses Geolocator's distanceBetween (Haversine formula).
  double calculateDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final distanceInMetres = Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
    return distanceInMetres / 1000.0;
  }
}
