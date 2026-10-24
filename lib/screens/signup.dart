import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../model/user_model.dart';
import '../services/user_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.userService});

  final UserService? userService;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const Color _gold = Color(0xFFE19827);

  final _formKey = GlobalKey<FormState>();

  // Controllers de captura de texto
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  // Máscara com limite fixo para telefone brasileiro
  final _phoneMaskFormatter = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {"#": RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );

  late final UserService _userService;
  bool _isLoading = false;
  bool _showPasswordRules = false;

  @override
  void initState() {
    super.initState();
    _userService = widget.userService ?? UserService();
    _passwordFocusNode.addListener(_updatePasswordRulesVisibility);
    _passwordController.addListener(_refreshPasswordRules);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController
      ..removeListener(_refreshPasswordRules)
      ..dispose();
    _passwordFocusNode
      ..removeListener(_updatePasswordRulesVisibility)
      ..dispose();
    super.dispose();
  }

  void _updatePasswordRulesVisibility() {
    setState(() => _showPasswordRules = _passwordFocusNode.hasFocus);
  }

  void _refreshPasswordRules() {
    if (_showPasswordRules) setState(() {});
  }

  void _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final newUser = UserModel(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
      );

      await _userService.createUser(
        user: newUser,
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conta criada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'Este e-mail já está cadastrado.';
          break;
        case 'weak-password':
          message = 'A senha informada é muito fraca.';
          break;
        case 'invalid-email':
          message = 'Informe um e-mail válido.';
          break;
        case 'operation-not-allowed':
          message = 'Cadastro por e-mail e senha desativado no Firebase.';
          break;
        case 'network-request-failed':
          message = 'Verifique sua conexão com a internet.';
          break;
        default:
          message = e.message ?? 'Ocorreu um erro ao cadastrar.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Erro no Firebase: ${e.message ?? e.code}'),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Erro inesperado: $e'),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _requiredField(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Preencha o campo $fieldName';
    }
    return null;
  }

  String? _validateName(String? value) {
    final requiredError = _requiredField(value, 'nome');
    if (requiredError != null) return requiredError;

    if (value!.trim().length < 3) {
      return 'O nome deve ter pelo menos 3 caracteres';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final requiredError = _requiredField(value, 'e-mail');
    if (requiredError != null) return requiredError;

    final email = value!.trim();
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.[a-zA-Z]{2,}$');

    if (!emailRegex.hasMatch(email)) {
      return 'Digite um e-mail válido';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final requiredError = _requiredField(value, 'telefone');
    if (requiredError != null) return requiredError;

    final digits = value!.replaceAll(RegExp(r'\D'), '');

    if (digits.length < 10 || digits.length > 11) {
      return 'Digite um telefone válido com DDD';
    }

    if (digits.length == 11 && digits[2] != '9') {
      return 'Digite um celular válido';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final requiredError = _requiredField(value, 'senha');
    if (requiredError != null) return requiredError;

    final password = value!;
    if (!_hasMinPasswordLength(password)) {
      return 'A senha deve ter no mínimo 8 caracteres';
    }
    if (!_hasPasswordUppercase(password)) {
      return 'A senha deve conter pelo menos uma letra maiúscula';
    }
    if (!_hasPasswordLowercase(password)) {
      return 'A senha deve conter pelo menos uma letra minúscula';
    }
    if (!_hasPasswordDigit(password)) {
      return 'A senha deve conter pelo menos um número';
    }
    if (!_hasPasswordSpecialCharacter(password)) {
      return 'A senha deve conter pelo menos um caractere especial';
    }

    return null;
  }

  bool _hasMinPasswordLength(String value) => value.length >= 8;
  bool _hasPasswordUppercase(String value) => RegExp(r'[A-Z]').hasMatch(value);
  bool _hasPasswordLowercase(String value) => RegExp(r'[a-z]').hasMatch(value);
  bool _hasPasswordDigit(String value) => RegExp(r'\d').hasMatch(value);
  bool _hasPasswordSpecialCharacter(String value) =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\;/`~]').hasMatch(value);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: 0.68,
                        child: Image.asset(
                          'assets/ManosBarbearia.png',
                          width: 220,
                        ),
                      ),
                    ),
                    const SizedBox(height: 60),
                    const Text(
                      'Criar conta',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Nome completo (limite 50 caracteres, apenas letras e acentos)
                    _SignUpTextField(
                      controller: _nameController,
                      label: 'Nome completo',
                      icon: Icons.person_outline,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(50),
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-ZÀ-ÿ\s]'),
                        ),
                      ],
                      validator: _validateName,
                    ),
                    const SizedBox(height: 20),

                    // E-mail (limite 60 caracteres, sem espaços)
                    _SignUpTextField(
                      controller: _emailController,
                      label: 'E-mail',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(60),
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 20),

                    // Telefone (com máscara padrão brasileiro)
                    _SignUpTextField(
                      controller: _phoneController,
                      label: 'Telefone',
                      hintText: '(00) 00000-0000',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [_phoneMaskFormatter],
                      validator: _validatePhone,
                    ),
                    const SizedBox(height: 20),

                    // Senha (limite de 32 caracteres)
                    _SignUpTextField(
                      controller: _passwordController,
                      focusNode: _passwordFocusNode,
                      label: 'Senha',
                      icon: Icons.lock_outline,
                      obscureText: true,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(32),
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      validator: _validatePassword,
                    ),
                    if (_showPasswordRules) ...[
                      const SizedBox(height: 12),
                      _PasswordRequirements(
                        password: _passwordController.text,
                        hasMinLength: _hasMinPasswordLength,
                        hasUppercase: _hasPasswordUppercase,
                        hasLowercase: _hasPasswordLowercase,
                        hasDigit: _hasPasswordDigit,
                        hasSpecialCharacter: _hasPasswordSpecialCharacter,
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Confirmar senha (limite de 32 caracteres)
                    _SignUpTextField(
                      label: 'Confirmar senha',
                      icon: Icons.lock_outline,
                      obscureText: true,
                      inputFormatters: [LengthLimitingTextInputFormatter(32)],
                      validator: (value) {
                        final requiredError = _requiredField(
                          value,
                          'confirmação de senha',
                        );

                        if (requiredError != null) {
                          return requiredError;
                        }

                        if (value != _passwordController.text) {
                          return 'As senhas não conferem';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: Colors.black,
                          disabledBackgroundColor: _gold.withValues(alpha: 0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.black,
                                ),
                              )
                            : const Text(
                                'Cadastrar',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Já possui uma conta? Entrar',
                        style: TextStyle(color: _gold),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignUpTextField extends StatefulWidget {
  const _SignUpTextField({
    required this.label,
    required this.icon,
    required this.validator,
    this.hintText,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
  });

  final String label;
  final String? hintText;
  final IconData icon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final String? Function(String?) validator;

  @override
  State<_SignUpTextField> createState() => _SignUpTextFieldState();
}

class _SignUpTextFieldState extends State<_SignUpTextField> {
  static const Color _gold = Color(0xFFE19827);

  late bool _isObscured;

  @override
  void initState() {
    super.initState();
    _isObscured = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      obscureText: _isObscured,
      style: const TextStyle(color: Colors.white),
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText,
        hintStyle: const TextStyle(color: Colors.white30),
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(widget.icon, color: _gold),
        suffixIcon: widget.obscureText
            ? IconButton(
                onPressed: () {
                  setState(() {
                    _isObscured = !_isObscured;
                  });
                },
                icon: Icon(
                  _isObscured
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _gold,
                ),
              )
            : null,
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.white54),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _gold, width: 2),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.redAccent, width: 2),
        ),
      ),
    );
  }
}

class _PasswordRequirements extends StatelessWidget {
  const _PasswordRequirements({
    required this.password,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialCharacter,
  });

  static const Color _gold = Color(0xFFE19827);

  final String password;
  final bool Function(String) hasMinLength;
  final bool Function(String) hasUppercase;
  final bool Function(String) hasLowercase;
  final bool Function(String) hasDigit;
  final bool Function(String) hasSpecialCharacter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F0F),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sua senha deve conter:',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _PasswordRequirementItem(
            text: 'Mínimo de 8 caracteres',
            isValid: hasMinLength(password),
          ),
          _PasswordRequirementItem(
            text: 'Uma letra maiúscula',
            isValid: hasUppercase(password),
          ),
          _PasswordRequirementItem(
            text: 'Uma letra minúscula',
            isValid: hasLowercase(password),
          ),
          _PasswordRequirementItem(
            text: 'Um número',
            isValid: hasDigit(password),
          ),
          _PasswordRequirementItem(
            text: 'Um caractere especial',
            isValid: hasSpecialCharacter(password),
          ),
        ],
      ),
    );
  }
}

class _PasswordRequirementItem extends StatelessWidget {
  const _PasswordRequirementItem({required this.text, required this.isValid});

  final String text;
  final bool isValid;

  @override
  Widget build(BuildContext context) {
    final color = isValid ? Colors.greenAccent : Colors.white54;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: color, fontSize: 12.5)),
        ],
      ),
    );
  }
}
