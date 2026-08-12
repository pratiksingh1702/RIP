import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/rip_client.dart';
import '../providers/connection_provider.dart';
import '../providers/agent_provider.dart';
import '../providers/pod_provider.dart';

class AgentAssignmentSheet extends ConsumerStatefulWidget {
  final String podId;

  const AgentAssignmentSheet({super.key, required this.podId});

  @override
  ConsumerState<AgentAssignmentSheet> createState() => _AgentAssignmentSheetState();
}

class _AgentAssignmentSheetState extends ConsumerState<AgentAssignmentSheet> {
  bool _isLoading = false;
  String _selectedRole = 'worker';

  Future<void> _attachAgent(String customAgentId) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final client = ref.read(ripClientProvider);
      await client.attachAgentToPod(
        widget.podId,
        customAgentId: customAgentId,
        role: _selectedRole,
      );
      ref.invalidate(podAgentsProvider(widget.podId));
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agent assigned successfully!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to assign agent: $e'),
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
    final agentsAsync = ref.watch(customAgentsListProvider);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1B23) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Assign Agent to Pod',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => context.pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Role Selection
          Row(
            children: [
              _buildRoleChip('Lead', 'lead'),
              const SizedBox(width: 8),
              _buildRoleChip('Worker', 'worker'),
              const SizedBox(width: 8),
              _buildRoleChip('Supervisor', 'supervisor'),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Select from Custom Agent Pool',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          agentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Text('Error loading agents: $e', style: const TextStyle(color: Colors.red)),
            data: (agents) {
              if (agents.isEmpty) {
                return const Text('No custom agents available. Create one in the Agents Pool.');
              }
              return SizedBox(
                height: 300,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: agents.length,
                  itemBuilder: (ctx, i) {
                    final a = agents[i];
                    return ListTile(
                      leading: Icon(
                        IconData(
                          a['avatar_icon'] != null && int.tryParse(a['avatar_icon']) != null
                              ? int.parse(a['avatar_icon'])
                              : Icons.smart_toy.codePoint,
                          fontFamily: 'MaterialIcons',
                        ),
                        color: const Color(0xFF6366F1),
                      ),
                      title: Text(a['name'] ?? 'Unnamed Agent', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        a['role'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: _isLoading
                          ? const CircularProgressIndicator()
                          : TextButton(
                              onPressed: () => _attachAgent(a['id']),
                              style: TextButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1).withOpacity(0.1),
                                foregroundColor: const Color(0xFF6366F1),
                              ),
                              child: const Text('Assign'),
                            ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String label, String value) {
    final isSelected = _selectedRole == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF6366F1) : Colors.grey.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
