import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../../shared/widgets/v2_ui.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _rememberMe = true;
  bool _obscurePassword = true;
  bool _busy = false;
  SignInError? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    final error = await ref
        .read(authControllerProvider)
        .signIn(
          username: _usernameController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );

    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  String? _errorText(AppLocalizations l10n) {
    switch (_error) {
      case null:
        return null;
      case SignInError.missingFields:
        return l10n.loginMissingFields;
      case SignInError.wrongDetails:
        return l10n.loginWrongDetails;
      case SignInError.noInternet:
        return l10n.loginNoInternet;
      case SignInError.problem:
        return l10n.loginProblem;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final errorText = _errorText(l10n);

    final formCard = V2Card(
      padding: EdgeInsets.all(isWide ? 28 : 20),
      radius: ShopTokens.radiusCard,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isWide) ...[
              const Row(
                children: [
                  MobiTrackLogo(size: 36, radius: 9),
                  SizedBox(width: 10),
                ],
              ),
              const SizedBox(height: 18),
            ],
            Text(
              l10n.brandName,
              style: context.texts.labelMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
            Text(l10n.loginTitle, style: context.texts.headlineLarge),
            const SizedBox(height: 6),
            Text(
              l10n.loginSubtitle,
              style: context.texts.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _usernameController,
              enabled: !_busy,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(
                labelText: l10n.usernameLabel,
                prefixIcon: const Icon(Icons.person_outline),
              ),
              onSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              enabled: !_busy,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: l10n.passwordLabel,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? l10n.showPassword
                      : l10n.hidePassword,
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: ShopTokens.sm),
            InkWell(
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              onTap: _busy
                  ? null
                  : () => setState(() => _rememberMe = !_rememberMe),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _rememberMe,
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _rememberMe = v ?? true),
                  ),
                  const SizedBox(width: ShopTokens.xs),
                  Text(l10n.rememberMe, style: context.texts.bodyMedium),
                ],
              ),
            ),
            if (errorText != null) ...[
              const SizedBox(height: ShopTokens.md),
              Container(
                padding: const EdgeInsets.all(ShopTokens.md),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 20,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: ShopTokens.sm),
                    Expanded(
                      child: Text(
                        errorText,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: ShopTokens.lg),
            SizedBox(
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ShopTokens.brandBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      ShopTokens.radiusControl,
                    ),
                  ),
                  textStyle: context.texts.labelLarge,
                ),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          ),
                          const SizedBox(width: ShopTokens.sm),
                          Text(l10n.signingIn),
                        ],
                      )
                    : Text(l10n.signIn),
              ),
            ),
          ],
        ),
      ),
    );

    final brandPanel = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF2F63E8),
        borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/login-screen-image.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.smartphone,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.brandName,
                          style: context.texts.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          l10n.roleAdminLabel,
                          style: context.texts.labelMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  l10n.loginTitle,
                  style: context.texts.headlineLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.loginSubtitle,
                  style: context.texts.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isWide ? 32 : 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 1080 : 420),
                  child: isWide
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 470),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: brandPanel),
                                const SizedBox(width: 20),
                                Expanded(child: formCard),
                              ],
                            ),
                          ),
                        )
                      : formCard,
                ),
              ),
            ),
            const Positioned(
              top: 12,
              right: 12,
              child: ThemeToggleButton(compact: true),
            ),
          ],
        ),
      ),
    );
  }
}
