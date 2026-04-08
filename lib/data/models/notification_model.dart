import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String type;
  bool isSeen;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.isSeen = false,
    required this.createdAt,
  });

  factory NotificationModel.fromRemoteMessage(
      String id, String title, String body, String type) {
    return NotificationModel(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
    );
  }

  factory NotificationModel.fromMap(Map<String, dynamic> data, String documentId) {
    return NotificationModel(
      id: documentId,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: data['type'] ?? '',
      isSeen: data['isSeen'] ?? false,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // UI Helpers needed by NotificationCenter
  DateTime get timestamp => createdAt;

  Color get color {
    switch (type) {
      case 'new_order':
        return Colors.green;
      case 'order_cancelled':
        return Colors.red;
      case 'order_paid':
        return Colors.purple;
      default:
        return Colors.blueGrey;
    }
  }

  IconData get icon {
    switch (type) {
      case 'new_order':
        return Icons.restaurant_menu_rounded;
      case 'order_cancelled':
        return Icons.cancel_rounded;
      case 'order_paid':
        return Icons.payment_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'type': type,
      'isSeen': isSeen,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
