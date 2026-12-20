import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';

/// Halaman error id tidak valid untuk lot-detail, lot-form, dan lot-result.
class RouteErrorScreen extends StatelessWidget {
  const RouteErrorScreen({
    super.key,
    required this.title,
    required this.message,
    required this.onBack,
    this.backLabel = 'Kembali ke Daftar Lot',
  });

  final String title;
  final String message;
  final VoidCallback onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.tepiHalaman),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppBackButton(key: const ValueKey('route-error-kembali'), onPressed: onBack),
                  const SizedBox(width: AppSpacing.sp3),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sp1),
                      child: Text(title, style: AppTextStyles.judulBesar),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sp6),
              ErrorView(error: AppException(message)),
              const SizedBox(height: AppSpacing.sp4),
              PrimaryButton(label: backLabel, onPressed: onBack),
            ],
          ),
        ),
      ),
    );
  }
}
