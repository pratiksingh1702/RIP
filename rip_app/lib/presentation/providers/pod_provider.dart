import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'connection_provider.dart';
import 'project_provider.dart';

/// Currently selected active Pod ID
final activePodIdProvider = StateProvider<String?>((ref) => null);

/// List of all feature pods for the active project
final podsListProvider = FutureProvider<List<dynamic>>((ref) async {
  final client = ref.watch(ripClientProvider);
  final projectId = ref.watch(activeProjectIdProvider);
  return await client.listPods(projectId: projectId);
});

/// Detailed information for a specific pod
final podDetailsProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPod(podId);
});

/// Full standing conversation thread for a specific pod
final podThreadProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPodThread(podId);
});

/// Pod LLM and Agent configuration settings
final podConfigProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPodConfig(podId);
});

/// Cross-pod approval inbox for pending hunk diff reviews
final podApprovalsInboxProvider = FutureProvider<List<dynamic>>((ref) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPodApprovals();
});

/// Agent configurations (Lead, Supervisor, Workers) attached to a specific pod
final podAgentsProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  final res = await client.getPodAgents(podId);
  final agentsData = res['agents'];
  if (agentsData is Map) {
    return agentsData.values.toList();
  } else if (agentsData is List) {
    return agentsData;
  }
  return [];
});

/// Connected MCP tool sources for a specific pod
final podSourcesProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPodSources(podId);
});

/// Ephemeral worker runs / agents for a specific pod
final podWorkersProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, podId) async {
  final client = ref.watch(ripClientProvider);
  return await client.getPodWorkers(podId);
});

/// Available LLM Pool Models supported by the Context Gateway pipeline
class LlmPoolModelOption {
  final String provider;
  final String model;
  final String label;
  final String description;
  final bool isDefault;

  const LlmPoolModelOption({
    required this.provider,
    required this.model,
    required this.label,
    required this.description,
    this.isDefault = false,
  });
}

final llmPoolModelsProvider = Provider<List<LlmPoolModelOption>>((ref) {
  return const [
    LlmPoolModelOption(
      provider: 'google',
      model: 'gemini-2.5-flash',
      label: 'Gemini 2.5 Flash',
      description: 'Ultra-fast low-latency reasoning (Default Pool)',
      isDefault: true,
    ),
    LlmPoolModelOption(
      provider: 'google',
      model: 'gemini-1.5-pro',
      label: 'Gemini 1.5 Pro',
      description: '1M+ token context window for large codebase refactoring',
    ),
    LlmPoolModelOption(
      provider: 'anthropic',
      model: 'claude-3-5-sonnet-20241022',
      label: 'Claude 3.5 Sonnet',
      description: 'Top-tier code editing and architectural planning',
    ),
    LlmPoolModelOption(
      provider: 'openai',
      model: 'gpt-4o',
      label: 'GPT-4o',
      description: 'High performance multi-modal reasoning engine',
    ),
    LlmPoolModelOption(
      provider: 'deepseek',
      model: 'deepseek-reasoner',
      label: 'DeepSeek R1',
      description: 'Open-weights chain-of-thought code reasoning',
    ),
    LlmPoolModelOption(
      provider: 'ollama',
      model: 'qwen2.5-coder:32b',
      label: 'Local Ollama (Qwen 2.5 Coder)',
      description: 'On-device air-gapped private LLM execution',
    ),
  ];
});

