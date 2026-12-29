import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/terms_provider.dart';

class TermsView extends ConsumerStatefulWidget {
  const TermsView({super.key});

  @override
  ConsumerState<TermsView> createState() => _TermsViewState();
}

class _TermsViewState extends ConsumerState<TermsView> {
  bool _checked = false;
  bool _saving = false;

  Future<void> _accept(String documentId) async {
    setState(() => _saving = true);
    try {
      await ref.read(termsRepositoryProvider).accept(documentId);
      ref.invalidate(pendingTermsProvider);
      await ref.read(pendingTermsProvider.future);
      if (mounted) context.go(AppRoutes.studentHome);
    } catch (e) {
      debugPrint('Error al aceptar términos: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar. Intenta de nuevo.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingTermsProvider).asData?.value;
    final latest = ref.watch(latestTermsProvider);
    final doc = pending ?? latest.asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Términos y Condiciones')),
      body: SafeArea(
        child: doc == null
            ? Center(
                child: latest.isLoading
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: () => ref.invalidate(latestTermsProvider),
                        child: const Text('No se pudo cargar. Reintentar'),
                      ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(doc.content),
                    ),
                  ),
                  if (pending != null) ...[
                    CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _checked,
                      onChanged: (v) => setState(() => _checked = v ?? false),
                      title: const Text(
                        'He leído y acepto los Términos y Condiciones',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _checked && !_saving
                              ? () => _accept(pending.id)
                              : null,
                          child: Text(_saving ? 'Guardando...' : 'Continuar'),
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
