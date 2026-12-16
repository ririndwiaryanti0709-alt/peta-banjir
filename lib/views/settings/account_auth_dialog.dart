import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_viewmodel.dart';

/// Dialog untuk menautkan akun anonim ke email atau masuk dengan akun yang ada.
class AccountAuthDialog extends StatefulWidget {
  const AccountAuthDialog({super.key, required this.isLinking});

  final bool isLinking;

  static Future<void> show(BuildContext context, {required bool isLinking}) {
    return showDialog<void>(
      context: context,
      builder: (_) => AccountAuthDialog(isLinking: isLinking),
    );
  }

  @override
  State<AccountAuthDialog> createState() => _AccountAuthDialogState();
}

class _AccountAuthDialogState extends State<AccountAuthDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoginMode = false;

  @override
  void initState() {
    super.initState();
    _isLoginMode = !widget.isLinking;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authVm = context.read<AuthViewModel>();
    final bool ok;
    if (_isLoginMode) {
      ok = await authVm.signInWithEmail(_emailCtrl.text, _passwordCtrl.text);
    } else if (widget.isLinking) {
      ok = await authVm.linkEmailAccount(_emailCtrl.text, _passwordCtrl.text);
    } else {
      ok = await authVm.registerWithEmail(_emailCtrl.text, _passwordCtrl.text);
    }

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun email berhasil terhubung.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final isBusy = authVm.isLoading;
    final error = authVm.errorMessage;

    return AlertDialog(
      title: Text(
        _isLoginMode ? 'Masuk dengan Email' : 'Simpan Akun dengan Email',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null) ...[
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (!text.contains('@')) return 'Masukkan email yang valid.';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi'),
              validator: (v) {
                if ((v?.length ?? 0) < 6) {
                  return 'Kata sandi minimal 6 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: isBusy
                  ? null
                  : () => setState(() => _isLoginMode = !_isLoginMode),
              child: Text(
                _isLoginMode
                    ? 'Belum punya akun? Tautkan akun baru'
                    : 'Sudah punya akun? Masuk di sini',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isBusy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: isBusy ? null : _submit,
          child: isBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isLoginMode ? 'Masuk' : 'Simpan'),
        ),
      ],
    );
  }
}
