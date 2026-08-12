import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/rip_client.dart';
import '../providers/connection_provider.dart';
import '../providers/gateway_provider.dart';
import '../providers/pod_provider.dart';
import '../providers/agent_provider.dart';
import '../widgets/agent_assignment_sheet.dart';
import '../widgets/dispatch_task_sheet.dart';


class PodDetailScreen extends ConsumerStatefulWidget {
  final String podId;

  const PodDetailScreen({super.key, required this.podId});

  @override
  ConsumerState<PodDetailScreen> createState() => _PodDetailScreenState();
}

class _PodDetailScreenState extends ConsumerState<PodDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _chatController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isSending = false;
  double _scrollOffset = 0.0;
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _chatController.addListener(_onChatTextChanged);
  }

  void _handleScroll() {
    if (_scrollController.hasClients) {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    }
  }

  void _onChatTextChanged() {
    setState(() {
      _currentQuery = _chatController.text;
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _chatController.removeListener(_onChatTextChanged);
    _chatController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _sendMessage({String? overrideText}) async {
    final text = (overrideText ?? _chatController.text).trim();
    if (text.isEmpty || _isSending) return;

    HapticFeedback.lightImpact();
    _chatController.clear();
    setState(() => _isSending = true);

    try {
      final client = ref.read(ripClientProvider);

      // Handle Slash Commands
      if (text.startsWith('/worker ') || text.startsWith('/dispatch ')) {
        final subtask = text.replaceFirst(RegExp(r'^/(worker|dispatch)\s+'), '');
        await client.addWorkerAgent(widget.podId, subtask: subtask);
        ref.invalidate(podWorkersProvider(widget.podId));
        ref.invalidate(podThreadProvider(widget.podId));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚡ Dispatched Ephemeral Worker: "$subtask"'),
              backgroundColor: const Color(0xFF6366F1),
            ),
          );
        }
      } else {
        await client.sendPodMessage(widget.podId, text);
        ref.invalidate(podThreadProvider(widget.podId));
        ref.invalidate(podWorkersProvider(widget.podId));
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to process message: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }



  void _openPodSettingsSheet(
    Map<String, dynamic> podData,
    List<LlmPoolModelOption> llmPool,
    List<Map<String, dynamic>> userConfigs,
  ) {
    final nameCtrl = TextEditingController(text: podData['name'] as String? ?? '');
    final goalCtrl = TextEditingController(text: podData['goal_description'] as String? ?? '');
    final spendCtrl = TextEditingController(text: (podData['spend_limit_usd'] as num?)?.toString() ?? '5.0');

    String selectedProvider = podData['llm_provider'] as String? ?? 'google';
    String selectedModel = podData['llm_model'] as String? ?? 'gemini-2.5-flash';

    // Preset MCP Tools list with state toggle
    final List<Map<String, dynamic>> availableTools = [
      {"id": "context_gateway", "name": "Context Gateway AST", "desc": "Semantic code search & AST retriever", "enabled": true, "icon": Icons.account_tree_rounded},
      {"id": "docker_sandbox", "name": "Docker Terminal Sandbox", "desc": "Isolated shell & command execution", "enabled": true, "icon": Icons.terminal_rounded},
      {"id": "file_system", "name": "File System & Hunks", "desc": "Read/Write file diffs & hunks", "enabled": true, "icon": Icons.edit_note_rounded},
      {"id": "web_browser", "name": "Headless Web Browser", "desc": "Live web search & documentation fetch", "enabled": false, "icon": Icons.language_rounded},
      {"id": "supervisor_audit", "name": "Supervisor Guardrail", "desc": "Read-only safety & zero side-effect auditor", "enabled": true, "icon": Icons.verified_user_rounded},
      {"id": "workspace_memory", "name": "Workspace Memory KI", "desc": "Persistent project knowledge graph", "enabled": true, "icon": Icons.psychology_rounded},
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
              height: MediaQuery.of(ctx).size.height * 0.85,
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
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded, color: Color(0xFF818CF8), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Pod Lead, LLM & Multi-Tool Settings',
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
                          TextField(
                            controller: nameCtrl,
                            decoration: InputDecoration(
                              labelText: 'Pod Name',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: goalCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Goal Description',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: spendCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Spend Limit (\$ USD)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 18),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Select LLM Intelligence Model', style: Theme.of(ctx).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  context.push('/llm-settings');
                                },
                                icon: const Icon(Icons.settings_suggest_rounded, size: 16, color: Color(0xFF818CF8)),
                                label: const Text('Manage API Keys', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF818CF8))),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // User's Added Custom LLMs
                          if (userConfigs.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                'YOUR CONFIGURED LLM KEYS & MODELS',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: const Color(0xFF10B981)),
                              ),
                            ),
                            Column(
                              children: userConfigs.map((cfg) {
                                final p = (cfg['provider'] ?? 'custom').toString().toLowerCase();
                                final m = (cfg['model'] ?? 'model').toString();
                                final hasKey = cfg['has_api_key'] == true;
                                final isSelected = selectedProvider == p && selectedModel == m;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFF10B981).withOpacity(0.12) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected ? const Color(0xFF10B981) : Colors.grey.withOpacity(0.2),
                                    ),
                                  ),
                                  child: ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.vpn_key_rounded, size: 18, color: Color(0xFF10B981)),
                                    title: Text('$p / $m', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    subtitle: Text(hasKey ? 'Custom API key active' : 'Default endpoint key', style: const TextStyle(fontSize: 11)),
                                    trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)) : null,
                                    onTap: () {
                                      setSheetState(() {
                                        selectedProvider = p;
                                        selectedModel = m;
                                      });
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                'SYSTEM LLM POOL MODELS',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ),
                          ],

                          Column(
                            children: llmPool.map((opt) {
                              final isSelected = selectedProvider == opt.provider && selectedModel == opt.model;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFF6366F1).withOpacity(0.12) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFF6366F1) : Colors.grey.withOpacity(0.2),
                                  ),
                                ),
                                child: ListTile(
                                  dense: true,
                                  title: Row(
                                    children: [
                                      Text(opt.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      if (opt.isDefault) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF6366F1).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text('DEFAULT POOL', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF818CF8))),
                                        ),
                                      ],
                                    ],
                                  ),
                                  subtitle: Text(opt.description, style: const TextStyle(fontSize: 11)),
                                  trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF6366F1)) : null,
                                  onTap: () {
                                    setSheetState(() {
                                      selectedProvider = opt.provider;
                                      selectedModel = opt.model;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),


                          Text('Attach MCP Multi-Tools', style: Theme.of(ctx).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Column(
                            children: availableTools.map((tool) {
                              final isEnabled = tool['enabled'] as bool;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: isEnabled ? const Color(0xFF10B981).withOpacity(0.08) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isEnabled ? const Color(0xFF10B981) : Colors.grey.withOpacity(0.2),
                                  ),
                                ),
                                child: SwitchListTile(
                                  dense: true,
                                  secondary: Icon(tool['icon'] as IconData, color: isEnabled ? const Color(0xFF10B981) : Colors.grey),
                                  title: Text(tool['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  subtitle: Text(tool['desc'] as String, style: const TextStyle(fontSize: 11)),
                                  value: isEnabled,
                                  activeColor: const Color(0xFF10B981),
                                  onChanged: (val) {
                                    setSheetState(() {
                                      tool['enabled'] = val;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final client = ref.read(ripClientProvider);
                        final limit = double.tryParse(spendCtrl.text.trim()) ?? 5.0;
                        await client.updatePod(
                          widget.podId,
                          name: nameCtrl.text.trim(),
                          goalDescription: goalCtrl.text.trim(),
                          spendLimitUsd: limit,
                          llmProvider: selectedProvider,
                          llmModel: selectedModel,
                        );
                        ref.invalidate(podDetailsProvider(widget.podId));
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Save Pod Configurations', style: TextStyle(fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B0C10) : const Color(0xFFF8FAFC);

    final podAsync = ref.watch(podDetailsProvider(widget.podId));
    final threadAsync = ref.watch(podThreadProvider(widget.podId));
    final workersAsync = ref.watch(podWorkersProvider(widget.podId));
    final agentsAsync = ref.watch(podAgentsProvider(widget.podId));
    final llmPool = ref.watch(llmPoolModelsProvider);

    final customConfigsAsync = ref.watch(gatewayLlmConfigsProvider);
    final userConfigs = customConfigsAsync.value ?? [];

    final maxScrollBlur = 100.0;
    final headerProgress = (_scrollOffset / maxScrollBlur).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: true,
      body: podAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))),
        error: (err, _) => Center(child: Text('Error loading pod: $err')),
        data: (podData) {
          final name = podData['name'] as String? ?? 'Pod Workspace';
          final branch = podData['branch_name'] as String? ?? 'agent/branch';
          final modelName = podData['llm_model'] as String? ?? 'gemini-2.5-flash';
          final spendToDate = (podData['spend_to_date_usd'] as num?)?.toDouble() ?? 0.0;
          final spendLimit = (podData['spend_limit_usd'] as num?)?.toDouble() ?? 5.0;

          return Stack(
            children: [
              // Main Calm Conversation Canvas
              Column(
                children: [
                  Expanded(
                    child: threadAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      error: (err, _) => Center(child: Text('Error loading thread: $err')),
                      data: (messages) {
                        final workersList = workersAsync.value ?? [];

                        return ListView.builder(
                          controller: _scrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.only(
                            top: MediaQuery.paddingOf(context).top + 80,
                            bottom: MediaQuery.paddingOf(context).bottom + 160,
                            left: 16,
                            right: 16,
                          ),
                          itemCount: messages.length + 2,
                          itemBuilder: (context, idx) {
                            if (idx == 0) {
                              return _buildCalmContextBanner(theme, isDark, podData);
                            }

                            if (idx == 1) {
                              return _buildOrchestrationLayer(theme, isDark, workersList, agentsAsync.value ?? []);
                            }

                            final msgIdx = idx - 2;
                            final msg = messages[msgIdx] as Map<String, dynamic>;
                            final role = (msg['role'] ?? 'user').toString();
                            final content = (msg['content'] ?? '').toString();
                            final isUser = role == 'user';

                            return _buildCalmMessageBubble(theme, isDark, isUser, role, content, modelName);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),

              // Top Gradient Overlay
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.paddingOf(context).top + 90,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [bgColor.withOpacity(0.95), bgColor.withOpacity(0.0)],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom Composer Bar with Autocomplete Suggestions
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_currentQuery.startsWith('/') || _currentQuery.startsWith('@'))
                      _buildAutocompleteOverlay(isDark),
                    _buildCalmComposerBar(theme, isDark),
                  ],
                ),
              ),

              // Floating Header Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _CalmPodHeader(
                  progress: headerProgress,
                  podName: name,
                  branch: branch,
                  spendToDate: spendToDate,
                  spendLimit: spendLimit,
                  onSettingsTap: () => _openPodSettingsSheet(podData, llmPool, userConfigs),
                ),
              ),
            ],
          );
        },
      ),
    );
  }


  Widget _buildOrchestrationLayer(ThemeData theme, bool isDark, List<dynamic> workers, List<dynamic> agents) {
    if (workers.isEmpty && agents.isEmpty) {
      return Center(
        child: TextButton.icon(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => AgentAssignmentSheet(podId: widget.podId),
            );
          },
          icon: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF6366F1)),
          label: const Text('Assign Custom Agents to Pod', style: TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131422) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.device_hub_rounded, size: 18, color: Color(0xFF818CF8)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: const Text(
                        'MULTI-AGENT ORCHESTRATION',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF818CF8)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.person_add_rounded, size: 18, color: Color(0xFF6366F1)),
                tooltip: 'Assign Agent',
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => AgentAssignmentSheet(podId: widget.podId),
                  );
                },
              ),
            ],
          ),
          if (agents.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: agents.length,
                separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final a = agents[i] as Map<String, dynamic>;
                  final role = a['role'] ?? 'worker';
                  final name = a['name'] ?? 'Agent';
                  final isLead = role == 'lead';
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isLead ? const Color(0xFF6366F1).withOpacity(0.1) : (isDark ? const Color(0xFF232533) : Colors.grey[100]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isLead ? const Color(0xFF6366F1) : Colors.transparent),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isLead ? Icons.star_rounded : Icons.smart_toy_rounded,
                          size: 14,
                          color: isLead ? const Color(0xFF6366F1) : Colors.grey,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isLead ? FontWeight.bold : FontWeight.w500,
                            color: isLead ? const Color(0xFF6366F1) : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          if (workers.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              'Active Node Tree',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ...workers.map((w) {
              final wMap = w as Map<String, dynamic>;
              final subtask = wMap['subtask'] as String? ?? 'Subtask';
              final status = wMap['status'] as String? ?? 'running';
              final isCompleted = status == 'completed';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A1C28) : Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isCompleted ? const Color(0xFF10B981).withOpacity(0.3) : const Color(0xFFF59E0B).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: (isCompleted ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCompleted ? Icons.check_circle_rounded : Icons.sync_rounded,
                        size: 16,
                        color: isCompleted ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subtask,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isCompleted ? 'Finished execution' : 'Processing tools and reading codebase...',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
  Widget _buildAutocompleteOverlay(bool isDark) {
    final isSlash = _currentQuery.startsWith('/');
    final filter = _currentQuery.substring(1).toLowerCase();

    final List<Map<String, String>> items = isSlash
        ? [
            {"cmd": "/worker", "desc": "Dispatch ephemeral worker agent subtask"},
            {"cmd": "/dispatch", "desc": "Alias for dispatch worker agent"},
            {"cmd": "/scope", "desc": "Pin file to AST context scope"},
            {"cmd": "/tool", "desc": "Attach/detach multi-tools"},
            {"cmd": "/audit", "desc": "Run Supervisor safety audit"},
          ]
        : [
            {"cmd": "@lead", "desc": "Mention Lead Agent"},
            {"cmd": "@supervisor", "desc": "Mention Read-Only Supervisor"},
            {"cmd": "@worker", "desc": "Mention Worker Fleet"},
            {"cmd": "@file", "desc": "Pin codebase file"},
          ];

    if (!isSlash) {
      final customAgentsAsync = ref.watch(customAgentsListProvider);
      final customAgents = customAgentsAsync.value ?? [];
      for (final ca in customAgents) {
        final name = (ca['name'] ?? 'Agent').toString();
        final model = (ca['llm_model'] ?? '').toString();
        items.add({
          "cmd": "@$name",
          "desc": "Custom Agent Persona ($model)",
        });
      }
    }

    final filtered = items.where((i) => i['cmd']!.toLowerCase().contains(filter) || i['desc']!.toLowerCase().contains(filter)).toList();

    if (filtered.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1B28) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: filtered.map((item) {
          return ListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(item['cmd']!, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF818CF8))),
            subtitle: Text(item['desc']!, style: const TextStyle(fontSize: 10)),
            onTap: () {
              _chatController.text = '${item['cmd']!} ';
              _chatController.selection = TextSelection.collapsed(offset: _chatController.text.length);
              if (item['cmd'] == '/worker' || item['cmd'] == '/dispatch') {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => DispatchTaskSheet(podId: widget.podId),
                );
              }
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCalmContextBanner(ThemeData theme, bool isDark, Map<String, dynamic> podData) {
    final goal = podData['goal_description'] as String? ?? 'Feature development goal...';
    final branch = podData['branch_name'] as String? ?? 'agent/main';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14151F) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.hub_rounded, color: Color(0xFF818CF8), size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                'STANDING FEATURE POD GOAL',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    branch,
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF10B981), fontFamily: 'monospace'),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            goal,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.4,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalmMessageBubble(ThemeData theme, bool isDark, bool isUser, String role, String content, String modelName) {
    final bubbleBg = isUser
        ? const Color(0xFF6366F1)
        : (isDark ? const Color(0xFF161824) : Colors.white);
    final textColor = isUser ? Colors.white : (isDark ? Colors.white : Colors.black87);
    final borderColor = isUser
        ? Colors.transparent
        : (isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06));

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Icon(
                isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
                size: 12,
                color: isUser ? Colors.white70 : const Color(0xFF818CF8),
              ),
              const SizedBox(width: 4),
              Text(
                isUser ? 'YOU' : 'LEAD AGENT ($modelName)',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
            decoration: BoxDecoration(
              color: bubbleBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: SelectableText(
              content,
              style: TextStyle(fontSize: 13.5, height: 1.45, color: textColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalmComposerBar(ThemeData theme, bool isDark) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final hasFocus = _focusNode.hasFocus;
    final radius = 24.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, bottom + 18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black45 : Colors.black12,
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF13132B).withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: hasFocus
                      ? const Color(0xFF6366F1)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.1)),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                      IconButton(
                        icon: const Icon(Icons.bolt_rounded, color: Color(0xFF818CF8), size: 20),
                        tooltip: 'Dispatch Worker Task',
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => DispatchTaskSheet(podId: widget.podId),
                          );
                        },
                      ),
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        focusNode: _focusNode,
                        style: TextStyle(
                          fontSize: 14.0,
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'Talk to Lead Agent or type / or @...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _sendMessage,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: _isSending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- FLOATING CALM POD HEADER ---
class _CalmPodHeader extends StatelessWidget {
  final double progress;
  final String podName;
  final String branch;
  final double spendToDate;
  final double spendLimit;
  final VoidCallback onSettingsTap;

  const _CalmPodHeader({
    required this.progress,
    required this.podName,
    required this.branch,
    required this.spendToDate,
    required this.spendLimit,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    final blurSigma = 16.0 * progress;
    final headerBgColor = isDark
        ? const Color(0xFF0B0C10).withOpacity(0.7 * progress + 0.2)
        : Colors.white.withOpacity(0.7 * progress + 0.2);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.only(
            top: topPadding + 8,
            bottom: 10,
            left: 16,
            right: 16,
          ),
          decoration: BoxDecoration(
            color: headerBgColor,
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withOpacity(0.08 * progress)
                    : Colors.black.withOpacity(0.06 * progress),
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      podName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Icon(Icons.account_tree_outlined, size: 12, color: theme.hintColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            branch,
                            style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: theme.hintColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '\$${spendToDate.toStringAsFixed(2)}/\$${spendLimit.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.tune_rounded, size: 20),
                tooltip: 'Pod Tuning & Multi-Tools',
                onPressed: onSettingsTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
