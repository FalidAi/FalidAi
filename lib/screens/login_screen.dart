import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'chats_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum _Mode { login, register, verify }

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();

  _Mode _mode = _Mode.login;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_email, _name, _phone, _pass, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : null,
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (_mode == _Mode.login) {
        if (!_formKey.currentState!.validate()) return;
        final r = await AuthService.login(_email.text, _pass.text);
        if (r.ok) {
          _goChats();
        } else {
          _snack(r.message, error: true);
        }
      } else if (_mode == _Mode.register) {
        if (!_formKey.currentState!.validate()) return;
        final r = await AuthService.registerUser(
          _email.text, _name.text, _phone.text, _pass.text,
        );
        if (r.ok) {
          setState(() => _mode = _Mode.verify);
          // Показываем код крупно прямо на экране — настраивать почту не нужно.
          _showCodeOnScreen(r.message);
        } else {
          _snack(r.message, error: true);
        }
      } else {
        if (_code.text.trim().isEmpty) {
          _snack('Введите код', error: true);
          return;
        }
        final r = await AuthService.verifyCode(_code.text);
        if (r.ok) {
          _goChats();
        } else {
          _snack(r.message, error: true);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showCodeOnScreen(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Код подтверждения'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  void _goChats() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ChatsScreen()),
    );
  }

  String? _vEmail(String? v) =>
      (v ?? '').trim().contains('@') ? null : 'Некорректный email';
  String? _vPass(String? v) =>
      (v ?? '').length >= 6 ? null : 'Минимум 6 символов';

  Widget _logo() {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            gradient: AppColors.gradient,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.35),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.smart_toy, size: 46, color: Colors.black),
        ),
        const SizedBox(height: 18),
        ShaderMask(
          shaderCallback: (b) =>
              AppColors.gradient.createShader(b),
          child: const Text(
            'FalidApp',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Твой личный ИИ-ассистент',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _primaryButton(String text) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.gradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.black,
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.black),
                )
              : Text(text),
        ),
      ),
    );
  }

  Widget _switchRow() {
    late final String label;
    late final _Mode target;
    if (_mode == _Mode.login) {
      label = 'Нет аккаунта? Зарегистрироваться';
      target = _Mode.register;
    } else {
      label = 'Уже есть аккаунт? Войти';
      target = _Mode.login;
    }
    return TextButton(
      onPressed: () => setState(() => _mode = target),
      child: Text(label,
          style: const TextStyle(color: AppColors.accent)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _logo(),
                  const SizedBox(height: 40),
                  if (_mode != _Mode.verify) ...[
                    if (_mode == _Mode.register) ...[
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Имя',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Введи имя' : null,
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: _vEmail,
                    ),
                    if (_mode == _Mode.register) ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Телефон (необязательно)',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pass,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Пароль',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: _mode == _Mode.login
                          ? null
                          : _vPass,
                    ),
                  ] else ...[
                    const Text(
                      'Введи код подтверждения. Он показан на этом экране —'
                      ' почту настраивать не нужно.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        letterSpacing: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        hintText: '• • • •',
                        counterText: '',
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          final r = await AuthService.resendCode();
                          _snack(r.message, error: !r.ok);
                        },
                        child: const Text('Отправить код заново',
                            style:
                                TextStyle(color: AppColors.accentPurple)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _primaryButton(
                    _mode == _Mode.login
                        ? 'Войти'
                        : _mode == _Mode.register
                            ? 'Зарегистрироваться'
                            : 'Подтвердить',
                  ),
                  if (_mode != _Mode.verify) _switchRow(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
