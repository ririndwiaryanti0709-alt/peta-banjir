import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_failure.dart';
import '../models/flood_report.dart';
import '../repositories/flood_report_repository.dart';
import 'auth_viewmodel.dart';

/// ViewModel riwayat laporan milik pengguna aktif: stream, edit, toggle surut, & hapus.
class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({
    required FloodReportRepository reportRepository,
    required AuthViewModel authViewModel,
  })  : _reportRepository = reportRepository,
        _authViewModel = authViewModel {
    _authViewModel.addListener(_onAuthChanged);
    _bindToUser(_authViewModel.user?.uid);
  }

  final FloodReportRepository _reportRepository;
  final AuthViewModel _authViewModel;

  StreamSubscription<List<FloodReport>>? _sub;
  String? _boundUid;
  List<FloodReport> _reports = const [];
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;
  bool _disposed = false;

  List<FloodReport> get reports => _reports;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;

  void _onAuthChanged() {
    if (_disposed) return;
    final nextUid = _authViewModel.user?.uid;
    if (nextUid != _boundUid) {
      _bindToUser(nextUid);
    }
  }

  void _bindToUser(String? uid) {
    _boundUid = uid;
    unawaited(_sub?.cancel());
    _sub = null;

    if (uid == null) {
      _reports = const [];
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _sub = _reportRepository.watchUserReports(uid).listen(
      (items) {
        if (_disposed) return;
        _reports = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object err) {
        if (_disposed) return;
        _isLoading = false;
        _errorMessage = mapToAppFailure(err).message;
        notifyListeners();
      },
    );
  }

  void refresh() {
    _bindToUser(_authViewModel.user?.uid);
  }

  Future<bool> toggleStatus(FloodReport report) async {
    final nextStatus = report.effectiveStatus() == ReportStatus.active
        ? ReportStatus.receded
        : ReportStatus.active;
    return _runAction(
      () => _reportRepository.updateReportStatus(
        reportId: report.id,
        status: nextStatus,
      ),
    );
  }

  Future<bool> updateDetails({
    required String reportId,
    required int waterLevelCm,
    required String description,
  }) {
    return _runAction(
      () => _reportRepository.updateReportDetails(
        reportId: reportId,
        waterLevelCm: waterLevelCm,
        description: description,
      ),
    );
  }

  Future<bool> deleteReport(String reportId) {
    return _runAction(
      () => _reportRepository.deleteReport(reportId: reportId),
    );
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    _isUpdating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      if (_disposed) return false;
      _isUpdating = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (_disposed) return false;
      _isUpdating = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authViewModel.removeListener(_onAuthChanged);
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
