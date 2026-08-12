import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/rip_client.dart';
import '../providers/connection_provider.dart';
import '../providers/pod_provider.dart';

class DispatchTaskSheet extends ConsumerStatefulWidget {
  final String podId;

  const DispatchTaskSheet({super.key, required this.podId});

  @override
  ConsumerState<DispatchTaskSheet> createState() => _DispatchTaskSheetState();
}

class _DispatchTaskSheetState extends ConsumerState<DispatchTaskSheet> {
  bool _isLoading = false;
  String? _selectedAgentId;
  final _taskController = TextEditingController();

  Future<void> _dispatchTask() async {
    final task = _taskController.text.trim();
    if (task.isEmpty || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      final client = ref.read(ripClientProvider);
      await client.addWorkerAgent(
        widget.podId,
        subtask: task,
        assignedPodAgentId: _selectedAgentId,
      );
      ref.invalidate(podWorkersProvider(widget.podId));
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task dispatched successfully!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to dispatch task: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final agentsAsync = ref.watch(podAgentsProvider(widget.podId));

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1B23) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dispatch Manual Task',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => context.pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Assign to Agent (Optional)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          agentsAsync.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, st) => Text('Error loading agents: $e'),
            data: (agents) {
              if (agents.isEmpty) {
                return const Text('No agents attached to this pod. Will dispatch as a generic worker.', style: TextStyle(color: Colors.orange));
              }
              return DropdownButtonFormField<String>(
                value: _selectedAgentId,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                hint: const Text('Select an agent...'),
                items: [
                  const DropdownMenuItem<String>(value: null, child: Text('Generic Ephemeral Worker')),
                  ...agents.map((a) => DropdownMenuItem<String>(
                        value: a['id'],
                        child: Text('${a['name']} (${a['role']})'),
                      )),
                ],
                onChanged: (val) => setState(() => _selectedAgentId = val),
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Task Description',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _taskController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Describe exactly what you want the worker to do...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: isDark ? const Color(0xFF232533) : Colors.grey[100],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _dispatchTask,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.bolt),
              label: Text(_isLoading ? 'Dispatching...' : 'Dispatch Worker', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
