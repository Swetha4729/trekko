import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import '../providers/app_providers.dart';
import '../models/user_quest.dart';
import '../models/quest.dart';
import '../widgets/quest_card.dart';
import 'quest_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final questsAsync = ref.watch(questsProvider);
    final uqAsync = ref.watch(userQuestsProvider);
    final xpAsync = ref.watch(xpProvider);
    final user = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              const Icon(FeatherIcons.mapPin, size: 20),
              const SizedBox(width: 8),
              Text('trekko', style: ShadTheme.of(context).textTheme.h3),
              const Spacer(),
              ShadBadge.outline(child: Row(children:[const Icon(FeatherIcons.star, size:14), const SizedBox(width:4), Text('${xpAsync.valueOrNull ?? 0} XP')])),
            ]),
            const SizedBox(height: 4),
            Text(user==null ? 'Signing in anonymously...' : 'User: ${user.uid.substring(0,8)}...', style: ShadTheme.of(context).textTheme.muted),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children:[
              const Icon(FeatherIcons.filter, size:16),
              const SizedBox(width:8),
              ShadSelect<String>(
                minWidth: 170,
                initialValue: filter,
                placeholder: const Text('Filter quests'),
                options: [
                  ShadOption(value: 'all', child: const Text('All')),
                  ShadOption(value: 'available', child: const Text('Available')),
                  ShadOption(value: 'ongoing', child: const Text('Ongoing')),
                  ShadOption(value: 'completed', child: const Text('Completed')),
                ],
                selectedOptionBuilder: (context, value) => Text(_filterLabel(value)),
                onChanged: (value) { if (value != null) setState(()=>filter = value); },
              ),
            ]),
            const SizedBox(height: 16),
            Expanded(child: questsAsync.when(
              data: (quests) {
                final uqMap = uqAsync.valueOrNull ?? <String, UserQuest>{};
                List<Quest> by(String f) => quests.where((q){
                  final st = (uqMap[q.id]?.status ?? QuestStatus.available).name;
                  return f=='all' ? true : st==f;
                }).toList();
                final sections = filter=='all'
                  ? [('Available', by('available')), ('Ongoing', by('ongoing')), ('Completed', by('completed'))]
                  : [(filter[0].toUpperCase()+filter.substring(1), by(filter))];
                return ListView(children: [
                  for (final s in sections) ...[
                    Row(crossAxisAlignment: CrossAxisAlignment.center, children:[Text(s.$1, style: ShadTheme.of(context).textTheme.h4), const SizedBox(width:8), ShadBadge.secondary(child: Text('${s.$2.length}'))]),
                    const SizedBox(height: 8),
                    if (s.$2.isEmpty) Padding(padding: const EdgeInsets.only(bottom:16), child: Text('No quests in this section.', style: ShadTheme.of(context).textTheme.muted)),
                    for (final q in s.$2) Padding(
                      padding: const EdgeInsets.only(bottom:12),
                      child: QuestCard(quest:q, userQuest: uqMap[q.id] ?? UserQuest.available(q.id), onOpen: ()=>Navigator.of(context).push(MaterialPageRoute(builder: (_)=>QuestDetailScreen(questId: q.id)))),
                    ),
                    const SizedBox(height: 8),
                  ]
                ]);
              },
              loading: ()=>const Center(child: CircularProgressIndicator()),
              error: (e,_)=>Center(child: ShadCard(child: Text('Failed to load quests: $e'))),
            )),
          ]),
        ),
      ),
    );
  }

  String _filterLabel(String key) => switch (key) {
    'available' => 'Available',
    'ongoing' => 'Ongoing',
    'completed' => 'Completed',
    _ => 'All',
  };
}
