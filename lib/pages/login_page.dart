import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/user_manager.dart';
import '../l10n/generated/app_localizations.g.dart';
import '../router/routes.dart';
import '../widgets/app_button.dart';
import '../utils/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await UserManager.instance.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result.isSuccess) {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppDimens.space24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo
                  Icon(
                    Icons.account_circle,
                    size: AppDimens.avatarXLarge,
                    color: context.primaryColor,
                  ),
                  SizedBox(height: AppDimens.space32),

                  // 标题
                  Text(
                    l10n.welcome,
                    style: AppTextStyles.headlineMedium.primary(context),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: AppDimens.space32),

                  // 用户名
                  TextFormField(
                    controller: _usernameController,
                    style: AppTextStyles.bodyLarge,
                    decoration: InputDecoration(
                      labelText: l10n.username,
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radius8),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return l10n.pleaseInputUsername;
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: AppDimens.space16),

                  // 密码
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: AppTextStyles.bodyLarge,
                    decoration: InputDecoration(
                      labelText: l10n.password,
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radius8),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return l10n.pleaseInputPassword;
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: AppDimens.space24),

                  // 登录按钮
                  AppButton.primary(
                    text: l10n.login,
                    loading: _isLoading,
                    width: double.infinity,
                    height: AppDimens.buttonLarge,
                    borderRadius: AppDimens.radius8,
                    fontSize: AppDimens.font16,
                    onPressed: _handleLogin,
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
