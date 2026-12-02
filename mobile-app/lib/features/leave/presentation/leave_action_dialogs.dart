import 'package:flutter/material.dart';

import '../../../core/widgets/request_ui_components.dart';
import '../data/leave_models.dart';

class LeaveStatusBadge extends StatelessWidget {
  final LeaveStatus status;

  const LeaveStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return RequestStatusPill(
      label: status.label,
      backgroundColor: status.backgroundColor,
      textColor: status.textColor,
    );
  }
}
