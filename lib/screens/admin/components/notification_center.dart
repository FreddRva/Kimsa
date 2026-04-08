import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:kimsa/providers/notification_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/data/models/notification_model.dart';

class NotificationCenter extends StatelessWidget {
  const NotificationCenter({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final notifProvider = context.watch<NotificationProvider>();
    final notifications = notifProvider.notifications;
    
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final panelBg = isDark ? const Color(0xFF0F0F0F).withOpacity(0.8) : Colors.white.withOpacity(0.9);

    return Container(
      width: 380,
      height: double.infinity,
      decoration: BoxDecoration(
        color: panelBg,
        border: Border(left: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 40,
            offset: const Offset(-10, 0),
          )
        ],
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Column(
          children: [
            _buildHeader(context, notifProvider, isDark, textColor),
            Expanded(
              child: notifications.isEmpty
                  ? _buildEmptyState(textColor)
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      itemCount: notifications.length,
                      separatorBuilder: (context, i) => Divider(
                        height: 1,
                        color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03),
                        indent: 20,
                        endIndent: 20,
                      ),
                      itemBuilder: (context, i) {
                        return _buildNotificationItem(notifications[i], isDark, textColor);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, NotificationProvider provider, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 16, 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_active_rounded, color: AppColors.green, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NOTIFICACIONES',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      'Alertas en tiempo real',
                      style: TextStyle(
                        color: textColor.withOpacity(0.3),
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: textColor.withOpacity(0.3)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => provider.markAllAsSeen(),
                icon: const Icon(Icons.done_all_rounded, size: 16),
                label: const Text('Marcar todo leido', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(foregroundColor: AppColors.green),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => provider.clearNotifications(),
                icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                label: const Text('Limpiar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(foregroundColor: AppColors.red.withOpacity(0.6)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Color textColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_rounded, size: 64, color: textColor.withOpacity(0.05)),
          const SizedBox(height: 16),
          Text(
            'Sin notificaciones recientes',
            style: TextStyle(color: textColor.withOpacity(0.2), fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationModel item, bool isDark, Color textColor) {
    return Container(
      color: item.isSeen ? Colors.transparent : AppColors.green.withOpacity(isDark ? 0.03 : 0.05),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: item.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item.icon, color: item.color, size: 20),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  color: textColor,
                  fontWeight: item.isSeen ? FontWeight.w700 : FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
            if (!item.isSeen)
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.body,
              style: TextStyle(
                color: textColor.withOpacity(0.5),
                fontSize: 12,
                fontWeight: item.isSeen ? FontWeight.normal : FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat('HH:mm  •  d MMM').format(item.timestamp),
              style: TextStyle(
                color: textColor.withOpacity(0.2),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
