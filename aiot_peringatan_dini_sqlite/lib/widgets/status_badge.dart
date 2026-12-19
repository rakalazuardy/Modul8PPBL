
import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    Color warna;
    IconData ikon;

    switch (status) {
      case 'Siaga':
        warna = Colors.red;
        ikon = Icons.warning_rounded;
        break;
      case 'Waspada':
        warna = Colors.orange.shade800;
        ikon = Icons.error_outline_rounded;
        break;
      default:
        warna = Colors.green.shade700;
        ikon = Icons.check_circle_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: warna),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: warna, size: 18),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              color: warna,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
