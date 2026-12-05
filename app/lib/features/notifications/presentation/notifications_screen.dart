import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../summary/presentation/summary_card.dart';
import '../data/daily_digest.dart';
import '../data/notification_store.dart';
import '../data/system_notifier.dart';
import '../domain/app_notification.dart';
import 'report_note.dart';

/// The bell: Daily reports as sticky notes, today's (live, so far) first,
/// then each evening's report, newest first. Tap a note to read it all.
/// Opening the page marks everything read; what was new this time keeps its
/// dot until the page is left.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Unread when the page opened (shown with a dot this visit).
  Set<String>? _newIds;

  Future<void> _allowPopUps() async {
    await ref.read(systemNotifierProvider).askPermission();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final notifications = ref.watch(notificationsProvider).value;
    if (notifications != null && _newIds == null) {
      _newIds = {
        for (final n in notifications)
          if (!n.read) n.id,
      };
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(notificationsProvider.notifier).markAllRead(),
      );
    }
    final popUps = ref.watch(systemNotifierProvider);
    final now = ref.watch(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    // Today has its live note; an evening report for today (after 7 pm)
    // would say the same thing.
    final past = [
      for (final n in notifications ?? const <AppNotification>[])
        if (n.day.isBefore(today)) n,
    ];

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.xxl),
        children: [
          ScreenHeader(
            title: l10n.dailyReportsTitle,
            subtitle: l10n.dailyReportsSubtitle,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (popUps.isSupported && popUps.canAsk) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.lg,
                      AppSpace.md,
                      AppSpace.sm,
                      AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.fill,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.popUpOffer, style: text.bodyMedium),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _allowPopUps,
                            child: Text(l10n.allowPopUps),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                ],
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpace.md,
                  crossAxisSpacing: AppSpace.md,
                  childAspectRatio: 0.92,
                  children: [
                    const SummaryCard(),
                    for (final n in past)
                      ReportNote(
                        report: DailyReport(
                          day: n.day,
                          label: reportLabel(l10n, n.day, today),
                          body: n.body,
                          tips: n.tips,
                          footer: n.byAi
                              ? l10n.writtenByAiShort
                              : l10n.summaryOnDevice,
                          isNew: _newIds?.contains(n.id) ?? false,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
