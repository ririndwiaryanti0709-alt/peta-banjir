import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/app_skeleton.dart';
import '../../core/widgets/app_state_view.dart';
import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import '../../models/report_filter.dart';
import '../../viewmodels/report_list_viewmodel.dart';
import '../map/map_filter_sheet.dart';
import '../map/report_detail_bottom_sheet.dart';
import '../widgets/report_list_card.dart';
import 'report_list_widgets.dart';

/// Halaman daftar laporan banjir dengan pagination (infinite scroll), pencarian,
/// pull-to-refresh, dan urut Terbaru/Terdekat.
class ReportListView extends StatefulWidget {
  const ReportListView({super.key});

  @override
  State<ReportListView> createState() => _ReportListViewState();
}

class _ReportListViewState extends State<ReportListView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReportListViewModel>().initialize();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 180) {
      context.read<ReportListViewModel>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportListViewModel>();
    final reports = vm.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Laporan Banjir'),
        actions: [
          IconButton(
            tooltip: 'Filter laporan',
            onPressed: () => MapFilterSheet.show(context, forList: true),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: vm.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Cari jalan atau kata kunci laporan...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                suffixIcon: vm.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Bersihkan',
                        onPressed: () {
                          _searchController.clear();
                          vm.setSearchQuery('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<ReportSortOrder>(
              segments: ReportSortOrder.values
                  .map(
                    (order) => ButtonSegment<ReportSortOrder>(
                      value: order,
                      label: Text(order.label),
                      icon: Icon(
                        order == ReportSortOrder.newest
                            ? Icons.schedule_rounded
                            : Icons.near_me_rounded,
                      ),
                    ),
                  )
                  .toList(),
              selected: {vm.filter.sortOrder},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  vm.setSortOrder(set.first);
                }
              },
            ),
          ),
          Expanded(child: _buildBody(context, vm, reports)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'list_report_fab',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onPressed: () => context.push('/report'),
        backgroundColor: Theme.of(context).colorScheme.error,
        foregroundColor: Theme.of(context).colorScheme.onError,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text(
          'Lapor Banjir',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ReportListViewModel vm,
    List<FloodReport> reports,
  ) {
    if (vm.isLoading && reports.isEmpty) {
      return const ReportListSkeleton();
    }

    if (vm.errorMessage != null && reports.isEmpty) {
      return AppErrorState(
        message: vm.errorMessage!,
        onRetry: vm.loadInitial,
      );
    }

    if (reports.isEmpty) {
      final hasQuery = vm.searchQuery.trim().isNotEmpty;
      return AppEmptyState(
        icon: Icons.water_drop_outlined,
        title: hasQuery
            ? 'Tidak Ada Laporan Cocok'
            : 'Belum Ada Laporan Sesuai Filter',
        message: hasQuery
            ? 'Coba kata kunci wilayah lain atau bersihkan pencarian.'
            : 'Tidak ada titik banjir pada rentang waktu atau keparahan yang dipilih.',
        actionLabel: hasQuery ? 'Bersihkan Pencarian' : 'Reset Filter',
        onAction: () {
          if (hasQuery) {
            _searchController.clear();
            vm.setSearchQuery('');
          } else {
            vm.setFilter(const ReportFilter());
          }
        },
      );
    }

    final activeCount = reports.where((r) => r.isActiveAt()).length;
    final heavyCount = reports
        .where((r) => r.isActiveAt() && r.severity == FloodSeverity.heavy)
        .length;

    return RefreshIndicator(
      onRefresh: vm.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: reports.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                if (vm.isOfflineCache) const OfflineCacheListBanner(),
                ReportListSummaryBanner(
                  total: reports.length,
                  activeCount: activeCount,
                  heavyCount: heavyCount,
                ),
              ],
            );
          }
          if (index == reports.length + 1) {
            return ReportPaginationFooter(
              hasMore: vm.hasMore,
              isLoadingMore: vm.isLoadingMore,
              onLoadMore: vm.loadMore,
            );
          }

          final report = reports[index - 1];
          return ReportListCard(
            report: report,
            distanceMeters: vm.distanceMetersTo(report),
            onTap: () => ReportDetailBottomSheet.show(context, report),
          );
        },
      ),
    );
  }
}
