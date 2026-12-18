import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/account_entity.dart';
import '../providers/account_providers.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({
    super.key,
    this.accountId,
  });

  final String? accountId;

  bool get isEdit => accountId != null;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _openingController = TextEditingController();
  final _noteController = TextEditingController();

  AccountType _type = AccountType.bank;
  String _colorHex = AccountType.bank.defaultColorHex;
  bool _includeInNetWorth = true;
  bool _isNegativeOpening = false;
  bool _isLoading = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    final account = await ref
        .read(accountRepositoryProvider)
        .getAccountById(widget.accountId!);
    if (!mounted || account == null) return;
    setState(() {
      _nameController.text = account.name;
      _isNegativeOpening = account.openingBalance < 0;
      _openingController.text = account.openingBalance == 0
          ? ''
          : CurrencyFormatter.formatNumberOnly(account.openingBalance.abs());
      _noteController.text = account.note ?? '';
      _type = account.type;
      _colorHex = account.effectiveColorHex;
      _includeInNetWorth = account.includeInNetWorth;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final rawOpening = CurrencyFormatter.parseIdr(_openingController.text);
    final signedOpening = _isNegativeOpening ? -rawOpening : rawOpening;

    try {
      final repo = ref.read(accountRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateAccount(
          id: widget.accountId!,
          name: _nameController.text,
          type: _type,
          openingBalance: signedOpening,
          colorHex: _colorHex,
          includeInNetWorth: _includeInNetWorth,
          note: _noteController.text,
        );
      } else {
        await repo.createAccount(
          name: _nameController.text,
          type: _type,
          openingBalance: signedOpening,
          colorHex: _colorHex,
          includeInNetWorth: _includeInNetWorth,
          note: _noteController.text,
        );
      }

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit
                  ? 'Rekening berhasil diperbarui.'
                  : 'Rekening berhasil ditambahkan.',
            ),
          ),
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.isEdit && !_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit Rekening' : 'Tambah Rekening'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Rekening',
                hintText: 'Mis. BCA Utama, GoPay, Dompet Tunai',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama rekening wajib diisi' : null,
            ),
            const SizedBox(height: 16),

            Text('Jenis Rekening', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in AccountType.values)
                  ChoiceChip(
                    avatar: Icon(IconColorHelper.accountIcon(t), size: 18),
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: (_) => setState(() {
                      _type = t;
                      if (!widget.isEdit) _colorHex = t.defaultColorHex;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            AmountInputField(
              controller: _openingController,
              labelText: 'Saldo Awal (Opening Balance)',
              hintText: '0',
            ),
            if (widget.isEdit) ...[
              const SizedBox(height: 6),
              Text(
                'Mengubah saldo awal akan memperbarui saldo saat ini dan kalkulasi historis.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),

            Text('Warna Kartu', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final hex in IconColorHelper.paletteHexes)
                  GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: IconColorHelper.parseHex(hex),
                        shape: BoxShape.circle,
                        border: _colorHex == hex
                            ? Border.all(
                                color: theme.colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                      child: _colorHex == hex
                          ? const Icon(Icons.check, color: Colors.white, size: 18)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            AppCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                title: const Text('Masukkan ke Net Worth'),
                subtitle: const Text(
                  'Aktifkan agar saldo rekening dihitung pada Total Liquid Assets.',
                ),
                value: _includeInNetWorth,
                onChanged: (v) => setState(() => _includeInNetWorth = v),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                hintText: 'Mis. 4 digit terakhir atau tujuan rekening',
              ),
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: _isLoading ? null : _save,
              child: Text(
                _isLoading
                    ? 'Menyimpan...'
                    : (widget.isEdit ? 'Simpan Perubahan' : 'Simpan Rekening'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
