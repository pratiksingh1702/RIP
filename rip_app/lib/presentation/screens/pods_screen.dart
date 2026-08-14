import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rip_app/core/api/rip_client.dart';
import 'package:rip_app/core/design/design.dart';
import 'package:rip_app/presentation/providers/connection_provider.dart';
import 'package:rip_app/presentation/providers/pod_provider.dart';
import 'package:rip_app/presentation/providers/project_provider.dart';
import 'package:rip_app/presentation/widgets/common/rip_button.dart';
import 'package:rip_app/presentation/widgets/sidebar/app_drawer.dart';
import 'pod_detail_screen.dart';


class PodsScreen extends ConsumerStatefulWidget {
  const PodsScreen({super.key});

  @override
  ConsumerState<PodsScreen> createState() => _PodsScreenState();
}

class _PodsScreenState extends ConsumerState<PodsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  double _headerT = 0.0;
  String _selectedTab = 'pods'; // 'pods', 'inbox'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    final nextHeaderT = (offset / 80.0).clamp(0.0, 1.0);
    if ((nextHeaderT - _headerT).abs() > 0.02) {
      setState(() => _headerT = nextHeaderT);
    }
  }

  void _showCreatePodDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final goalCtrl = TextEditingController();
    final spendCtrl = TextEditingController(text: '5.0');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final cardBgColor = isDark ? const Color(0xFF14141A) : Colors.white;
        final textColor = isDark ? Colors.white : AppColors.textPrimary;
        final mutedColor = isDark ? Colors.white60 : AppColors.textSecondary;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF22222E) : const Color(0xFFEFEFF5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.add_location_alt_rounded, size: 20, color: isDark ? Colors.white70 : Colors.black87),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create RIP Pod Workspace',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Spin up an isolated engineering pod for a dedicated task.',
                            style: TextStyle(fontSize: 12, color: mutedColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 1-Click Presets Header
                  Row(
                    children: [
                      const Icon(Icons.flash_on_rounded, size: 14, color: Color(0xFF818CF8)),
                      const SizedBox(width: 4),
                      Text('1-Click Presets:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: mutedColor)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.rocket_launch_rounded, size: 13, color: Color(0xFF6366F1)),
                        label: const Text('Feature Dev', style: TextStyle(fontSize: 10.5)),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                        onPressed: () {
                          nameCtrl.text = 'Feature: New Feature';
                          goalCtrl.text = 'Develop feature end-to-end with unit tests.';
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.bug_report_rounded, size: 13, color: Color(0xFFF59E0B)),
                        label: const Text('Bug Hunter', style: TextStyle(fontSize: 10.5)),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                        onPressed: () {
                          nameCtrl.text = 'BugFix: Resolve Issue';
                          goalCtrl.text = 'Identify root cause of bug and apply patch.';
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.auto_fix_high_rounded, size: 13, color: Color(0xFF10B981)),
                        label: const Text('Refactorer', style: TextStyle(fontSize: 10.5)),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                        onPressed: () {
                          nameCtrl.text = 'Refactor: Clean Architecture';
                          goalCtrl.text = 'Clean up code smells and optimize context depth.';
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.verified_user_rounded, size: 13, color: Color(0xFFEC4899)),
                        label: const Text('Test Auditor', style: TextStyle(fontSize: 10.5)),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                        onPressed: () {
                          nameCtrl.text = 'Tests: Suite Generator';
                          goalCtrl.text = 'Generate unit & widget tests for codebase coverage.';
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Pod Name (e.g. Stripe Webhook Handler)',
                      hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                      filled: true,
                      fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),

                  const SizedBox(height: 12),
                  TextField(
                    controller: goalCtrl,
                    maxLines: 2,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Goal Description (e.g. Implement webhook signature verification & idempotency)',
                      hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                      filled: true,
                      fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: spendCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Budget Limit (\$ USD)',
                      hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                      filled: true,
                      fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel', style: TextStyle(color: mutedColor)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RipButton.primary(
                          label: 'Create Pod',
                          onPressed: () async {
                            if (nameCtrl.text.trim().isEmpty) return;
                            HapticFeedback.selectionClick();
                            try {
                              final client = ref.read(ripClientProvider);
                              final projectId = ref.read(activeProjectIdProvider);
                              final spend = double.tryParse(spendCtrl.text.trim()) ?? 5.0;

                              await client.createPod(
                                name: nameCtrl.text.trim(),
                                goalDescription: goalCtrl.text.trim(),
                                projectId: projectId,
                                spendLimitUsd: spend,
                              );

                              ref.invalidate(podsListProvider);
                            } catch (_) {}
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openPodChatBottomSheet(String podId, String podName) {
    final msgCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final cardBgColor = isDark ? const Color(0xFF14141A) : Colors.white;
        final textColor = isDark ? Colors.white : AppColors.textPrimary;
        final mutedColor = isDark ? Colors.white60 : AppColors.textSecondary;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.8,
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Consumer(
              builder: (context, ref, child) {
                final threadAsync = ref.watch(podThreadProvider(podId));

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF22222E) : const Color(0xFFEFEFF5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.hub_rounded, size: 18, color: isDark ? Colors.white70 : Colors.black87),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  podName,
                                  style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Standing Lead Agent Thread',
                                  style: TextStyle(color: mutedColor, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close_rounded, size: 20, color: mutedColor),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06)),
                      const SizedBox(height: 10),
                      Expanded(
                        child: threadAsync.when(
                          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          error: (e, s) => Center(
                            child: Text('Error loading thread: $e', style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                          ),
                          data: (messages) {
                            if (messages.isEmpty) {
                              return Center(
                                child: Text('No thread messages yet. Ask the Lead Agent to start!',
                                    style: TextStyle(fontSize: 12, color: mutedColor)),
                              );
                            }
                            return ListView.builder(
                              itemCount: messages.length,
                              itemBuilder: (context, idx) {
                                final msg = messages[idx] as Map<String, dynamic>;
                                final role = (msg['role'] ?? 'user').toString();
                                final content = (msg['content'] ?? '').toString();
                                final isUser = role == 'user';

                                return Container(
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isUser
                                        ? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05))
                                        : (isDark ? const Color(0xFF1F1F28) : const Color(0xFFF3F4F6)),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
                                            size: 13,
                                            color: isUser ? (isDark ? Colors.white70 : Colors.black87) : AppColors.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            role.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: isUser ? mutedColor : AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      SelectableText(
                                        content,
                                        style: TextStyle(fontSize: 12.5, color: textColor),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: msgCtrl,
                              style: TextStyle(fontSize: 13, color: textColor),
                              decoration: InputDecoration(
                                hintText: 'Message Lead Agent...',
                                hintStyle: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.black38),
                                filled: true,
                                fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.send_rounded, size: 20),
                            color: AppColors.primary,
                            onPressed: () async {
                              final txt = msgCtrl.text.trim();
                              if (txt.isEmpty) return;
                              msgCtrl.clear();
                              HapticFeedback.selectionClick();
                              try {
                                final client = ref.read(ripClientProvider);
                                await client.sendPodMessage(podId, txt);
                                ref.invalidate(podThreadProvider(podId));
                              } catch (_) {}
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0D0D12) : const Color(0xFFF8F9FA);
    final cardBgColor = isDark ? const Color(0xFF14141A) : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final mutedTextColor = isDark ? Colors.white54 : AppColors.textSecondary;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final podsAsync = ref.watch(podsListProvider);
    final inboxAsync = ref.watch(podApprovalsInboxProvider);

    final podsList = podsAsync.asData?.value ?? [];
    final inboxList = inboxAsync.asData?.value ?? [];

    final filteredPods = podsList.where((pod) {
      if (_searchQuery.isEmpty) return true;
      final name = (pod['name'] ?? '').toString().toLowerCase();
      final goal = (pod['goal_description'] ?? '').toString().toLowerCase();
      final branch = (pod['branch_name'] ?? '').toString().toLowerCase();
      final q = _searchQuery.toLowerCase();
      return name.contains(q) || goal.contains(q) || branch.contains(q);
    }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      drawerEdgeDragWidth: MediaQuery.sizeOf(context).width * 0.4,
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // 1. BACKGROUND BASE COLOR CANVAS
          ColoredBox(color: bgColor),

          // 2. INFINITE SCROLLABLE SINGLE BODY CONTENT
          SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.fromLTRB(
              16,
              topPadding + 76,
              16,
              bottomPadding + 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- SECTION 1: STATS & OVERVIEW METRICS ROW ---
                _SectionLabel(title: 'FEATURE POD WORKSPACE TELEMETRY', isDark: isDark),
                const SizedBox(height: 10),
                _buildOverviewMetricsCard(podsList, inboxList, isDark, cardBgColor, textColor, mutedTextColor),
                const SizedBox(height: 20),

                // --- SECTION 2: SEARCH & FILTER TABS BAR ---
                _buildSearchAndFilterHeader(isDark, cardBgColor, textColor, mutedTextColor, inboxList.length),
                const SizedBox(height: 14),

                // --- SECTION 3: CONTENT LIST (PODS OR APPROVAL INBOX) ---
                if (_selectedTab == 'pods') ...[
                  _SectionLabel(title: 'ACTIVE & DISPOSABLE PODS (${filteredPods.length})', isDark: isDark),
                  const SizedBox(height: 10),
                  if (podsAsync.isLoading)
                    const SizedBox(
                      height: 140,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  else if (podsAsync.hasError)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Error loading pods: ${podsAsync.error}',
                        style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13),
                      ),
                    )
                  else if (filteredPods.isEmpty)
                    _buildEmptyPodsState(isDark, cardBgColor, textColor, mutedTextColor)
                  else
                    ...filteredPods.map((pod) => _buildPodCard(pod as Map<String, dynamic>, isDark, cardBgColor, textColor, mutedTextColor)),
                ] else ...[
                  _SectionLabel(title: 'CROSS-POD APPROVAL INBOX (${inboxList.length})', isDark: isDark),
                  const SizedBox(height: 10),
                  if (inboxAsync.isLoading)
                    const SizedBox(
                      height: 140,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  else if (inboxAsync.hasError)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Error loading approval inbox: ${inboxAsync.error}',
                        style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13),
                      ),
                    )
                  else if (inboxList.isEmpty)
                    _buildEmptyInboxState(isDark, cardBgColor, textColor, mutedTextColor)
                  else
                    ...inboxList.map((item) => _buildHunkReviewCard(item as Map<String, dynamic>, isDark, cardBgColor, textColor, mutedTextColor)),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),

          // 3. TOP FADE GRADIENT OVERLAY
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topPadding + 110,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      bgColor,
                      bgColor.withValues(alpha: 0.85),
                      bgColor.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // 4. BOTTOM FADE GRADIENT OVERLAY
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: bottomPadding + 70,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      bgColor,
                      bgColor.withValues(alpha: 0.85),
                      bgColor.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // 5. SEPARATED FLOATING GLASSMORPHIC TOP HEADER BAR
          Builder(
            builder: (headerCtx) => _PodsGlassHeader(
              progress: _headerT,
              isDark: isDark,
              activeCount: podsList.length,
              inboxCount: inboxList.length,
              onDrawerTap: () {
                HapticFeedback.selectionClick();
                Scaffold.of(headerCtx).openDrawer();
              },
              onCreateTap: () => _showCreatePodDialog(context),
              onRefreshTap: () {
                HapticFeedback.selectionClick();
                ref.invalidate(podsListProvider);
                ref.invalidate(podApprovalsInboxProvider);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewMetricsCard(
    List<dynamic> podsList,
    List<dynamic> inboxList,
    bool isDark,
    Color cardBgColor,
    Color textColor,
    Color mutedTextColor,
  ) {
    double totalSpend = 0.0;
    double totalLimit = 0.0;
    int pausedPods = 0;

    for (final p in podsList) {
      if (p is Map<String, dynamic>) {
        totalSpend += (p['spend_to_date_usd'] as num?)?.toDouble() ?? 0.0;
        totalLimit += (p['spend_limit_usd'] as num?)?.toDouble() ?? 5.0;
        if (p['status'] == 'paused') pausedPods++;
      }
    }

    final spendRatio = totalLimit > 0 ? (totalSpend / totalLimit).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget Spend & Pod Allocation',
                    style: TextStyle(fontSize: 12, color: mutedTextColor, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '\$${totalSpend.toStringAsFixed(3)}',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '/ \$${totalLimit.toStringAsFixed(2)} USD',
                        style: TextStyle(fontSize: 12, color: mutedTextColor, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${podsList.length} Active Pods',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: mutedTextColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: spendRatio,
              minHeight: 6,
              backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation<Color>(
                spendRatio > 0.8 ? const Color(0xFFF59E0B) : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CompactMetricTile(
                  title: 'ACTIVE PODS',
                  value: '${podsList.length}',
                  subtitle: '$pausedPods Paused Cap',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactMetricTile(
                  title: 'APPROVAL INBOX',
                  value: '${inboxList.length}',
                  subtitle: 'Pending Diffs',
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterHeader(
    bool isDark,
    Color cardBgColor,
    Color textColor,
    Color mutedTextColor,
    int inboxCount,
  ) {
    return Column(
      children: [
        // Search Input Bar
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
            ),
          ),
          child: Center(
            child: TextField(
              controller: _searchController,
              style: TextStyle(fontSize: 13, color: textColor),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search pods by name, goal, or branch...',
                hintStyle: TextStyle(fontSize: 12, color: mutedTextColor),
                prefixIcon: Icon(Icons.search_rounded, size: 18, color: mutedTextColor),
                prefixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 0),
                suffixIcon: _searchController.text.isNotEmpty
                    ? InkWell(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Icon(Icons.clear_rounded, size: 16, color: mutedTextColor),
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(minWidth: 26, minHeight: 0),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Filter Tabs Row
        Row(
          children: [
            Expanded(
              child: _TabButton(
                label: 'Active Pods',
                icon: Icons.dns_rounded,
                isSelected: _selectedTab == 'pods',
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedTab = 'pods');
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TabButton(
                label: 'Approval Inbox',
                icon: Icons.rate_review_rounded,
                badgeCount: inboxCount,
                isSelected: _selectedTab == 'inbox',
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedTab = 'inbox');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyPodsState(bool isDark, Color cardBgColor, Color textColor, Color mutedColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.dns_outlined, size: 36, color: mutedColor),
          ),
          const SizedBox(height: 14),
          Text(
            'No Active Feature Pods',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 6),
          Text(
            'Spin up a disposable Pod with isolated scope, budget limit, and git branch.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: mutedColor),
          ),
          const SizedBox(height: 18),
          RipButton.primary(
            label: 'Create Feature Pod',
            icon: const Icon(Icons.add_rounded, size: 16),
            onPressed: () => _showCreatePodDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyInboxState(bool isDark, Color cardBgColor, Color textColor, Color mutedColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline_rounded, size: 36, color: Color(0xFF22C55E)),
          ),
          const SizedBox(height: 14),
          Text(
            'All Code Diffs Reviewed',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 6),
          Text(
            'No pending hunk reviews across active feature Pods.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: mutedColor),
          ),
        ],
      ),
    );
  }

  Widget _buildPodCard(
    Map<String, dynamic> pod,
    bool isDark,
    Color cardBgColor,
    Color textColor,
    Color mutedColor,
  ) {
    final podId = pod['id'] ?? '';
    final name = pod['name'] ?? 'Unnamed Pod';
    final goal = pod['goal_description'] ?? 'No goal set';
    final branch = pod['branch_name'] ?? 'agent/branch';
    final status = (pod['status'] ?? 'active').toString();
    final spend = (pod['spend_to_date_usd'] as num?)?.toDouble() ?? 0.0;
    final limit = (pod['spend_limit_usd'] as num?)?.toDouble() ?? 5.0;
    final isPaused = status == 'paused';

    final statusColor = isPaused
        ? const Color(0xFFF59E0B)
        : (status == 'archived' ? Colors.grey : const Color(0xFF22C55E));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPaused
              ? statusColor.withValues(alpha: 0.5)
              : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF22222E) : const Color(0xFFEFEFF5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.hub_rounded,
                    color: isDark ? Colors.white70 : Colors.black87,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: textColor,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        goal,
                        style: TextStyle(fontSize: 12, color: mutedColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4), width: 0.8),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Branch Pill
            Row(
              children: [
                Icon(Icons.account_tree_outlined, size: 14, color: mutedColor),
                const SizedBox(width: 6),
                Text(
                  branch,
                  style: TextStyle(fontSize: 11.5, fontFamily: 'monospace', color: isDark ? Colors.white70 : Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Budget Spend Meter
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Spend Meter', style: TextStyle(fontSize: 11, color: mutedColor)),
                    Text(
                      '\$${spend.toStringAsFixed(3)} / \$${limit.toStringAsFixed(2)} USD',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: limit > 0 ? (spend / limit).clamp(0.0, 1.0) : 0.0,
                    minHeight: 5,
                    backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      (spend / limit) > 0.8 ? const Color(0xFFF59E0B) : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06)),
            const SizedBox(height: 10),

            // Action Buttons
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PodDetailScreen(podId: podId),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune_rounded, size: 14),
                  label: const Text('Manage Pod & Lead', style: TextStyle(fontSize: 11.5)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: Color(0xFF6366F1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    foregroundColor: const Color(0xFF818CF8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _openPodChatBottomSheet(podId, name);
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
                  label: const Text('Thread Chat', style: TextStyle(fontSize: 11.5)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: isDark ? Colors.white24 : Colors.black26),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    foregroundColor: textColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.archive_outlined, size: 18, color: mutedColor),
                  tooltip: 'Archive Pod',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    try {
                      final client = ref.read(ripClientProvider);
                      await client.archivePod(podId);
                      ref.invalidate(podsListProvider);
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );

  }

  Widget _buildHunkReviewCard(
    Map<String, dynamic> item,
    bool isDark,
    Color cardBgColor,
    Color textColor,
    Color mutedColor,
  ) {
    final hunkId = item['hunk_id'] ?? '';
    final podId = item['pod_id'] ?? '';
    final podName = item['pod_name'] ?? 'Pod';
    final filePath = item['file_path'] ?? 'file.py';
    final hunkDiff = item['hunk_diff'] ?? '';
    final reasoning = item['reasoning'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    podName,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    filePath,
                    style: TextStyle(fontSize: 12, fontFamily: 'monospace', fontWeight: FontWeight.bold, color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (reasoning.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(reasoning, style: TextStyle(fontSize: 12, color: mutedColor)),
            ],
            const SizedBox(height: 10),

            // Code Hunk Preview Container
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF09090D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  hunkDiff,
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF4ADE80)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    try {
                      final client = ref.read(ripClientProvider);
                      await client.reviewHunk(podId, hunkId, 'accepted');
                      ref.invalidate(podApprovalsInboxProvider);
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.check_rounded, size: 14),
                  label: const Text('Accept Hunk', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    try {
                      final client = ref.read(ripClientProvider);
                      await client.reviewHunk(podId, hunkId, 'rejected');
                      ref.invalidate(podApprovalsInboxProvider);
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.close_rounded, size: 14),
                  label: const Text('Reject Hunk', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: const BorderSide(color: Color(0xFFEF4444)),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// HELPER WIDGETS MATCHING PROFILE & PROJECTS SCREEN COMPONENTS
// ============================================================================

class _PodsGlassHeader extends StatelessWidget {
  final double progress;
  final bool isDark;
  final int activeCount;
  final int inboxCount;
  final VoidCallback onDrawerTap;
  final VoidCallback onCreateTap;
  final VoidCallback onRefreshTap;

  const _PodsGlassHeader({
    required this.progress,
    required this.isDark,
    required this.activeCount,
    required this.inboxCount,
    required this.onDrawerTap,
    required this.onCreateTap,
    required this.onRefreshTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bgColor = isDark ? const Color(0xFF0D0D12) : const Color(0xFFF8F9FA);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 16 * progress,
            sigmaY: 16 * progress,
          ),
          child: Container(
            height: topPadding + 60,
            padding: EdgeInsets.fromLTRB(12, topPadding + 4, 12, 8),
            decoration: BoxDecoration(
              color: bgColor.withValues(alpha: 0.7 * progress + 0.1),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08 * progress)
                      : Colors.black.withValues(alpha: 0.06 * progress),
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.menu_rounded,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    size: 20,
                  ),
                  onPressed: onDrawerTap,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RIP FEATURE PODS',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '$activeCount Pods • $inboxCount Reviews Pending',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white54 : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh_rounded, size: 20, color: isDark ? Colors.white70 : Colors.black87),
                  onPressed: onRefreshTap,
                  tooltip: 'Refresh Pods',
                ),
                const SizedBox(width: 4),
                ElevatedButton.icon(
                  onPressed: onCreateTap,
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: const Text('New Pod', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF22222E) : Colors.black,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final bool isDark;

  const _SectionLabel({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.6,
        color: isDark ? Colors.white54 : AppColors.textSecondary,
      ),
    );
  }
}

class _CompactMetricTile extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final bool isDark;

  const _CompactMetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF1A1A24) : const Color(0xFFF3F4F6);
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final mutedColor = isDark ? Colors.white54 : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.4, color: mutedColor),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 10.5, color: mutedColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final int? badgeCount;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.icon,
    this.badgeCount,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white : Colors.black)
              : (isDark ? const Color(0xFF14141A) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? Colors.white70 : Colors.black87),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
            if (badgeCount != null && badgeCount! > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? Colors.black26 : Colors.white24)
                      : const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? (isDark ? Colors.black : Colors.white) : Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
