import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import '../models/user_quest.dart';

class StatusBadge extends StatelessWidget {
  final QuestStatus status;
  const StatusBadge({super.key, required this.status});
  @override
  Widget build(BuildContext context) {
    switch (status) {
      case QuestStatus.available: return const ShadBadge.outline(child: Text('Available'));
      case QuestStatus.ongoing: return const ShadBadge.secondary(child: Text('Ongoing'));
      case QuestStatus.completed: return const ShadBadge(child: Text('Completed'));
    }
  }
}
