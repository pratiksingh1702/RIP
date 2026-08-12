import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/agent_provider.dart';
import '../providers/connection_provider.dart';
import '../providers/gateway_provider.dart';
import '../providers/pod_provider.dart';

class AgentsScreen extends ConsumerStatefulWidget {
  const AgentsScreen({super.key});

  @override
  ConsumerState<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends ConsumerState<AgentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedRoleFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _getIconData(String name) {
    switch (name) {
      case 'architecture':
        return Icons.architecture_rounded;
      case 'verified_user':
        return Icons.verified_user_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'terminal':
        return Icons.terminal_rounded;
      case 'bug_report':
        return Icons.bug_report_rounded;
      case 'smart_toy':
        return Icons.smart_toy_rounded;
      case 'psychology':
      default:
        return Icons.psychology_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B0C10) : const Color(0xFFF8FAFC);
    final agentsAsync = ref.watch(customAgentsListProvider);
    final llmPool = ref.watch(llmPoolModelsProvider);
    final userConfigsAsync = ref.watch(gatewayLlmConfigsProvider);
    final userConfigs = userConfigsAsync.value ?? [];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Row(
          children: [
            Icon(Icons.psychology_rounded, color: Color(0xFF6366F1), size: 24),
            SizedBox(width: 8),
            Text('Custom Agent Pool', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Agent Pool',
            onPressed: () => ref.invalidate(customAgentsListProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAgentEditorSheet(context, null, llmPool, userConfigs),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Agent', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Filter & Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search custom agents...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.04),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Role Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['All', 'Lead', 'Worker', 'Auditor', 'Custom'].map((role) {
                final isSelected = _selectedRoleFilter == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(role),
                    selected: isSelected,
                    selectedColor: const Color(0xFF6366F1).withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: isSelected ? const Color(0xFF6366F1) : (isDark ? Colors.white70 : Colors.black87),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) => setState(() => _selectedRoleFilter = role),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Agent Pool Grid
          Expanded(
            child: agentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))),
              error: (err, _) => Center(child: Text('Error loading agent pool: $err')),
              data: (agents) {
                final search = _searchController.text.trim().toLowerCase();
                final filtered = agents.where((a) {
                  final name = (a['name'] ?? '').toString().toLowerCase();
                  final role = (a['role'] ?? '').toString().toLowerCase();
                  final matchesSearch = name.contains(search);
                  final matchesRole = _selectedRoleFilter == 'All' || role == _selectedRoleFilter.toLowerCase();
                  return matchesSearch && matchesRole;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.psychology_alt_rounded, size: 64, color: Colors.grey.withOpacity(0.5)),
                        const SizedBox(height: 16),
                        const Text('No agents found in pool', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 6),
                        const Text('Create custom agent personas or clear filters', style: TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final agent = filtered[index];
                    final isPreset = agent['is_preset'] == true;
                    final name = agent['name'] as String? ?? 'Agent';
                    final iconName = agent['avatar_icon'] as String? ?? 'psychology';
                    final role = (agent['role'] as String? ?? 'worker').toUpperCase();
                    final provider = agent['llm_provider'] as String? ?? 'google';
                    final model = agent['llm_model'] as String? ?? 'gemini-2.5-flash';
                    final prompt = agent['system_prompt'] as String? ?? '';
                    final spend = (agent['spend_limit_usd'] as num?)?.toDouble() ?? 2.0;
                    final tools = (agent['attached_tools'] as List?)?.map((e) => e.toString()).toList() ?? [];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF13141C) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isPreset ? const Color(0xFF6366F1).withOpacity(0.3) : Colors.grey.withOpacity(0.15),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1).withOpacity(0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(_getIconData(iconName), color: const Color(0xFF6366F1), size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                          if (isPreset) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF10B981).withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text('PRESET', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF10B981))),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF6366F1).withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(role, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF818CF8))),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(Icons.memory_rounded, size: 12, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text('$provider / $model', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                                  onSelected: (action) {
                                    if (action == 'test') {
                                      _openAgentTestSheet(context, agent);
                                    } else if (action == 'edit') {
                                      _openAgentEditorSheet(context, agent, llmPool, userConfigs);
                                    } else if (action == 'delete') {
                                      _confirmDeleteAgent(context, agent);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'test', child: ListTile(leading: Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Colors.green), title: Text('Test Agent'), dense: true)),
                                    const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_rounded, size: 18), title: Text('Edit Persona'), dense: true)),
                                    if (!isPreset)
                                      const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_rounded, size: 18, color: Colors.red), title: Text('Delete Agent', style: TextStyle(color: Colors.red)), dense: true)),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              prompt,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _buildBadge(Icons.attach_money_rounded, 'Cap: \$${spend.toStringAsFixed(2)}'),
                                ...tools.map((t) => _buildBadge(Icons.extension_rounded, t)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: Colors.grey),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _openAgentEditorSheet(
    BuildContext context,
    Map<String, dynamic>? existing,
    List<LlmPoolModelOption> llmPool,
    List<Map<String, dynamic>> userConfigs,
  ) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name'] as String? ?? '');
    final promptCtrl = TextEditingController(text: existing?['system_prompt'] as String? ?? '');
    final spendCtrl = TextEditingController(text: (existing?['spend_limit_usd'] as num?)?.toString() ?? '2.0');

    String selectedRole = existing?['role'] as String? ?? 'worker';
    String selectedIcon = existing?['avatar_icon'] as String? ?? 'psychology';
    String selectedProvider = existing?['llm_provider'] as String? ?? 'google';
    String selectedModel = existing?['llm_model'] as String? ?? 'gemini-2.5-flash';

    List<String> enabledTools = List<String>.from((existing?['attached_tools'] as List?) ?? ['context_gateway', 'docker_sandbox', 'file_system']);

    final availableTools = [
      {"id": "context_gateway", "name": "Context Gateway AST", "icon": Icons.account_tree_rounded},
      {"id": "docker_sandbox", "name": "Docker Terminal Sandbox", "icon": Icons.terminal_rounded},
      {"id": "file_system", "name": "File System & Hunks", "icon": Icons.edit_note_rounded},
      {"id": "web_browser", "name": "Headless Web Browser", "icon": Icons.language_rounded},
      {"id": "supervisor_audit", "name": "Supervisor Guardrail", "icon": Icons.verified_user_rounded},
      {"id": "workspace_memory", "name": "Workspace Memory KI", "icon": Icons.psychology_rounded},
    ];

    final iconOptions = [
      {"id": "psychology", "icon": Icons.psychology_rounded},
      {"id": "architecture", "icon": Icons.architecture_rounded},
      {"id": "verified_user", "icon": Icons.verified_user_rounded},
      {"id": "bolt", "icon": Icons.bolt_rounded},
      {"id": "terminal", "icon": Icons.terminal_rounded},
      {"id": "bug_report", "icon": Icons.bug_report_rounded},
      {"id": "smart_toy", "icon": Icons.smart_toy_rounded},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final sheetBg = isDark ? const Color(0xFF13141C) : Colors.white;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.88,
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                top: 16,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(isEdit ? Icons.edit_rounded : Icons.add_circle_rounded, color: const Color(0xFF6366F1), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        isEdit ? 'Edit Agent Persona' : 'Create Custom Agent',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar Icon Picker
                          const Text('Avatar Icon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: iconOptions.map((opt) {
                              final id = opt['id'] as String;
                              final isSelected = selectedIcon == id;
                              return GestureDetector(
                                onTap: () => setSheetState(() => selectedIcon = id),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFF6366F1).withOpacity(0.2) : Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: isSelected ? const Color(0xFF6366F1) : Colors.grey.withOpacity(0.2)),
                                  ),
                                  child: Icon(opt['icon'] as IconData, color: isSelected ? const Color(0xFF6366F1) : Colors.grey, size: 20),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Agent Name & Role
                          TextField(
                            controller: nameCtrl,
                            decoration: InputDecoration(
                              labelText: 'Agent Name',
                              hintText: 'e.g., Senior Security Auditor',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),

                          const Text('Agent Role Tag', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          const SizedBox(height: 6),
                          Row(
                            children: ['lead', 'worker', 'auditor', 'custom'].map((r) {
                              final isSelected = selectedRole == r;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(r.toUpperCase()),
                                  selected: isSelected,
                                  onSelected: (_) => setSheetState(() => selectedRole = r),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // System Prompt Builder
                          TextField(
                            controller: promptCtrl,
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: 'Persona System Prompt',
                              hintText: 'Describe how this agent behaves, its constraints, and formatting preferences...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: [
                              ActionChip(
                                label: const Text('+ Clean Refactorer Template', style: TextStyle(fontSize: 10)),
                                onPressed: () {
                                  promptCtrl.text = "You are a Senior Software Architect. Refactor code for high modularity, zero side-effects, and clean design patterns.";
                                },
                              ),
                              ActionChip(
                                label: const Text('+ Security Auditor Template', style: TextStyle(fontSize: 10)),
                                onPressed: () {
                                  promptCtrl.text = "You are a Read-Only Security Auditor AI. Inspect code diffs for vulnerabilities, leaked secrets, and breaking changes.";
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // LLM Config Selection
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Select Intelligence Model', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  context.push('/llm-settings');
                                },
                                icon: const Icon(Icons.settings_suggest_rounded, size: 14, color: Color(0xFF818CF8)),
                                label: const Text('Manage Keys', style: TextStyle(fontSize: 11, color: Color(0xFF818CF8))),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          if (userConfigs.isNotEmpty) ...[
                            Column(
                              children: userConfigs.map((cfg) {
                                final p = (cfg['provider'] ?? 'custom').toString().toLowerCase();
                                final m = (cfg['model'] ?? 'model').toString();
                                final isSelected = selectedProvider == p && selectedModel == m;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFF10B981).withOpacity(0.12) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: isSelected ? const Color(0xFF10B981) : Colors.grey.withOpacity(0.2)),
                                  ),
                                  child: ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.key_rounded, size: 16, color: Color(0xFF10B981)),
                                    title: Text('$p / $m', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                    trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18) : null,
                                    onTap: () => setSheetState(() {
                                      selectedProvider = p;
                                      selectedModel = m;
                                    }),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],

                          Column(
                            children: llmPool.map((opt) {
                              final isSelected = selectedProvider == opt.provider && selectedModel == opt.model;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFF6366F1).withOpacity(0.12) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: isSelected ? const Color(0xFF6366F1) : Colors.grey.withOpacity(0.2)),
                                ),
                                child: ListTile(
                                  dense: true,
                                  title: Text(opt.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  subtitle: Text(opt.description, style: const TextStyle(fontSize: 10)),
                                  trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF6366F1), size: 18) : null,
                                  onTap: () => setSheetState(() {
                                    selectedProvider = opt.provider;
                                    selectedModel = opt.model;
                                  }),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Spend Limit & Tools Attachment
                          TextField(
                            controller: spendCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Execution Spend Cap (\$ USD)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text('Attached MCP Tools', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 6),
                          Column(
                            children: availableTools.map((t) {
                              final id = t['id'] as String;
                              final isEnabled = enabledTools.contains(id);
                              return SwitchListTile(
                                dense: true,
                                secondary: Icon(t['icon'] as IconData, size: 20, color: isEnabled ? const Color(0xFF6366F1) : Colors.grey),
                                title: Text(t['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                value: isEnabled,
                                onChanged: (val) {
                                  setSheetState(() {
                                    if (val) {
                                      enabledTools.add(id);
                                    } else {
                                      enabledTools.remove(id);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () async {
                                final name = nameCtrl.text.trim();
                                final prompt = promptCtrl.text.trim();
                                final spend = double.tryParse(spendCtrl.text.trim()) ?? 2.0;
                                if (name.isEmpty || prompt.isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Agent name and system prompt are required.')));
                                  return;
                                }
                                Navigator.pop(ctx);
                                final client = ref.read(ripClientProvider);
                                try {
                                  if (isEdit) {
                                    await client.updateCustomAgent(
                                      existing['id'].toString(),
                                      name: name,
                                      avatarIcon: selectedIcon,
                                      role: selectedRole,
                                      systemPrompt: prompt,
                                      llmProvider: selectedProvider,
                                      llmModel: selectedModel,
                                      spendLimitUsd: spend,
                                      attachedTools: enabledTools,
                                    );
                                  } else {
                                    await client.createCustomAgent(
                                      name: name,
                                      avatarIcon: selectedIcon,
                                      role: selectedRole,
                                      systemPrompt: prompt,
                                      llmProvider: selectedProvider,
                                      llmModel: selectedModel,
                                      spendLimitUsd: spend,
                                      attachedTools: enabledTools,
                                    );
                                  }
                                  ref.invalidate(customAgentsListProvider);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save agent: $e')));
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text(isEdit ? 'Save Agent Configuration' : 'Create Agent Persona', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteAgent(BuildContext context, Map<String, dynamic> agent) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Agent Persona?'),
        content: Text('Remove "${agent['name']}" from your Custom Agent Pool?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(ripClientProvider).deleteCustomAgent(agent['id'].toString());
        ref.invalidate(customAgentsListProvider);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete agent: $e')));
      }
    }
  }

  void _openAgentTestSheet(BuildContext context, Map<String, dynamic> agent) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AgentTestChatSheet(agent: agent),
    );
  }
}

class AgentTestChatSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic> agent;
  const AgentTestChatSheet({super.key, required this.agent});

  @override
  ConsumerState<AgentTestChatSheet> createState() => _AgentTestChatSheetState();
}

class _AgentTestChatSheetState extends ConsumerState<AgentTestChatSheet> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "content": text});
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      final res = await ref.read(ripClientProvider).testAgentChat(widget.agent['id'].toString(), text);
      final responseText = res['response']?.toString() ?? 'No response';
      if (mounted) {
        setState(() {
          _messages.add({"role": "agent", "content": responseText});
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({"role": "agent", "content": "Error: $e"});
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final agentName = widget.agent['name']?.toString() ?? 'Agent';
    final role = widget.agent['role']?.toString().toUpperCase() ?? 'WORKER';

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF6366F1).withOpacity(0.1),
                      child: Icon(Icons.psychology_rounded, color: const Color(0xFF6366F1)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Test: $agentName', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('Simulating Persona • $role', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              
              // Chat List
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final isUser = msg['role'] == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.only(bottom: 12, left: isUser ? 40 : 0, right: isUser ? 0 : 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isUser 
                              ? const Color(0xFF6366F1)
                              : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey[200]),
                          borderRadius: BorderRadius.circular(16).copyWith(
                            bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
                            bottomLeft: !isUser ? const Radius.circular(4) : const Radius.circular(16),
                          ),
                        ),
                        child: Text(
                          msg['content'] ?? '',
                          style: TextStyle(color: isUser ? Colors.white : (isDark ? Colors.white : Colors.black87)),
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 12),
                      Text('$agentName is typing...', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),

              // Input Area
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          maxLines: 3,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: InputDecoration(
                            hintText: 'Message $agentName...',
                            hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: isDark ? Colors.black26 : Colors.grey[100],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF6366F1)),
                        child: IconButton(
                          icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                          onPressed: _isLoading ? null : _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
