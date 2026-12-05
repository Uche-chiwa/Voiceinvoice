import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_theme.dart';
import 'invoice_content.dart';
import 'receipt_shapes.dart';

/// The invoice as a printed receipt slip: what the customer receives.
/// Mirrors invoice_pdf.dart, which produces the same layout for printing.
class InvoicePaper extends StatelessWidget {
  const InvoicePaper({super.key, required this.content});

  final InvoiceContent content;

  static const width = 340.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = content.l10n;
    final logo = content.data.logo;
    final address = content.businessAddress;
    final customerPhone = content.customerPhone;
    const gap = SizedBox(height: AppSpace.lg);

    Widget row(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: bold ? text.titleMedium : text.bodyMedium,
            ),
          ),
          Text(
            value,
            style: (bold ? text.titleMedium : text.bodyMedium)?.copyWith(
              color: AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: width),
      // The shadow follows the torn edge.
      child: PhysicalShape(
        clipper: const ReceiptEdgeClipper(),
        color: AppColors.white,
        elevation: 6,
        shadowColor: const Color(0x55000000),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.xl,
            AppSpace.xl,
            AppSpace.xl,
            AppSpace.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Business
              Center(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.brandSoft,
                  foregroundImage: logo == null ? null : MemoryImage(logo),
                  child: Text(
                    content.businessName.characters.first.toUpperCase(),
                    style: text.titleLarge?.copyWith(
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                content.businessName,
                style: text.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                content.businessPhone,
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (address != null)
                Text(
                  address,
                  style: text.bodySmall,
                  textAlign: TextAlign.center,
                ),
              gap,
              const DashedDivider(),
              gap,

              // Invoice details
              Text(
                l10n.invoiceHeading,
                style: text.labelSmall?.copyWith(letterSpacing: 3),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                content.number,
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.md),
              row(l10n.date, content.date),
              row(l10n.status, content.status),
              gap,
              const DashedDivider(),
              gap,

              // Customer
              Text(l10n.billTo, style: text.bodySmall),
              Text(content.customerName, style: text.titleMedium),
              if (customerPhone != null)
                Text(customerPhone, style: text.bodyMedium),
              gap,
              const DashedDivider(),
              gap,

              // Items
              for (final line in content.lines) ...[
                Text(line.description, style: text.titleMedium),
                row(line.detail, line.amount),
                const SizedBox(height: AppSpace.sm),
              ],
              const SizedBox(height: AppSpace.sm),
              const DashedDivider(),
              gap,
              row(l10n.subtotal, content.subtotal),
              row(l10n.total, content.total, bold: true),
              if (content.hasPayments) ...[
                row(l10n.amountPaid, content.amountPaid),
                row(l10n.balanceDue, content.balanceDue, bold: true),
              ],
              gap,
              const DashedDivider(),
              gap,

              // QR + thanks
              Center(
                child: QrImageView(
                  data: content.qrText,
                  size: 112,
                  padding: EdgeInsets.zero,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: AppColors.ink,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                l10n.scanToCheck,
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
              gap,
              Text(
                l10n.thankYou,
                style: text.titleSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                l10n.madeWith,
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
