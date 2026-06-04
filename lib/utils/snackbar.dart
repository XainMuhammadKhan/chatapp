import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:flutter/material.dart';
import '../utils/colors.dart';

enum SnackbarType { success, error }

void showAppSnackbar({
  required BuildContext context,
  required SnackbarType type,
  required String description,
}) {
  final theme = Theme.of(context);
  switch (type) {
    case SnackbarType.success:
      CherryToast.success(
        toastDuration: const Duration(milliseconds: 2500),
        toastPosition: Position.top,
        shadowColor: theme.shadowColor.withOpacity(0.08),
        animationType: AnimationType.fromTop,
        displayCloseButton: false,
        backgroundColor: AppColors.whatsAppLight.withAlpha(40),
        description: Text(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.whatsAppMid,
          ),
        ),
        title: Text(
          'Successful',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: AppColors.whatsAppMid,
            fontWeight: FontWeight.bold,
          ),
        ),
      ).show(context);
      break;
    case SnackbarType.error:
      CherryToast.error(
        toastDuration: const Duration(milliseconds: 2500),
        toastPosition: Position.top,
        shadowColor: theme.shadowColor.withOpacity(0.08),
        animationType: AnimationType.fromTop,
        displayCloseButton: false,
        backgroundColor: theme.colorScheme.error.withAlpha(40),
        description: Text(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
        title: Text(
          'Error',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.error,
            fontWeight: FontWeight.bold,
          ),
        ),
      ).show(context);
      break;
  }
}
