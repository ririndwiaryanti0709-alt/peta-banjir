import 'package:latlong2/latlong.dart';

/// Model immutable hasil pencarian lokasi OpenStreetMap Nominatim.
class PlaceSearchResult {
  const PlaceSearchResult({
    required this.displayName,
    required this.location,
  });

  final String displayName;
  final LatLng location;

  PlaceSearchResult copyWith({
    String? displayName,
    LatLng? location,
  }) {
    return PlaceSearchResult(
      displayName: displayName ?? this.displayName,
      location: location ?? this.location,
    );
  }

  Map<String, dynamic> toJson() => {
    'display_name': displayName,
    'lat': location.latitude,
    'lon': location.longitude,
  };

  factory PlaceSearchResult.fromJson(Map<String, dynamic> json) {
    return PlaceSearchResult(
      displayName: json['display_name']?.toString() ?? '',
      location: LatLng(
        (json['lat'] as num?)?.toDouble() ?? 0.0,
        (json['lon'] as num?)?.toDouble() ?? 0.0,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlaceSearchResult &&
        other.displayName == displayName &&
        other.location == location;
  }

  @override
  int get hashCode => Object.hash(displayName, location);
}
