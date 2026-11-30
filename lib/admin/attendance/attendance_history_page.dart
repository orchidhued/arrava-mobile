import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/attendance_history_model.dart';
import '../../services/attendance_service.dart';
import '../../shared/utils/id_date_format.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/status_badge.dart';

/// Riwayat sesi presensi siswa. Default: minggu ini (Senin sampai kemarin);
/// bisa diperluas ke 30 hari terakhir dan difilter per hari (Senin-Minggu).
class AttendanceHistoryPage extends StatefulWidget {
  const AttendanceHistoryPage({super.key});

  @override
  State<AttendanceHistoryPage> createState() => _AttendanceHistoryPageState();
}

class _AttendanceHistoryPageState extends State<AttendanceHistoryPage> {
  bool _isLoading = true;
  String? _error;
  AttendanceHistory? _history;
  String _range = 'minggu';
  int? _weekday;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final history = await AttendanceService.fetchHistory(
        range: _range,
        weekday: _weekday,
      );
      if (!mounted) return;
      setState(() {
        _history = history;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _setRange(String range) {
    if (_range == range) return;
    setState(() => _range = range);
    _load();
  }

  void _setWeekday(int? weekday) {
    if (_weekday == weekday) return;
    setState(() => _weekday = weekday);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Presensi'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text(
              'Sesi presensi siswa pada rentang dan hari yang dipilih.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Minggu ini'),
                  selected: _range == 'minggu',
                  onSelected: (_) => _setRange('minggu'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('1 bulan'),
                  selected: _range == 'bulan',
                  onSelected: (_) => _setRange('bulan'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Semua'),
                    selected: _weekday == null,
                    onSelected: (_) => _setWeekday(null),
                  ),
                  for (var day = 1; day <= 7; day++) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(dayNameId(day)),
                      selected: _weekday == day,
                      onSelected: (_) => _setWeekday(day),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._buildContent(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent() {
    if (_isLoading && _history == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(36),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [InlineErrorBox(message: _error!, onRetry: _load)];
    }

    final history = _history;
    if (history == null || history.isEmpty) {
      final dayText = _weekday == null
          ? ''
          : ' pada hari ${dayNameId(_weekday!)}';
      final rangeText = _range == 'bulan'
          ? 'dalam 30 hari terakhir'
          : 'minggu ini';
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Tidak ada riwayat$dayText $rangeText.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ];
    }

    return [
      for (final day in history.days.where((d) => d.sessions.isNotEmpty)) ...[
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(
            day.label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        for (final session in day.sessions) _buildSessionCard(session),
      ],
    ];
  }

  Widget _buildSessionCard(HistorySession session) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: appCardDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.className,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${session.title} • ${session.attendanceCount} tercatat',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(
              label: session.statusLabel,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
