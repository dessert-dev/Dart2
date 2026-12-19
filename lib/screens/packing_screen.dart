import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/packing_item.dart';
import '../providers/packing_provider.dart';
import '../utils/confirm.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/swipe_delete_background.dart';

/// LW11, Feature 3: create, tick and delete items; saved as JSON.
class PackingScreen extends StatefulWidget {
  const PackingScreen({super.key});

  @override
  State<PackingScreen> createState() => _PackingScreenState();
}

class _PackingScreenState extends State<PackingScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    if (!context.read<PackingProvider>().add(title)) {
      showSnack(context, '"$title" is already on the list');
      return;
    }
    _input.clear();
  }

  void _delete(PackingItem item) {
    final provider = context.read<PackingProvider>();
    provider.remove(item.id);
    showSnack(
      context,
      '"${item.title}" deleted',
      onUndo: () => provider.restore(item),
    );
  }

  Future<void> _clearAll() async {
    final provider = context.read<PackingProvider>();
    final ok = await confirm(
      context,
      title: 'Clear the packing list?',
      message: 'All ${provider.total} items will be deleted.',
      confirmLabel: 'Clear',
    );
    if (!ok || !mounted) return;
    final backup = provider.items;
    provider.clear();
    showSnack(
      context,
      'Packing list cleared',
      onUndo: () => provider.restoreAll(backup),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packing = context.watch<PackingProvider>();
    final items = packing.items;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Packing list'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: _clearAll,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE5484D),
              ),
              child: const Text('Clear all'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _add(),
                    decoration: const InputDecoration(
                      hintText: 'Add an item, e.g. Head torch',
                      prefixIcon: Icon(Icons.add_task_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Add item',
                  onPressed: _add,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: packing.total == 0
                            ? 0
                            : packing.packedCount / packing.total,
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${packing.packedCount}/${packing.total} packed',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.backpack_outlined,
                    title: 'Nothing to pack yet',
                    message: 'Add your own items or start from the essentials.',
                    action: FilledButton.tonal(
                      onPressed: packing.addEssentials,
                      child: const Text('Add essentials'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return Dismissible(
                        key: ValueKey('packing-${item.id}'),
                        direction: DismissDirection.endToStart,
                        background: const SwipeDeleteBackground(),
                        onDismissed: (_) => _delete(item),
                        child: Card(
                          child: CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            value: item.packed,
                            onChanged: (_) => packing.toggle(item.id),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                decoration: item.packed
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: item.packed
                                    ? scheme.onSurfaceVariant
                                    : null,
                              ),
                            ),
                            secondary: IconButton(
                              tooltip: 'Delete item',
                              onPressed: () => _delete(item),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
