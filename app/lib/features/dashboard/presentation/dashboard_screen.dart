import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/files/stored_file_repository.dart';
import '../../../core/money/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../../invoices/data/invoice_repository.dart';
import '../../onboarding/presentation/home_tour.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../payments/presentation/payment_labels.dart';
import '../../reminders/presentation/debt_nudge.dart';
import '../../voice/presentation/voice_sheet.dart';
import 'stat_card.dart';
import 'unfinished_slip.dart';

/// Home: greeting, shortcut tiles, today's numbers with trends, recent
/// invoices, and "Create an invoice" pinned at the bottom (with any
/// unfinished invoice clipped above it).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  /// Speak opens the voice sheet over the home screen; the items it finds
  /// become a new invoice, opened so the trader can add the customer.
  Future<void> _speak(BuildContext context) async {
    final result = await showVoiceSheet(context);
    if (result != null && context.mounted) {
      context.push(Routes.editInvoice(result.invoiceId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final business = ref.watch(currentBusinessProvider).value;
    final recent = ref.watch(recentInvoicesProvider).value ?? const [];
    final unfinished = ref.watch(unfinishedInvoicesProvider).value ?? const [];
    final stats =
        ref.watch(dashboardStatsProvider).value ?? DashboardStats.empty;
    final photoId = business?.storefrontImagePath;
    final photo = photoId == null
        ? null
        : ref.watch(storedFileBytesProvider(photoId)).value;

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l10n.greetingMorning
        : hour < 17
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;

    return Scaffold(
      body: HomeTour(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.lg,
              AppSpace.page,
              AppSpace.xxl,
            ),
            children: [
              // Top line: greeting left; bell, menu and picture right
              // (48px circles, 8px apart). The business name gets the
              // full width below it.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      greeting,
                      style: text.bodyLarge?.copyWith(
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  NotificationBell(key: HomeTourKeys.bell),
                  const SizedBox(width: AppSpace.sm),
                  IconButton(
                    key: HomeTourKeys.menu,
                    style: homeIconButtonStyle,
                    tooltip: l10n.settings,
                    icon: const Icon(Symbols.menu),
                    onPressed: () => context.push(Routes.settings),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Semantics(
                    button: true,
                    label: l10n.businessProfile,
                    child: GestureDetector(
                      onTap: () => context.push(Routes.businessProfile),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.brandSoft,
                        foregroundImage: photo == null
                            ? null
                            : MemoryImage(photo),
                        child: Text(
                          (business?.name.characters.firstOrNull ?? '')
                              .toUpperCase(),
                          style: text.titleMedium?.copyWith(
                            color: AppColors.brandDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              Text(
                business?.name ?? l10n.appTitle,
                style: text.headlineMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpace.sm),
              const _SyncStatusLine(),
              // Unfinished invoice, clipped on like a note: part of the page
              // (scrolls with it), so it never covers anything.
              if (unfinished.isNotEmpty) ...[
                const SizedBox(height: AppSpace.lg),
                UnfinishedSlip(drafts: unfinished),
              ],
              const DebtNudge(),
              const SizedBox(height: AppSpace.xxl),
              SectionTitle(l10n.shortcuts),
              // Same 12px gap as between the Today cards.
              Row(
                children: [
                  _Shortcut(
                    key: HomeTourKeys.speak,
                    icon: Symbols.mic,
                    label: l10n.speak,
                    onTap: () => _speak(context),
                  ),
                  const SizedBox(width: AppSpace.md),
                  _Shortcut(
                    key: HomeTourKeys.products,
                    icon: Symbols.inventory_2,
                    label: l10n.products,
                    onTap: () => context.push(Routes.products),
                  ),
                  const SizedBox(width: AppSpace.md),
                  _Shortcut(
                    icon: Symbols.group,
                    label: l10n.customers,
                    onTap: () => context.push(Routes.customers),
                  ),
                  const SizedBox(width: AppSpace.md),
                  // The business is a tap away on the picture at the top.
                  _Shortcut(
                    icon: Symbols.bar_chart,
                    label: l10n.reports,
                    onTap: () => context.push(Routes.reports),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xxl),
              SectionTitle(l10n.today),
              // Equal-height cards even when one label wraps.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: StatCard(
                        label: l10n.todaySales,
                        value: stats.today,
                        delta: stats.today - stats.yesterday,
                        meaning: TrendMeaning.upIsGood,
                        trendText: _trendText(
                          l10n,
                          stats.today - stats.yesterday,
                        ),
                        history: stats.salesByDay,
                        historyLabel: l10n.last7Days,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: StatCard(
                        key: HomeTourKeys.owed,
                        label: l10n.outstandingDebts,
                        value: stats.owedNow,
                        delta: stats.owedNow - stats.owedAtStartOfToday,
                        meaning: TrendMeaning.upIsBad,
                        onTap: () => context.push(Routes.debts),
                        trendText: _trendText(
                          l10n,
                          stats.owedNow - stats.owedAtStartOfToday,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxl),
              SectionTitle(l10n.recentInvoices),
              if (recent.isEmpty)
                Row(
                  children: [
                    const IconTile(icon: Symbols.receipt_long),
                    const SizedBox(width: AppSpace.lg),
                    Expanded(
                      child: Text(l10n.noInvoicesYet, style: text.bodyMedium),
                    ),
                  ],
                )
              else
                GroupCard(
                  children: [for (final s in recent) _RecentInvoiceRow(s)],
                ),
            ],
          ),
        ),
      ),
      // The app's main action, pinned in thumb reach.
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: () => context.push(Routes.newInvoice),
          child: Text(l10n.createInvoice),
        ),
      ),
    );
  }
}

String _trendText(AppLocalizations l10n, Money delta) {
  if (delta.kobo > 0) return l10n.moreThanYesterday(delta.format());
  if (delta.kobo < 0) {
    return l10n.lessThanYesterday(Money(-delta.kobo).format());
  }
  return l10n.sameAsYesterday;
}

/// Small reassurance that records are safe (or will be once online).
class _SyncStatusLine extends ConsumerWidget {
  const _SyncStatusLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(syncControllerProvider);
    final (IconData icon, Color color, String label) = switch (status) {
      SyncStatus(phase: SyncPhase.disabled) => (
        Symbols.smartphone,
        AppColors.inkSecondary,
        '',
      ),
      SyncStatus(online: false) => (
        Symbols.cloud_off,
        AppColors.inkSecondary,
        l10n.syncOffline,
      ),
      SyncStatus(phase: SyncPhase.upToDate) => (
        Symbols.cloud_done,
        AppColors.brand,
        l10n.syncUpToDate,
      ),
      SyncStatus(phase: SyncPhase.syncing) => (
        Symbols.cloud_upload,
        AppColors.inkSecondary,
        l10n.syncSyncing,
      ),
      SyncStatus(phase: SyncPhase.failed) => (
        Symbols.cloud_sync,
        AppColors.inkSecondary,
        l10n.syncFailed,
      ),
      SyncStatus(:final pending) => (
        Symbols.cloud_upload,
        AppColors.inkSecondary,
        l10n.syncPending(pending),
      ),
    };
    if (label.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        Icon(icon, size: 18, fill: 1, color: color),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  static const height = 64.0;

  /// One short rectangle (four share the row with 12px gaps): icon and
  /// label inside, a single ripple over the whole tile (the grey colour
  /// lives on the Material so the ink shows on top).
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: height,
        child: Material(
          color: AppColors.fill,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.xs,
                vertical: AppSpace.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, fill: 1, weight: 500),
                  const SizedBox(height: AppSpace.xs),
                  // Shrinks long labels ("Customers") instead of cutting them.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentInvoiceRow extends StatelessWidget {
  const _RecentInvoiceRow(this.summary);

  final InvoiceSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final invoice = summary.invoice;
    final customer = summary.customer;
    final name = customer == null || customer.isWalkIn
        ? l10n.walkInCustomer
        : customer.name;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      title: Text(name),
      subtitle: Row(
        children: [
          if (invoice.invoiceNumber case final number?) ...[
            Flexible(child: Text(number, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: AppSpace.sm),
          ],
          PaymentStatusChip(summary.paymentStatus),
        ],
      ),
      trailing: Text(
        Money(invoice.totalKobo).format(),
        style: text.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: () => context.push(Routes.invoice(invoice.id)),
    );
  }
}
