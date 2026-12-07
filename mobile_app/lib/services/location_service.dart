import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class LocationResult {
  final LatLng coordinates;
  final String address;

  const LocationResult({required this.coordinates, required this.address});
}

class LocationService {
  /// Default fallback: Bengaluru center if GPS permission is denied
  static const LatLng defaultCenter = LatLng(12.9716, 77.5946);

  Future<LatLng> getCurrentLatLng() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return defaultCenter;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return defaultCenter;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      return defaultCenter;
    }
  }

  /// Free OpenStreetMap Nominatim reverse geocoding (zero cost, no API key)
  Future<String> reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=jsonv2&lat=${point.latitude}&lon=${point.longitude}',
      );
      final res = await http.get(
        uri,
        headers: {'User-Agent': AppConfig.osmUserAgent},
      ).timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final display = data['display_name'] as String?;
        if (display != null && display.trim().isNotEmpty) {
          return display.trim();
        }
      }
    } catch (_) {}
    return 'Lat ${point.latitude.toStringAsFixed(5)}, Lng ${point.longitude.toStringAsFixed(5)}';
  }

  /// Free OpenStreetMap Nominatim place search
  Future<List<LocationResult>> searchAddress(String query) async {
    if (query.trim().length < 3) return [];
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?format=jsonv2&limit=5&q=${Uri.encodeQueryComponent(query.trim())}',
      );
      final res = await http.get(
        uri,
        headers: {'User-Agent': AppConfig.osmUserAgent},
      ).timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        return list.map((item) {
          final map = item as Map<String, dynamic>;
          final lat = double.tryParse('${map['lat']}') ?? defaultCenter.latitude;
          final lon = double.tryParse('${map['lon']}') ?? defaultCenter.longitude;
          return LocationResult(
            coordinates: LatLng(lat, lon),
            address: (map['display_name'] as String?) ?? query,
          );
        }).toList();
      }
    } catch (_) {}
    return [];
  }
}
