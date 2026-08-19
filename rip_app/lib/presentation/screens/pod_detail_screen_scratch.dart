import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/rip_client.dart';
import '../../utils/logger.dart';
import '../providers/connection_provider.dart';
import '../providers/gateway_provider.dart';
import '../providers/pod_provider.dart';
import '../providers/agent_provider.dart';
import '../widgets/agent_assignment_sheet.dart';
import '../widgets/dispatch_task_sheet.dart';
import '../widgets/sidebar/app_drawer.dart';

enum PodTab { chats, agents }

class PodDetailScreen extends ConsumerStatefulWidget {
  final String podId;

  const PodDetailScreen({super.key, required this.podId});

  @override
  ConsumerState<PodDetailScreen> createState() => _PodDetailScreenState();
}

class _PodDetailScreenState extends ConsumerState<PodDetailScreen> {
  PodTab _currentTab = PodTab.chats;
  final ScrollController _chatScrollController = ScrollController();
  final TextEditingController _chatController = TextEditingController();
  bool _isSending = false;
  
  // Local state for dragging positions
  final Map<String, Offset> _localPositions = {};

  @override
  void dispose() {
    _chatScrollController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_chatScrollController.hasClients) {
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty || _isSending) return;

    HapticFeedback.lightImpact();
    _chatController.clear();
    setState(() => _isSending = true);

    try {
      final client = ref.read(ripClientProvider);

      if (text.startsWith('/worker ') || text.startsWith('/dispatch ')) {
        final subtask = text.replaceFirst(RegExp(r'^/(worker|dispatch)\s+'), '');
        await client.addWorkerAgent(widget.podId, subtask: subtask);
        ref.invalidate(podWorkersProvider(widget.podId));
        ref.invalidate(podThreadProvider(widget.podId));
      } else {
        await client.sendPodMessage(widget.podId, text);
        ref.invalidate(podThreadProvider(widget.podId));
      }
      Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
    } catch (e, stack) {
      RipLogger.error('Error sending message', tag: 'PodDetailScreenScratch', error: e, stackTrace: stack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _updatePosition(String id, bool isWorker, Offset pos) async {
    final client = ref.read(ripClientProvider);
    try {
      if (isWorker) {
        await client.updateWorkerPosition(widget.podId, id, pos.dx, pos.dy);
      } else {
        await client.updateAgentPosition(widget.podId, id, pos.dx, pos.dy);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0D0D12) : const Color(0xFFF8F9FA);

    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Background Color
          ColoredBox(color: bgColor),
          
          // Tab Content
          Positioned.fill(
            child: _currentTab == PodTab.chats 
                ? _buildChatsTab(isDark) 
                : _buildAgentsTab(isDark),
          ),

          // Floating Top Navigation (iOS-style Segmented Control)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            left: 0,
            right: 0,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildNavTab('Chats', PodTab.chats, isDark),
                        const SizedBox(width: 4),
                        _buildNavTab('Agents', PodTab.agents, isDark),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Custom App Bar Back Button Drawer toggle
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            left: 16,
            child: Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu_rounded, color: isDark ? Colors.white : Colors.black87),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            right: 16,
            child: IconButton(
              icon: Icon(Icons.close_rounded, color: isDark ? Colors.white : Colors.black87),
              onPressed: () => context.pop(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavTab(String title, PodTab tab, bool isDark) {
    final isSelected = _currentTab == tab;
    
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _currentTab = tab);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? const Color(0xFF2C2C35) : Colors.white) 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected 
              ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)] 
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? (isDark ? Colors.white : const Color(0xFF1C1C1E))
                : (isDark ? Colors.white60 : const Color(0xFF8E8E93)),
          ),
        ),
      ),
    );
  }

  Widget _buildChatsTab(bool isDark) {
    final podThreadAsync = ref.watch(podThreadProvider(widget.podId));
    final podAsync = ref.watch(podProvider(widget.podId));

    return Column(
      children: [
        Expanded(
          child: podThreadAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.grey)),
            error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.red))),
            data: (threadData) {
              final messages = threadData['messages'] as List? ?? [];
              final podData = podAsync.value ?? {};
              return ListView.builder(
                controller: _chatScrollController,
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 80,
                  bottom: 24,
                  left: 16,
                  right: 16,
                ),
                itemCount: messages.length + 1,
                itemBuilder: (context, idx) {
                  if (idx == 0) {
                    return _buildContextBanner(podData, isDark);
                  }
                  final msg = messages[idx - 1] as Map<String, dynamic>;
                  final role = (msg['role'] ?? 'user').toString();
                  final content = (msg['content'] ?? '').toString();
                  final isUser = role == 'user';
                  
                  return _buildMessageBubble(isUser, role, content, isDark);
                },
              );
            },
          ),
        ),
        _buildComposerBar(isDark),
      ],
    );
  }

  Widget _buildContextBanner(Map<String, dynamic> podData, bool isDark) {
    final goal = podData['goal_description'] as String? ?? 'Feature development...';
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14141A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'GOAL',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: isDark ? Colors.white54 : const Color(0xFF8E8E93),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            goal,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : const Color(0xFF1C1C1E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(bool isUser, String role, String content, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: isDark ? const Color(0xFF2C2C35) : const Color(0xFFE5E5EA),
              child: Icon(Icons.smart_toy_rounded, size: 14, color: isDark ? Colors.white70 : Colors.black54),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? (isDark ? const Color(0xFF2C2C35) : Colors.white)
                    : (isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7)),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                boxShadow: isUser && !isDark
                    ? [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))]
                    : null,
                border: isUser && isDark
                    ? Border.all(color: Colors.white.withOpacity(0.08))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isUser)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        role.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white38 : const Color(0xFF8E8E93),
                        ),
                      ),
                    ),
                  Text(
                    content,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _buildComposerBar(bool isDark) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.paddingOf(context).bottom + 12,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14141A) : Colors.white,
        border: Border(
          top: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.bolt_rounded, color: isDark ? Colors.white54 : const Color(0xFF8E8E93)),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (ctx) => DispatchTaskSheet(podId: widget.podId),
              );
            },
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0D0D12) : const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.08) : Colors.transparent,
                ),
              ),
              child: TextField(
                controller: _chatController,
                style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1C1C1E)),
                decoration: InputDecoration(
                  hintText: 'Message or /worker...',
                  hintStyle: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF8E8E93)),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                shape: BoxShape.circle,
              ),
              child: _isSending
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isDark ? Colors.black : Colors.white,
                      ),
                    )
                  : Icon(Icons.arrow_upward_rounded, size: 20, color: isDark ? Colors.black : Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentsTab(bool isDark) {
    final podAgentsAsync = ref.watch(podAgentsProvider(widget.podId));
    final podWorkersAsync = ref.watch(podWorkersProvider(widget.podId));

    return Stack(
      children: [
        InteractiveViewer(
          constrained: false,
          minScale: 0.1,
          maxScale: 2.0,
          boundaryMargin: const EdgeInsets.all(2000),
          child: SizedBox(
            width: 4000,
            height: 4000,
            child: Builder(
              builder: (context) {
                final agents = podAgentsAsync.value ?? [];
                final workers = podWorkersAsync.value ?? [];
                return CustomPaint(
                  painter: _FlowchartPainter(
                    agents: agents,
                    workers: workers,
                    localPositions: _localPositions,
                    isDark: isDark,
                  ),
                  child: Stack(
                    children: [
                      ...agents.map((a) => _buildNode(
                        id: a['id'],
                        title: a['role'].toString().toUpperCase(),
                        subtitle: a['name'] ?? 'Agent',
                        icon: Icons.hub_rounded,
                        isDark: isDark,
                        isWorker: false,
                        backendPos: a['ui_position'],
                      )),
                      ...workers.map((w) => _buildNode(
                        id: w['id'],
                        title: 'WORKER',
                        subtitle: w['subtask'] ?? 'Task',
                        icon: Icons.memory_rounded,
                        isDark: isDark,
                        isWorker: true,
                        backendPos: w['ui_position'],
                        status: w['status'],
                      )),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        // Add Agent Button
        Positioned(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
          right: 24,
          child: FloatingActionButton(
            backgroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
            foregroundColor: isDark ? Colors.black : Colors.white,
            elevation: 4,
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (ctx) => AgentAssignmentSheet(podId: widget.podId),
              );
            },
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _buildNode({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isDark,
    required bool isWorker,
    Map<String, dynamic>? backendPos,
    String? status,
  }) {
    Offset pos;
    if (_localPositions.containsKey(id)) {
      pos = _localPositions[id]!;
    } else if (backendPos != null && backendPos['x'] != null && backendPos['y'] != null) {
      pos = Offset((backendPos['x'] as num).toDouble(), (backendPos['y'] as num).toDouble());
    } else {
      // Auto-layout fallback
      pos = isWorker ? const Offset(2000, 2200) : const Offset(2000, 2000);
      _localPositions[id] = pos;
    }

    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _localPositions[id] = pos + details.delta;
          });
        },
        onPanEnd: (details) {
          _updatePosition(id, isWorker, _localPositions[id]!);
        },
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14141A) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: isDark ? Colors.white54 : const Color(0xFF8E8E93)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white54 : const Color(0xFF8E8E93),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (status == 'running')
                    const SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.grey),
                    ),
                  if (status == 'completed')
                    const Icon(Icons.check_circle_rounded, size: 12, color: Colors.green),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowchartPainter extends CustomPainter {
  final List<dynamic> agents;
  final List<dynamic> workers;
  final Map<String, Offset> localPositions;
  final bool isDark;

  _FlowchartPainter({
    required this.agents,
    required this.workers,
    required this.localPositions,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    Offset getPos(String id, bool isWorker) {
      if (localPositions.containsKey(id)) return localPositions[id]!;
      final list = isWorker ? workers : agents;
      final node = list.firstWhere((e) => e['id'] == id, orElse: () => null);
      if (node != null && node['ui_position'] != null) {
        return Offset((node['ui_position']['x'] as num).toDouble(), (node['ui_position']['y'] as num).toDouble());
      }
      return const Offset(2000, 2000);
    }

    final lead = agents.firstWhere((a) => a['role'] == 'lead', orElse: () => null);
    if (lead == null) return;
    
    final leadPos = getPos(lead['id'], false);
    final start = Offset(leadPos.dx + 100, leadPos.dy + 70); // Bottom center of node

    for (final w in workers) {
      final wPos = getPos(w['id'], true);
      final end = Offset(wPos.dx + 100, wPos.dy); // Top center of worker node
      
      final path = Path();
      path.moveTo(start.dx, start.dy);
      path.cubicTo(
        start.dx, start.dy + 50,
        end.dx, end.dy - 50,
        end.dx, end.dy,
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
