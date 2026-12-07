import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/attendance_recap_model.dart';

class AttendanceRecapStudentTile extends StatelessWidget {
  final AttendanceRecapStudent student;
  final VoidCallback onTap;

  const AttendanceRecapStudentTile({
    super.key,
    required this.student,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (student.status) {
      'hadir' || 'terlambat' => AppColors.success,
      'izin' || 'sakit' => AppColors.warning,
      _ => AppColors.error,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Text(
                student.initials,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (student.nisn != null && student.nisn!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'NISN: ${student.nisn}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (student.nilaiPresensi != null ||
                      student.nilaiKuis != null ||
                      student.nilaiHarianFinal != null ||
                      student.statusBintang ||
                      student.hasAssessmentNote) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (student.statusBintang)
                          _Badge(
                            label: '⭐ Bintang',
                            backgroundColor: const Color(0xFFFEF3C7),
                            textColor: const Color(0xFFB45309),
                          ),
                        if (student.nilaiPresensi != null)
                          _Badge(
                            label:
                                'Manual: ${formatAttendanceScore(student.nilaiPresensi)}',
                            backgroundColor: AppColors.primaryLight,
                            textColor: AppColors.primary,
                          ),
                        if (student.nilaiKuis != null)
                          _Badge(
                            label:
                                'Quiz: ${formatAttendanceScore(student.nilaiKuis)}',
                            backgroundColor: const Color(0xFFE0F2FE),
                            textColor: const Color(0xFF0369A1),
                          ),
                        if (student.nilaiHarianFinal != null)
                          _Badge(
                            label:
                                'Akhir: ${formatAttendanceScore(student.nilaiHarianFinal)}',
                            backgroundColor: const Color(0xFFDCFCE7),
                            textColor: const Color(0xFF15803D),
                          ),
                        if (student.hasAssessmentNote)
                          Text(
                            student.catatanPenilaian!.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              student.statusLabel,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.edit_outlined,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _Badge({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
