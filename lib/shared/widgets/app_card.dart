import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Dekorasi kartu bergaya "3D" yang dipakai di seluruh aplikasi.
BoxDecoration appCardDecoration() {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: AppColors.border, width: 1.5),
    boxShadow: const [
      BoxShadow(color: AppColors.border, offset: Offset(0, 3), blurRadius: 0),
    ],
  );
}

/// Kotak pesan galat + tombol coba lagi.
class InlineErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const InlineErrorBox({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: AppColors.error,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }
}
