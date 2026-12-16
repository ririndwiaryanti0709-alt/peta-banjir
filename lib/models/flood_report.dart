import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import 'flood_severity.dart';

enum ReportStatus {
  active,
  receded;

  static ReportStatus fromString(String? value) {
    return value == 'receded' ? ReportStatus.receded : ReportStatus.active;
  }

  String get value => name;

  String get label => switch (this) {
    ReportStatus.active => 'Masih Banjir',
    ReportStatus.receded => 'Surut / Selesai',
  };
}

enum ConfirmationType {
  stillFlooded('still_flooded', 'Masih banjir'),
  receded('receded', 'Sudah surut');

  const ConfirmationType(this.value, this.label);

  final String value;
  final String label;

  static ConfirmationType fromString(String? raw) {
    return raw == 'receded'
        ? ConfirmationType.receded
        : ConfirmationType.stillFlooded;
  }
}

class ReportConfirmation {
  const ReportConfirmation({
    required this.userId,
    required this.type,
    required this.createdAt,
  });

  final String userId;
  final ConfirmationType type;
  final DateTime createdAt;

  ReportConfirmation copyWith({
    String? userId,
    ConfirmationType? type,
    DateTime? createdAt,
  }) {
    return ReportConfirmation(
      userId: userId ?? this.userId,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'type': type.value,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory ReportConfirmation.fromJson(Map<String, dynamic> json) {
    return ReportConfirmation(
      userId: json['userId'] as String? ?? '',
      type: ConfirmationType.fromString(json['type'] as String?),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportConfirmation &&
        other.userId == userId &&
        other.type == type &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(userId, type, createdAt);
}

/// Model immutable laporan banjir dengan `copyWith`, `toJson`, dan `fromJson`.
class FloodReport {
  const FloodReport({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.geohash,
    required this.waterLevelCm,
    required this.severity,
    required this.description,
    required this.photoUrls,
    required this.status,
    required this.confirmCount,
    required this.recedeCount,
    required this.createdAt,
    required this.updatedAt,
    DateTime? lastConfirmedAt,
  }) : lastConfirmedAt = lastConfirmedAt ?? createdAt;

  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final String geohash;
  final int waterLevelCm;
  final FloodSeverity severity;
  final String description;
  final List<String> photoUrls;
  final ReportStatus status;
  final int confirmCount;
  final int recedeCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime lastConfirmedAt;

  bool isExpired({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return reference.difference(lastConfirmedAt) >=
        AppConstants.reportAutoExpireDuration;
  }

  ReportStatus effectiveStatus({DateTime? now}) {
    if (status == ReportStatus.receded || isExpired(now: now)) {
      return ReportStatus.receded;
    }
    return ReportStatus.active;
  }

  bool isActiveAt({DateTime? now}) =>
      effectiveStatus(now: now) == ReportStatus.active;

  FloodReport copyWith({
    String? id,
    String? userId,
    double? latitude,
    double? longitude,
    String? geohash,
    int? waterLevelCm,
    FloodSeverity? severity,
    String? description,
    List<String>? photoUrls,
    ReportStatus? status,
    int? confirmCount,
    int? recedeCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastConfirmedAt,
  }) {
    return FloodReport(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      waterLevelCm: waterLevelCm ?? this.waterLevelCm,
      severity: severity ?? this.severity,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
      status: status ?? this.status,
      confirmCount: confirmCount ?? this.confirmCount,
      recedeCount: recedeCount ?? this.recedeCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastConfirmedAt: lastConfirmedAt ?? this.lastConfirmedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'latitude': latitude,
    'longitude': longitude,
    'geohash': geohash,
    'waterLevelCm': waterLevelCm,
    'severity': severity.value,
    'description': description,
    'photoUrls': photoUrls,
    'status': status.value,
    'confirmCount': confirmCount,
    'recedeCount': recedeCount,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'lastConfirmedAt': lastConfirmedAt.toUtc().toIso8601String(),
  };

  factory FloodReport.fromJson(Map<String, dynamic> json) {
    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now();
    final updatedAt =
        DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? createdAt;
    final lastConfirmedAt =
        DateTime.tryParse(json['lastConfirmedAt']?.toString() ?? '') ??
        createdAt;
    final waterLevel = (json['waterLevelCm'] as num?)?.toInt() ?? 0;

    return FloodReport(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      geohash: json['geohash'] as String? ?? '',
      waterLevelCm: waterLevel,
      severity: json['severity'] != null
          ? FloodSeverity.fromString(json['severity'] as String?)
          : FloodSeverity.fromWaterLevel(waterLevel),
      description: json['description'] as String? ?? '',
      photoUrls: (json['photoUrls'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      status: ReportStatus.fromString(json['status'] as String?),
      confirmCount: (json['confirmCount'] as num?)?.toInt() ?? 0,
      recedeCount: (json['recedeCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastConfirmedAt: lastConfirmedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FloodReport &&
        other.id == id &&
        other.userId == userId &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.geohash == geohash &&
        other.waterLevelCm == waterLevelCm &&
        other.severity == severity &&
        other.description == description &&
        listEquals(other.photoUrls, photoUrls) &&
        other.status == status &&
        other.confirmCount == confirmCount &&
        other.recedeCount == recedeCount &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.lastConfirmedAt == lastConfirmedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    latitude,
    longitude,
    geohash,
    waterLevelCm,
    severity,
    description,
    Object.hashAll(photoUrls),
    status,
    confirmCount,
    recedeCount,
    createdAt,
    updatedAt,
    lastConfirmedAt,
  );
}
