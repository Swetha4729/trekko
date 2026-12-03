import 'package:flutter/material.dart';
import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';
import 'status_badge.dart';

class QuestCard extends StatelessWidget {
  final Quest quest; final UserQuest userQuest; final VoidCallback onOpen;
  const QuestCard({super.key, required this.quest, required this.userQuest, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return ShadCard(
      title: Row(crossAxisAlignment: CrossAxisAlignment.center, children:[Expanded(child: Text(quest.title, style: theme.textTheme.h4)), const SizedBox(width:8), StatusBadge(status: userQuest.status)]),
      description: Text(quest.description),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children:[const Icon(FeatherIcons.award, size:14), const SizedBox(width:6), Text('${quest.xpReward} XP', style: theme.textTheme.small)]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children:[Expanded(child: ShadProgress(value: (userQuest.progressPercent.clamp(0,100))/100.0)), const SizedBox(width:8), Text('${userQuest.progressPercent}%')]),
        const SizedBox(height: 8),
        _reqSummary(theme),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerLeft, child: ShadButton(onPressed: onOpen, child: const Text('Open Quest'))),
      ]),
    );
  }

  Widget _reqSummary(ShadThemeData theme){
    final r = quest.requirements; final parts=<String>[];
    if(r.distanceM!=null) parts.add('Distance ${userQuest.distanceM.toStringAsFixed(0)}/${r.distanceM!.toStringAsFixed(0)} m');
    if(r.steps!=null && r.steps!>0) parts.add('Steps ${userQuest.steps}/${r.steps}');
    if(r.geofence || quest.type=='cafe') parts.add(userQuest.pin!=null ? 'Pin confirmed' : 'Pin required');
    return Text(parts.join(' • '), style: theme.textTheme.muted);
  }
}
