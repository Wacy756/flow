import 'package:flutter/material.dart';

enum AlertSeverity { critical, warning, info }

class AlertItem {
  final String id;           // stable unique key used for dismissal
  final AlertSeverity severity;
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AlertItem({
    required this.id,
    required this.severity,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });
}
