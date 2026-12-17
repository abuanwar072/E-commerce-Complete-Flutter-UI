import 'package:flutter/material.dart';

class AppFeedback {
  AppFeedback._();

  static void success(BuildContext context, String message) {
    _show(
        context, message, const Color(0xFF16834A), Icons.check_circle_rounded);
  }

  static void error(BuildContext context, String message) {
    _show(context, message, const Color(0xFFB42332), Icons.error_rounded);
  }

  static void _show(
    BuildContext context,
    String message,
    Color color,
    IconData icon,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: color,
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
