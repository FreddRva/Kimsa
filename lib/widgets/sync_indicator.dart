import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/connectivity_provider.dart';
import '../core/app_colors.dart';

class SyncIndicator extends StatelessWidget {
  final bool isDark;
  const SyncIndicator({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectivityProvider>(
      builder: (context, connectivity, _) {
        final isOnline = connectivity.isOnline;
        
        return AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isOnline 
                ? AppColors.green.withOpacity(isDark ? 0.1 : 0.05) 
                : Colors.orange.withOpacity(isDark ? 0.15 : 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isOnline 
                  ? AppColors.green.withOpacity(0.2) 
                  : Colors.orange.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPulseDot(isOnline),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isOnline ? 'SINCRONIZADO' : 'MODO OFFLINE',
                  style: TextStyle(
                    color: isOnline ? AppColors.green : Colors.orange,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                size: 14,
                color: isOnline ? AppColors.green : Colors.orange,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPulseDot(bool isOnline) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: isOnline ? AppColors.green : Colors.orange,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (isOnline ? AppColors.green : Colors.orange).withOpacity(0.4),
            blurRadius: 4,
            spreadRadius: 1,
          )
        ],
      ),
    );
  }
}
