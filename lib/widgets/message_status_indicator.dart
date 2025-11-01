import 'package:flutter/material.dart';
import '../models/message_model.dart';

class MessageStatusIndicator extends StatelessWidget {
  final MessageDeliveryStatus status;
  final bool isOwnMessage;
  final int? deliveredCount;
  final int? readCount;
  final int totalRecipients;

  const MessageStatusIndicator({
    super.key,
    required this.status,
    required this.isOwnMessage,
    this.deliveredCount,
    this.readCount,
    this.totalRecipients = 1,
  });

  @override
  Widget build(BuildContext context) {
    if (!isOwnMessage) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStatusIcon(),
        if (deliveredCount != null || readCount != null) ...[
          const SizedBox(width: 4),
          _buildCounts(),
        ],
      ],
    );
  }

  Widget _buildStatusIcon() {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return const Icon(Icons.access_time, size: 16, color: Colors.grey);
      case MessageDeliveryStatus.sent:
        return const Icon(Icons.check, size: 16, color: Colors.grey);
      case MessageDeliveryStatus.delivered:
        return const Icon(Icons.done_all, size: 16, color: Colors.blue);
      case MessageDeliveryStatus.read:
        return const Icon(Icons.done_all, size: 16, color: Colors.green);
      case MessageDeliveryStatus.failed:
        return const Icon(Icons.error, size: 16, color: Colors.red);
    }
  }

  Widget _buildCounts() {
    if (readCount != null && readCount! > 0) {
      return Text(
        '$readCount/$totalRecipients',
        style: const TextStyle(fontSize: 12, color: Colors.green),
      );
    } else if (deliveredCount != null && deliveredCount! > 0) {
      return Text(
        '$deliveredCount/$totalRecipients',
        style: const TextStyle(fontSize: 12, color: Colors.blue),
      );
    }
    return const SizedBox.shrink();
  }
}
