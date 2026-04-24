import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.warningColor.withOpacity(0.2),
            AppTheme.accentColor.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.warningColor.withOpacity(0.4),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.science_rounded,
            color: AppTheme.warningColor,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '🎭 Demo Mode — Sample data is displayed',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.warningColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
