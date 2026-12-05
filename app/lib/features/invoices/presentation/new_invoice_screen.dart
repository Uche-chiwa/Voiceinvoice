import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../business/data/business_repository.dart';
import '../data/invoice_repository.dart';

/// Opens the latest empty draft (or starts one), then hands over to the
/// editor at `/invoices/<id>` so a browser refresh reopens the same draft.
class NewInvoiceScreen extends ConsumerStatefulWidget {
  const NewInvoiceScreen({super.key});

  @override
  ConsumerState<NewInvoiceScreen> createState() => _NewInvoiceScreenState();
}

class _NewInvoiceScreenState extends ConsumerState<NewInvoiceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    final business = ref.read(currentBusinessProvider).value;
    if (business == null) return;
    final draft = await ref
        .read(invoiceRepositoryProvider)
        .startDraft(business.id);
    if (mounted) context.pushReplacement(Routes.editInvoice(draft.id));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
