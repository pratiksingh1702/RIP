import 'dart:async';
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

class PodDetailScreen extends ConsumerStatefulWidget {
  final String podId;

  const PodDetailScreen({super.key, required this.podId});

  @override
  ConsumerState<PodDetailScreen> createState() => _PodDetailScreenState();
}

class _PodDetailScreenState extends ConsumerState<PodDetailScreen> {
  late final PageController _pageController;
  late final TransformationController _transformationController;
  int _currentPageIndex = 0;

  final ScrollController _chatScrollController = ScrollController();
  final TextEditingController _chatController = TextEditingController();
  bool _isSending = false;

  // Local state for dragging positions on Agents canvas
  final Map<String, Offset> _localPositions = {};

  String _tempUserMessage = '';
  String _streamingResponse = '';
  String _streamingStatus = '';

  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _transformationController = TransformationController();
    // Default matrix flush with top edge of screen
    _transformationController.value = Matrix4.identity();

    // Auto-refresh workers every 3 seconds so background runs animate live on the canvas
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted && _currentPageIndex == 1) {
        ref.invalidate(podWorkersProvider(widget.podId));
      }
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _transformationController.dispose();
    _pageController.dispose();
    _chatScrollController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  void _zoomIn() {
    HapticFeedback.selectionClick();
    final matrix = _transformationController.value.clone();
    matrix.scale(1.2, 1.2);
    _transformationController.value = matrix;
  }

  void _zoomOut() {
    HapticFeedback.selectionClick();
    final matrix = _transformationController.value.clone();
    matrix.scale(0.8, 0.8);
    _transformationController.value = matrix;
  }

  void _resetZoom() {
    HapticFeedback.selectionClick();
    _transformationController.value = Matrix4.identity();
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
        setState(() {
          _tempUserMessage = text;
          _streamingResponse = '';
          _streamingStatus = '';
        });
        
        try {
          final stream = await client.sendPodMessageStream(widget.podId, text);
          RipLogger.info('Starting SSE Stream for query: "$text"', tag: 'PodDetailScreen');
          
          await for (final event in stream) {
            if (!mounted) break;
            final type = event['type'];
            
            if (type == 'meta') {
              final msg = event['message'] ?? '';
              RipLogger.info('[SSE Meta] $msg', tag: 'PodDetailScreen');
              setState(() => _streamingStatus = msg);
            } else if (type == 'chunk') {
              final chunk = (event['text'] ?? '').toString();
              RipLogger.info('[SSE Chunk] $chunk', tag: 'PodDetailScreen_Chunk');
              setState(() {
                _streamingStatus = '';
                _streamingResponse += chunk;
              });
            } else if (type == 'worker_spawned' || type == 'done') {
              RipLogger.info('[SSE Complete] Stream finished gracefully', tag: 'PodDetailScreen');
              break;
            }
            Future.delayed(const Duration(milliseconds: 50), _scrollToBottom);
          }
        } finally {
          if (mounted) {
            // First refresh the provider to load the new messages from the DB
            await ref.refresh(podThreadProvider(widget.podId).future);
            if (_currentPageIndex == 1) {
              await ref.refresh(podWorkersProvider(widget.podId).future);
            }
            
            // Now that the new messages are loaded, safely clear the temporary streaming state
            if (mounted) {
              setState(() {
                _tempUserMessage = '';
                _streamingResponse = '';
                _streamingStatus = '';
              });
            }
          }
        }
      }
      Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
    } catch (e, stack) {
      RipLogger.error('Error sending message', tag: 'PodDetailScreen', error: e, stackTrace: stack);
      if (mounted) {
        print(e);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _updatePosition(String id, bool isWorker, Offset pos) async {
    // If dragging a client-side dummy preview node, keep position local only
    if (id.endsWith('-node') || !id.contains('-')) return;

    final client = ref.read(ripClientProvider);
    try {
      if (isWorker) {
        await client.updateWorkerPosition(widget.podId, id, pos.dx, pos.dy);
      } else {
        await client.updateAgentPosition(widget.podId, id, pos.dx, pos.dy);
      }
    } catch (_) {}
  }

  void _showPodConfigSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PodConfigSheet(podId: widget.podId, isDark: isDark),
    );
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
        fit: StackFit.expand,
        children: [
          // Slideable PageView between Chats and Agents tabs
          PageView(
            controller: _pageController,
            physics: _currentPageIndex == 1
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            onPageChanged: (index) {
              setState(() => _currentPageIndex = index);
            },
            children: [
              _buildChatsTab(isDark),
              _buildAgentsTab(isDark),
            ],
          ),

          // Floating Top Navigation Bar (Segmented Control)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 0,
            right: 0,
            child: Center(
              child: _buildTopSegmentedControl(isDark),
            ),
          ),

          // App Drawer Toggle Button
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            child: Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu_rounded, color: isDark ? Colors.white : Colors.black87),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          ),

          // Pod Settings / Config Button
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            right: 56,
            child: IconButton(
              icon: Icon(Icons.tune_rounded, color: isDark ? Colors.white : Colors.black87),
              tooltip: 'Configure Pod LLM & Agents',
              onPressed: () => _showPodConfigSheet(context, isDark),
            ),
          ),

          // Close Button
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            right: 16,
            child: IconButton(
              icon: Icon(Icons.close_rounded, color: isDark ? Colors.white : Colors.black87),
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopSegmentedControl(bool isDark) {
    return Container(
      width: 200,
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E26).withOpacity(0.85) : Colors.black.withOpacity(0.06),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.06),
        ),
      ),
      child: Stack(
        children: [
          // Animated sliding pill indicator
          AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: _currentPageIndex == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF32323D) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    )
                  ],
                ),
              ),
            ),
          ),
          // Tab Labels
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _pageController.animateToPage(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
                  },
                  child: Center(
                    child: Text(
                      'Chats',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _currentPageIndex == 0 ? FontWeight.w600 : FontWeight.w500,
                        color: _currentPageIndex == 0
                            ? (isDark ? Colors.white : const Color(0xFF1C1C1E))
                            : (isDark ? Colors.white54 : const Color(0xFF8E8E93)),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _pageController.animateToPage(1, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
                  },
                  child: Center(
                    child: Text(
                      'Agents',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _currentPageIndex == 1 ? FontWeight.w600 : FontWeight.w500,
                        color: _currentPageIndex == 1
                            ? (isDark ? Colors.white : const Color(0xFF1C1C1E))
                            : (isDark ? Colors.white54 : const Color(0xFF8E8E93)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChatsTab(bool isDark) {
    final podThreadAsync = ref.watch(podThreadProvider(widget.podId));
    final podAsync = ref.watch(podDetailsProvider(widget.podId));

    return Column(
      children: [
        Expanded(
          child: podThreadAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.grey)),
            error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.red))),
            data: (threadData) {
              final messages = threadData;
              final podData = podAsync.value ?? {};
              
              final allItems = <Widget>[
                _buildContextBanner(podData, isDark),
              ];
              
              for (final msg in messages) {
                final role = (msg['role'] ?? 'user').toString();
                final content = (msg['content'] ?? '').toString();
                allItems.add(_buildMessageBubble(role == 'user', role, content, isDark));
              }
              
              if (_tempUserMessage.isNotEmpty) {
                allItems.add(_buildMessageBubble(true, 'user', _tempUserMessage, isDark));
              }
              
              if (_streamingStatus.isNotEmpty) {
                allItems.add(_buildMessageBubble(false, 'system', _streamingStatus, isDark));
              } else if (_streamingResponse.isNotEmpty) {
                allItems.add(_buildMessageBubble(false, 'lead', _streamingResponse, isDark));
              }

              return ListView.builder(
                controller: _chatScrollController,
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 68,
                  bottom: 16,
                  left: 16,
                  right: 16,
                ),
                itemCount: allItems.length,
                itemBuilder: (context, idx) => allItems[idx],
              );
            },
          ),
        ),
        _buildComposerBar(isDark),
      ],
    );
  }

  Widget _buildContextBanner(Map<String, dynamic> podData, bool isDark) {
    final goal = podData['goal_description'] as String? ?? 'Feature development goal...';
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16161E) : Colors.white,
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
          const SizedBox(height: 6),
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
      padding: const EdgeInsets.only(bottom: 14),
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
                    ? (isDark ? const Color(0xFF2C2C38) : Colors.white)
                    : (isDark ? const Color(0xFF181820) : const Color(0xFFF2F2F7)),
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
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF14141C) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.bolt_rounded, color: isDark ? Colors.white70 : const Color(0xFF8E8E93)),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (ctx) => DispatchTaskSheet(podId: widget.podId),
                );
              },
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E28) : const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: TextField(
                  controller: _chatController,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                  ),
                  cursorColor: isDark ? Colors.white : Colors.black,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E1E28) : const Color(0xFFF2F2F7),
                    hintText: 'Message or /worker...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white38 : const Color(0xFF8E8E93),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(21),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(21),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(21),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white24 : Colors.black12,
                      ),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: _isSending
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark ? Colors.black : Colors.white,
                          ),
                        )
                      : Icon(
                          Icons.arrow_upward_rounded,
                          size: 18,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgentsTab(bool isDark) {
    final podAgentsAsync = ref.watch(podAgentsProvider(widget.podId));
    final podWorkersAsync = ref.watch(podWorkersProvider(widget.podId));

    return Stack(
      children: [
        InteractiveViewer(
          transformationController: _transformationController,
          constrained: false,
          scaleEnabled: true,
          panEnabled: true,
          minScale: 0.1,
          maxScale: 3.0,
          boundaryMargin: const EdgeInsets.all(2500),
          child: SizedBox(
            width: 2500,
            height: 2500,
            child: Builder(
              builder: (context) {
                final rawAgents = (podAgentsAsync.value ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
                final rawWorkers = (podWorkersAsync.value ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

                // Centered fallback nodes for balanced visual layout if backend yields empty list
                final List<Map<String, dynamic>> agents = rawAgents.isNotEmpty
                    ? rawAgents
                    : [
                        {
                          'id': 'lead-agent-node',
                          'role': 'lead',
                          'name': 'Lead Architect Agent',
                          'ui_position': {'x': 270, 'y': 110},
                        },
                        {
                          'id': 'support-agent-node',
                          'role': 'support',
                          'name': 'Support Supervisor',
                          'ui_position': {'x': 40, 'y': 250},
                        },
                        {
                          'id': 'sales-agent-node',
                          'role': 'sales',
                          'name': 'Sales & Scope Agent',
                          'ui_position': {'x': 500, 'y': 250},
                        },
                      ];

                final List<Map<String, dynamic>> workers = rawWorkers.isNotEmpty
                    ? rawWorkers
                    : [
                        {
                          'id': 'worker-code-node',
                          'subtask': 'Write Feature API Router',
                          'status': 'running',
                          'ui_position': {'x': 40, 'y': 390},
                        },
                        {
                          'id': 'worker-qa-node',
                          'subtask': 'Execute E2E Integration Suite',
                          'status': 'running',
                          'ui_position': {'x': 270, 'y': 390},
                        },
                        {
                          'id': 'worker-audit-node',
                          'subtask': 'Security & Compliance Audit',
                          'status': 'completed',
                          'ui_position': {'x': 500, 'y': 390},
                        },
                      ];

                return SizedBox(
                  width: 2500,
                  height: 2500,
                  child: CustomPaint(
                    painter: _CanvasGridPainter(isDark: isDark),
                    foregroundPainter: _FlowchartPainter(
                      agents: agents,
                      workers: workers,
                      localPositions: _localPositions,
                      isDark: isDark,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ...agents.asMap().entries.map((entry) => _buildNode(
                          id: entry.value['id'].toString(),
                          index: entry.key,
                          title: (entry.value['role'] ?? 'agent').toString().toUpperCase(),
                          subtitle: (entry.value['name'] ?? 'Agent').toString(),
                          icon: (entry.value['role'] == 'support'
                              ? Icons.support_agent_rounded
                              : entry.value['role'] == 'sales'
                                  ? Icons.trending_up_rounded
                                  : Icons.stars_rounded),
                          isDark: isDark,
                          isWorker: false,
                          backendPos: entry.value['ui_position'] as Map<String, dynamic>?,
                        )),
                        ...workers.asMap().entries.map((entry) => _buildNode(
                          id: entry.value['id'].toString(),
                          index: entry.key,
                          title: 'WORKER',
                          subtitle: (entry.value['subtask'] ?? 'Task').toString(),
                          icon: Icons.memory_rounded,
                          isDark: isDark,
                          isWorker: true,
                          backendPos: entry.value['ui_position'] as Map<String, dynamic>?,
                          status: entry.value['status']?.toString(),
                        )),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Floating Zoom Toolbar (Bottom-Left)
        Positioned(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
          left: 24,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1C1C24).withOpacity(0.9) : Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.add_rounded, size: 20),
                  color: isDark ? Colors.white : Colors.black87,
                  tooltip: 'Zoom In',
                  onPressed: _zoomIn,
                ),
                IconButton(
                  icon: const Icon(Icons.remove_rounded, size: 20),
                  color: isDark ? Colors.white : Colors.black87,
                  tooltip: 'Zoom Out',
                  onPressed: _zoomOut,
                ),
                IconButton(
                  icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                  color: isDark ? Colors.white70 : Colors.black54,
                  tooltip: 'Center Flowchart',
                  onPressed: _resetZoom,
                ),
              ],
            ),
          ),
        ),
        // Add Agent Floating Button (Bottom-Right)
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
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ],
    );
  }

  Widget _buildNode({
    required String id,
    required int index,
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
      pos = isWorker 
          ? Offset(40 + (index * 230).toDouble(), 390) 
          : (title.contains('LEAD') ? const Offset(270, 110) : Offset(40 + (index * 230).toDouble(), 250));
      _localPositions[id] = pos;
    }

    final isLead = title.contains('LEAD');
    final accentColor = isLead 
        ? const Color(0xFFF59E0B) 
        : (isWorker ? const Color(0xFF10B981) : const Color(0xFF6366F1));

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
          width: 210,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF181824) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accentColor.withOpacity(isDark ? 0.7 : 0.45),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withOpacity(isDark ? 0.2 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Icon(icon, size: 16, color: accentColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: accentColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (status != null)
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: status == 'completed'
                                  ? const Color(0xFF10B981)
                                  : (isDark ? Colors.white54 : const Color(0xFF8E8E93)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (status == 'running')
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF10B981)),
                    ),
                  if (status == 'completed')
                    const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF10B981)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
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
      ..color = isDark ? Colors.white.withOpacity(0.28) : Colors.black.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    Offset getPos(String id, bool isWorker) {
      if (localPositions.containsKey(id)) return localPositions[id]!;
      final list = isWorker ? workers : agents;
      for (final e in list) {
        if (e['id']?.toString() == id) {
          if (e['ui_position'] != null) {
            final pos = e['ui_position'];
            return Offset((pos['x'] as num).toDouble(), (pos['y'] as num).toDouble());
          }
          break;
        }
      }
      return const Offset(270, 110);
    }

    Map<String, dynamic>? lead;
    for (final a in agents) {
      if (a['role'] == 'lead') {
        lead = Map<String, dynamic>.from(a as Map);
        break;
      }
    }
    if (lead == null && agents.isNotEmpty) {
      lead = Map<String, dynamic>.from(agents.first as Map);
    }
    if (lead == null) return;

    final leadPos = getPos(lead['id'].toString(), false);
    final start = Offset(leadPos.dx + 105, leadPos.dy + 80);

    for (final a in agents) {
      if (a['id'] == lead['id']) continue;
      final aPos = getPos(a['id'].toString(), false);
      final end = Offset(aPos.dx + 105, aPos.dy);

      final path = Path();
      path.moveTo(start.dx, start.dy);
      path.cubicTo(start.dx, start.dy + 40, end.dx, end.dy - 40, end.dx, end.dy);
      canvas.drawPath(path, paint);
    }

    for (final w in workers) {
      final wPos = getPos(w['id'].toString(), true);
      final end = Offset(wPos.dx + 105, wPos.dy);

      final path = Path();
      path.moveTo(start.dx, start.dy);
      path.cubicTo(start.dx, start.dy + 50, end.dx, end.dy - 50, end.dx, end.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _CanvasGridPainter extends CustomPainter {
  final bool isDark;

  _CanvasGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;

    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PodConfigSheet extends ConsumerStatefulWidget {
  final String podId;
  final bool isDark;

  const _PodConfigSheet({required this.podId, required this.isDark});

  @override
  ConsumerState<_PodConfigSheet> createState() => _PodConfigSheetState();
}

class _PodConfigSheetState extends ConsumerState<_PodConfigSheet> {
  String _selectedProvider = 'google';
  String _selectedModel = 'gemini-2.5-flash';
  String? _selectedLeadAgentId;
  bool _isSaving = false;

  final Map<String, List<String>> _providerModels = {
    'google': ['gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-1.5-pro'],
    'openai': ['gpt-4o', 'gpt-4o-mini', 'o1-mini'],
    'anthropic': ['claude-3-5-sonnet', 'claude-3-haiku', 'claude-3-opus'],
  };

  @override
  void initState() {
    super.initState();
    final configAsync = ref.read(podConfigProvider(widget.podId));
    configAsync.whenData((config) {
      if (mounted) {
        setState(() {
          _selectedProvider = config['llm_provider'] ?? 'google';
          _selectedModel = config['llm_model'] ?? 'gemini-2.5-flash';
          _selectedLeadAgentId = config['lead_agent_id'];
        });
      }
    });
  }

  Future<void> _saveConfig() async {
    setState(() => _isSaving = true);
    try {
      final client = ref.read(ripClientProvider);
      await client.updatePodConfig(
        widget.podId,
        llmProvider: _selectedProvider,
        llmModel: _selectedModel,
        leadAgentId: _selectedLeadAgentId,
      );
      ref.invalidate(podConfigProvider(widget.podId));
      ref.invalidate(podAgentsProvider(widget.podId));
      ref.invalidate(podDetailsProvider(widget.podId));

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pod LLM & Agent Pool configuration saved!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save config: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customAgentsAsync = ref.watch(customAgentsListProvider);
    final agentsList = customAgentsAsync.value ?? [];

    final llmConfigsAsync = ref.watch(gatewayLlmConfigsProvider);
    final dbLlmConfigs = llmConfigsAsync.value ?? [];

    final isDark = widget.isDark;
    final cardBg = isDark ? const Color(0xFF1A1A22) : const Color(0xFFF4F4F6);
    final inputBg = isDark ? const Color(0xFF121218) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14141A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.tune_rounded, color: isDark ? Colors.white : Colors.black87, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pod Setup & LLM Config',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                      ),
                    ),
                    Text(
                      'Configure models and lead personas for this pod',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.key_rounded, size: 20, color: isDark ? Colors.white70 : Colors.black54),
                tooltip: 'Manage LLM Keys',
                onPressed: () => context.push('/llm-settings'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Section Card 1: Registered DB Configs
          if (dbLlmConfigs.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'REGISTERED LLM POOL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: dbLlmConfigs.any((c) => c['provider'] == _selectedProvider && c['model'] == _selectedModel)
                        ? dbLlmConfigs.firstWhere((c) => c['provider'] == _selectedProvider && c['model'] == _selectedModel)['id']?.toString()
                        : (dbLlmConfigs.first['id']?.toString() ?? ''),
                    dropdownColor: isDark ? const Color(0xFF1A1A24) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13.5),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: dbLlmConfigs.map((cfg) {
                      final id = cfg['id']?.toString() ?? '';
                      final name = cfg['name']?.toString() ?? '${cfg['provider']} - ${cfg['model']}';
                      final modelStr = cfg['model']?.toString() ?? '';
                      return DropdownMenuItem<String>(
                        value: id,
                        child: Text('$name ($modelStr)', overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        final match = dbLlmConfigs.firstWhere((c) => c['id']?.toString() == val, orElse: () => dbLlmConfigs.first);
                        setState(() {
                          _selectedProvider = match['provider']?.toString() ?? 'google';
                          _selectedModel = match['model']?.toString() ?? 'gemini-2.5-flash';
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Section Card 2: Provider & Model Selectors
          Builder(builder: (context) {
            final availableProviders = ['google', 'openai', 'anthropic', 'ollama'];
            if (!availableProviders.contains(_selectedProvider)) {
              availableProviders.add(_selectedProvider);
            }

            final currentModelOptions = List<String>.from(_providerModels[_selectedProvider] ?? []);
            if (!currentModelOptions.contains(_selectedModel)) {
              currentModelOptions.add(_selectedModel);
            }

            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LLM PROVIDER & MODEL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedProvider,
                    dropdownColor: isDark ? const Color(0xFF1A1A24) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13.5),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: availableProviders.map((p) {
                      final label = p == 'google'
                          ? 'Google Gemini'
                          : p == 'openai'
                              ? 'OpenAI GPT'
                              : p == 'anthropic'
                                  ? 'Anthropic Claude'
                                  : p.toUpperCase();
                      return DropdownMenuItem(value: p, child: Text(label, overflow: TextOverflow.ellipsis));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedProvider = val;
                          _selectedModel = _providerModels[val]?.first ?? 'gemini-2.5-flash';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedModel,
                    dropdownColor: isDark ? const Color(0xFF1A1A24) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13.5),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: currentModelOptions
                        .map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedModel = val);
                    },
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),

          // Section Card 3: Lead Agent Persona Selector
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LEAD AGENT PERSONA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  isExpanded: true,
                  value: _selectedLeadAgentId,
                  dropdownColor: isDark ? const Color(0xFF1A1A24) : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13.5),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Default Lead Architect', overflow: TextOverflow.ellipsis)),
                    ...agentsList.map((a) => DropdownMenuItem<String?>(
                          value: a['id']?.toString(),
                          child: Text('${a['name']} (${a['role']})', overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (val) => setState(() => _selectedLeadAgentId = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Action Buttons Row (Cancel & Save)
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isSaving ? null : _saveConfig,
                    child: _isSaving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isDark ? Colors.black : Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Configuration',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
