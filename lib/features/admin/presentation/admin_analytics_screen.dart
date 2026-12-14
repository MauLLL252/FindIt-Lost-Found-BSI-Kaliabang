import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../reports/domain/report_model.dart';
import 'admin_providers.dart';

/// Portal Analitik & Rekapitulasi Laporan Bulanan/Tahunan khusus Admin.
/// Desain administratif dengan filter Tahun & Bulan, KPI, grafik batang 12 bulan,
/// tabel rekap bulanan, dan daftar rincian kasus resmi.
class AdminAnalyticsScreen extends ConsumerStatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  ConsumerState<AdminAnalyticsScreen> createState() =>
      _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends ConsumerState<AdminAnalyticsScreen> {
  int _selectedYear = DateTime.now().year; // 0 = Semua Tahun
  int _selectedMonth = 0; // 0 = Semua Bulan, 1..12 = Jan..Des
  String _selectedType = 'all'; // 'all' | 'lost' | 'found'

  static const List<String> _monthNames = [
    'Semua Bulan (Tahunan)',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(adminAnalyticsReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap & Statistik Kasus'),
        actions: [
          IconButton(
            tooltip: 'Segarkan Data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(adminAnalyticsReportsProvider),
          ),
        ],
      ),
      body: SafeArea(
        child: analyticsAsync.when(
          loading: () => const LoadingView(
            message: 'Menghitung statistik laporan kampus...',
          ),
          error: (e, _) => ErrorView(
            message: 'Gagal memuat data analitik: $e',
            onRetry: () => ref.invalidate(adminAnalyticsReportsProvider),
          ),
          data: (allReports) {
            // Daftar tahun tersedia
            final yearsSet = <int>{DateTime.now().year};
            for (final r in allReports) {
              yearsSet.add((r.createdAt ?? r.incidentAt).toLocal().year);
            }
            final availableYears = yearsSet.toList()..sort((a, b) => b.compareTo(a));

            if (_selectedYear != 0 && !availableYears.contains(_selectedYear)) {
              _selectedYear = availableYears.first;
            }

            // Filter berdasarkan Tahun & Tipe (untuk grafik tahunan 12 bulan)
            final yearTypeReports = allReports.where((r) {
              final dt = (r.createdAt ?? r.incidentAt).toLocal();
              final matchYear = _selectedYear == 0 || dt.year == _selectedYear;
              final matchType =
                  _selectedType == 'all' || r.reportType == _selectedType;
              return matchYear && matchType;
            }).toList();

            // Filter akhir termasuk Bulan
            final periodReports = yearTypeReports.where((r) {
              if (_selectedMonth == 0) return true;
              final dt = (r.createdAt ?? r.incidentAt).toLocal();
              return dt.month == _selectedMonth;
            }).toList();

            // Hitung KPI periode terpilih
            final totalCount = periodReports.length;
            final lostCount =
                periodReports.where((r) => r.reportType == 'lost').length;
            final foundCount =
                periodReports.where((r) => r.reportType == 'found').length;
            final completedCount =
                periodReports.where((r) => r.status == 'completed').length;
            final matchedCount =
                periodReports.where((r) => r.status == 'matched').length;
            final unresolvedCount = periodReports
                .where((r) => r.status == 'active' || r.status == 'closed')
                .length;
            final resolveRate = totalCount == 0
                ? 0
                : (((completedCount + matchedCount) / totalCount) * 100)
                    .round();

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(adminAnalyticsReportsProvider);
                await ref.read(adminAnalyticsReportsProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header Resmi Administratif
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LAPORAN STATISTIK KAMPUS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          AppConstants.campusName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Periode: ${_selectedMonth == 0 ? 'Semua Bulan' : _monthNames[_selectedMonth]} ${_selectedYear == 0 ? 'Semua Tahun' : _selectedYear}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Panel Filter Tahun, Bulan, & Tipe
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Filter Periode Laporan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedYear,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Tahun',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: 0,
                                    child: Text('Semua', style: TextStyle(fontSize: 13)),
                                  ),
                                  ...availableYears.map(
                                    (y) => DropdownMenuItem(
                                      value: y,
                                      child: Text('$y', style: const TextStyle(fontSize: 13)),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedYear = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedMonth,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Bulan',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: List.generate(_monthNames.length, (i) {
                                  return DropdownMenuItem(
                                    value: i,
                                    child: Text(
                                      _monthNames[i],
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  );
                                }),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedMonth = val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _TypeSegment(
                              label: 'Semua',
                              selected: _selectedType == 'all',
                              onTap: () => setState(() => _selectedType = 'all'),
                            ),
                            const SizedBox(width: 6),
                            _TypeSegment(
                              label: 'Hilang (Lost)',
                              selected: _selectedType == 'lost',
                              onTap: () => setState(() => _selectedType = 'lost'),
                            ),
                            const SizedBox(width: 6),
                            _TypeSegment(
                              label: 'Temuan (Found)',
                              selected: _selectedType == 'found',
                              onTap: () => setState(() => _selectedType = 'found'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6 KPI Grid
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.15,
                    children: [
                      _KpiTile(
                        label: 'Total Kasus',
                        value: '$totalCount',
                        color: AppColors.primaryDark,
                      ),
                      _KpiTile(
                        label: 'Kehilangan',
                        value: '$lostCount',
                        color: AppColors.error,
                      ),
                      _KpiTile(
                        label: 'Penemuan',
                        value: '$foundCount',
                        color: AppColors.success,
                      ),
                      _KpiTile(
                        label: 'Selesai Kembali',
                        value: '$completedCount',
                        color: const Color(0xFF0F766E),
                      ),
                      _KpiTile(
                        label: 'Blm Ditemukan',
                        value: '$unresolvedCount',
                        color: AppColors.warning,
                      ),
                      _KpiTile(
                        label: 'Rasio Selesai',
                        value: '$resolveRate%',
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Grafik Batang Bulanan (12 Bulan untuk Tahun Terpilih)
                  _MonthlyBarChartCard(
                    yearTypeReports: yearTypeReports,
                    selectedMonth: _selectedMonth,
                    shortMonths: _shortMonths,
                    onSelectMonth: (month) {
                      setState(() {
                        _selectedMonth = _selectedMonth == month ? 0 : month;
                      });
                    },
                  ),
                  const SizedBox(height: 18),

                  // Tabel Rekapitulasi Per Bulan
                  _MonthlySummaryTable(
                    yearTypeReports: yearTypeReports,
                    monthNames: _monthNames,
                    selectedMonth: _selectedMonth,
                    onSelectMonth: (month) {
                      setState(() {
                        _selectedMonth = _selectedMonth == month ? 0 : month;
                      });
                    },
                  ),
                  const SizedBox(height: 18),

                  // Daftar Rincian Kasus Periode Terpilih
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Daftar Kasus Periode (${periodReports.length})',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (_selectedMonth != 0)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _selectedMonth = 0),
                                child: const Text('Reset Bulan'),
                              ),
                          ],
                        ),
                        const Divider(height: 16),
                        if (periodReports.isEmpty)
                          const EmptyState(
                            icon: Icons.analytics_outlined,
                            title: 'Tidak Ada Data pada Periode Ini',
                            description:
                                'Pilih tahun atau bulan lain untuk melihat rincian laporan.',
                          )
                        else
                          ...periodReports.map(
                            (r) => _AdminCaseTableRow(
                              report: r,
                              onTap: () => context.push('/admin/reports/${r.id}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TypeSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBarChartCard extends StatelessWidget {
  final List<ReportModel> yearTypeReports;
  final int selectedMonth;
  final List<String> shortMonths;
  final ValueChanged<int> onSelectMonth;

  const _MonthlyBarChartCard({
    required this.yearTypeReports,
    required this.selectedMonth,
    required this.shortMonths,
    required this.onSelectMonth,
  });

  @override
  Widget build(BuildContext context) {
    final List<int> totals = List.filled(12, 0);
    final List<int> completed = List.filled(12, 0);

    for (final r in yearTypeReports) {
      final m = (r.createdAt ?? r.incidentAt).toLocal().month;
      totals[m - 1]++;
      if (r.status == 'completed' || r.status == 'matched') {
        completed[m - 1]++;
      }
    }

    final maxTotal = math.max(totals.reduce(math.max), 1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Grafik Rekapitulasi Bulanan (12 Bulan)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Row(
            children: [
              _LegendDot(color: AppColors.primary, label: 'Total Kasus'),
              SizedBox(width: 12),
              _LegendDot(color: AppColors.success, label: 'Selesai/Ditemukan'),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(12, (idx) {
                final monthNum = idx + 1;
                final total = totals[idx];
                final done = completed[idx];
                final isSelected = selectedMonth == monthNum;

                final totalH = total == 0 ? 4.0 : (total / maxTotal) * 86.0 + 8;
                final doneH = done == 0 ? 0.0 : (done / maxTotal) * 86.0 + 6;

                return Expanded(
                  child: GestureDetector(
                    onTap: () => onSelectMonth(monthNum),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.infoContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (total > 0)
                            Text(
                              '$total',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 12,
                                height: totalH,
                                decoration: BoxDecoration(
                                  color: total == 0
                                      ? AppColors.surfaceContainer
                                      : AppColors.primary.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              if (doneH > 0)
                                Container(
                                  width: 12,
                                  height: math.min(doneH, totalH),
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            shortMonths[idx],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight:
                                  isSelected ? FontWeight.w800 : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _MonthlySummaryTable extends StatelessWidget {
  final List<ReportModel> yearTypeReports;
  final List<String> monthNames;
  final int selectedMonth;
  final ValueChanged<int> onSelectMonth;

  const _MonthlySummaryTable({
    required this.yearTypeReports,
    required this.monthNames,
    required this.selectedMonth,
    required this.onSelectMonth,
  });

  @override
  Widget build(BuildContext context) {
    final activeMonths = <int>[];
    for (int m = 1; m <= 12; m++) {
      final hasData = yearTypeReports
          .any((r) => (r.createdAt ?? r.incidentAt).toLocal().month == m);
      if (hasData) activeMonths.add(m);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tabel Rekapitulasi per Bulan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Bulan',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Hilang',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Temu',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Selesai',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Blm',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          if (activeMonths.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada laporan pada tahun terpilih.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...activeMonths.map((m) {
              final rows = yearTypeReports.where(
                (r) => (r.createdAt ?? r.incidentAt).toLocal().month == m,
              );
              final lost = rows.where((r) => r.isLost).length;
              final found = rows.where((r) => r.isFound).length;
              final done = rows.where((r) => r.status == 'completed').length;
              final open = rows
                  .where((r) => r.status == 'active' || r.status == 'closed')
                  .length;
              final isSel = selectedMonth == m;

              return InkWell(
                onTap: () => onSelectMonth(m),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.infoContainer : null,
                    border: const Border(
                      bottom: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          monthNames[m],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSel ? FontWeight.w700 : FontWeight.w500,
                            color: isSel
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '$lost',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '$found',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '$done',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0F766E),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '$open',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AdminCaseTableRow extends StatelessWidget {
  final ReportModel report;
  final VoidCallback onTap;

  const _AdminCaseTableRow({
    required this.report,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dt = (report.createdAt ?? report.incidentAt).toLocal();
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.border, width: 0.6),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 36,
              decoration: BoxDecoration(
                color: report.isLost ? AppColors.error : AppColors.success,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.reportCode} • ${report.itemName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${report.isLost ? 'Hilang' : 'Temuan'} • ${report.statusDisplay} • ${DateFormatter.formatDateOnly(dt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
