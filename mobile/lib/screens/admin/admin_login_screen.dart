import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/glass_widgets.dart';
import '../common/login_screen.dart';

typedef PasswordSignIn = Future<void> Function(String email, String password);

/// Pintu masuk terpisah untuk PJ/admin, dibuka dari tautan footer
/// "Akses Administrator" di halaman masuk peserta. Dua cara masuk: Google
/// atau email + kata sandi. Peran tetap ditentukan server.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    this.onSignIn,
    this.onPasswordSignIn,
    this.onBack,
    this.busy = false,
    this.error,
  });

  final VoidCallback? onSignIn;
  final PasswordSignIn? onPasswordSignIn;
  final VoidCallback? onBack;
  final bool busy;
  final String? error;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _passwordPending = false;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final signIn = widget.onPasswordSignIn;
    if (signIn == null || widget.busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _passwordPending = true);
    try {
      await signIn(_email.text.trim(), _password.text);
    } finally {
      // Kata sandi tidak disimpan: kosongkan setelah berhasil maupun gagal.
      if (mounted) {
        _password.clear();
        setState(() => _passwordPending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.busy;
    return PopScope(
      canPop: widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) widget.onBack?.call();
      },
      child: LoginLayout(
        compactHero: widget.onPasswordSignIn != null,
        top: widget.onBack == null
            ? null
            : TextButton.icon(
                onPressed: busy ? null : widget.onBack,
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text(
                  'Kembali ke login peserta',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
        hero: LoginHero(admin: true, compact: widget.onPasswordSignIn != null),
        panel: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GoogleSignInPanel(
              onSignIn: busy ? null : widget.onSignIn,
              busy: busy && !_passwordPending,
              error: widget.onPasswordSignIn == null ? widget.error : null,
            ),
            if (widget.onPasswordSignIn != null) ...[
              const SizedBox(height: 18),
              const _OrDivider(),
              const SizedBox(height: 14),
              _passwordForm(busy),
              if (widget.error != null) ...[
                const SizedBox(height: 14),
                GlassMessage(text: widget.error!, error: true),
              ],
            ],
            const SizedBox(height: 12),
            const Text(
              'Hanya akun PJ/admin yang terdaftar.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordForm(bool busy) => GlassCard(
    radius: 26,
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
    child: AutofillGroup(
      // Jangan tawarkan penyimpanan kata sandi saat halaman ditutup.
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              enableSuggestions: false,
              decoration: _decoration('Email', Icons.alternate_email_rounded),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Email wajib diisi.';
                if (!_emailPattern.hasMatch(text)) {
                  return 'Format email belum benar.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              enabled: !busy,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _submit(),
              decoration: _decoration(
                'Kata sandi',
                Icons.lock_outline_rounded,
                suffix: IconButton(
                  tooltip: _hidePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Kata sandi wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            _SubmitPill(
              busy: _passwordPending && busy,
              onPressed: busy ? null : _submit,
            ),
          ],
        ),
      ),
    ),
  );

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xB3FFFFFF),
      border: border(const Color(0x334E5F7A)),
      enabledBorder: border(const Color(0x334E5F7A)),
      focusedBorder: border(AppColors.accentEnd),
      errorBorder: border(AppColors.logout),
      focusedErrorBorder: border(AppColors.logout),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(child: Divider(color: Color(0x334E5F7A))),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'atau masuk dengan email',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ),
      Expanded(child: Divider(color: Color(0x334E5F7A))),
    ],
  );
}

class _SubmitPill extends StatelessWidget {
  const _SubmitPill({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: const StadiumBorder(),
      backgroundColor: AppColors.ink,
      foregroundColor: AppColors.white,
      disabledBackgroundColor: AppColors.ink.withValues(alpha: .45),
      disabledForegroundColor: AppColors.white,
    ),
    child: busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.white,
            ),
          )
        : const Text(
            'Masuk',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
  );
}
