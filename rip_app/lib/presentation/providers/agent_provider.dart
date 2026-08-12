import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'connection_provider.dart';

/// Riverpod provider fetching the Custom Agent Pool list from the Context Gateway.
final customAgentsListProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(ripClientProvider);
  return await client.listCustomAgents();
});
