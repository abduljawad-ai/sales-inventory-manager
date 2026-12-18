import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/theme_toggle_button.dart';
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
    final errorText = _errorText(l10n);

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  ShopTokens.page,
                  ShopTokens.page,
                  ShopTokens.page,
                  ShopTokens.section,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(
                                ShopTokens.radiusControl,
                              ),
                            ),
                            child: Icon(
                              Icons.smartphone,
                              size: 24,
                              color: colors.onPrimary,
                            ),
                          ),
                          const SizedBox(width: ShopTokens.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.appTitle,
                                  style: context.texts.titleLarge,
                                ),
                                Text(
                                  l10n.loginSubtitle,
                                  style: context.texts.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ShopTokens.section),
                      Text(l10n.loginTitle, style: context.texts.headlineLarge),
                      const SizedBox(height: ShopTokens.xs),
                      Text(
                        l10n.loginSubtitle,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: ShopTokens.lg),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(ShopTokens.xl),
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _usernameController,
                                  enabled: !_busy,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: InputDecoration(
                                    labelText: l10n.usernameLabel,
                                    prefixIcon: const Icon(
                                      Icons.person_outline,
                                    ),
                                  ),
                                  onSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                ),
                                const SizedBox(height: ShopTokens.lg),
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
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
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
                                  borderRadius: BorderRadius.circular(
                                    ShopTokens.radiusControl,
                                  ),
                                  onTap: _busy
                                      ? null
                                      : () => setState(
                                          () => _rememberMe = !_rememberMe,
                                        ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _rememberMe,
                                        onChanged: _busy
                                            ? null
                                            : (v) => setState(
                                                () => _rememberMe = v ?? true,
                                              ),
                                      ),
                                      const SizedBox(width: ShopTokens.xs),
                                      Text(
                                        l10n.rememberMe,
                                        style: context.texts.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                if (errorText != null) ...[
                                  const SizedBox(height: ShopTokens.md),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      ShopTokens.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.errorContainer,
                                      borderRadius: BorderRadius.circular(
                                        ShopTokens.radiusControl,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                            style: context.texts.bodyMedium
                                                ?.copyWith(
                                                  color:
                                                      colors.onErrorContainer,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: ShopTokens.lg),
                                SizedBox(
                                  height: ShopTokens.tapTarget,
                                  child: FilledButton(
                                    onPressed: _busy ? null : _submit,
                                    child: _busy
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: colors.onPrimary,
                                                    ),
                                              ),
                                              const SizedBox(
                                                width: ShopTokens.sm,
                                              ),
                                              Text(l10n.signingIn),
                                            ],
                                          )
                                        : Text(l10n.signIn),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(
              top: 8,
              right: 12,
              child: ThemeToggleButton(compact: true),
            ),
          ],
        ),
      ),
    );
  }
}
