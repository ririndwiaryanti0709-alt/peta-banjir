import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/flood_report.dart';
import '../models/flood_severity.dart';

/// Mapper DTO konversi [FloodReport] ke/dari Firestore Timestamp.
class FloodReportDto {
  const FloodReportDto._();

  static FloodReport fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return fromMap(data, idOverride: doc.id);
  }

  static FloodReport fromMap(
    Map<String, dynamic> map, {
    String? idOverride,
  }) {
    final createdAt = _parseDate(map['createdAt']) ?? DateTime.now();
    final updatedAt = _parseDate(map['updatedAt']) ?? createdAt;
    final lastConfirmedAt = _parseDate(map['lastConfirmedAt']) ?? createdAt;
    final waterLevel = (map['waterLevelCm'] as num?)?.toInt() ?? 0;

    return FloodReport(
      id: idOverride ?? (map['id'] as String? ?? ''),
      userId: map['userId'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      geohash: map['geohash'] as String? ?? '',
      waterLevelCm: waterLevel,
      severity: map['severity'] != null
          ? FloodSeverity.fromString(map['severity'] as String?)
          : FloodSeverity.fromWaterLevel(waterLevel),
      description: map['description'] as String? ?? '',
      photoUrls: (map['photoUrls'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      status: ReportStatus.fromString(map['status'] as String?),
      confirmCount: (map['confirmCount'] as num?)?.toInt() ?? 0,
      recedeCount: (map['recedeCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastConfirmedAt: lastConfirmedAt,
    );
  }

  static Map<String, dynamic> toFirestoreCreate(FloodReport report) {
    return {
      'id': report.id,
      'userId': report.userId,
      'latitude': report.latitude,
      'longitude': report.longitude,
      'geohash': report.geohash,
      'waterLevelCm': report.waterLevelCm,
      'severity': report.severity.value,
      'description': report.description,
      'photoUrls': report.photoUrls,
      'status': report.status.value,
      'confirmCount': report.confirmCount,
      'recedeCount': report.recedeCount,
      'createdAt': Timestamp.fromDate(report.createdAt.toUtc()),
      'updatedAt': Timestamp.fromDate(report.updatedAt.toUtc()),
      'lastConfirmedAt': Timestamp.fromDate(report.lastConfirmedAt.toUtc()),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }
}
