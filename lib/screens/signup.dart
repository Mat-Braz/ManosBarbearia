import 'package:flutter/material.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const Color _gold = Color(0xFFD4AF37);

  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Usuário Cadastrado!')));
  }

  String? _requiredField(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Preencha o campo $fieldName';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final requiredError = _requiredField(value, 'e-mail');

    if (requiredError != null) {
      return requiredError;
    }

    final email = value!.trim();

    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.[a-zA-Z]{2,}$');

    if (!emailRegex.hasMatch(email)) {
      return 'Digite um e-mail válido';
    }

    return null;
  }

  String? _validatePhone(String? value) {
    final requiredError = _requiredField(value, 'telefone');

    if (requiredError != null) {
      return requiredError;
    }

    final digits = value!.replaceAll(RegExp(r'\D'), '');

    if (digits.length < 10 || digits.length > 11) {
      return 'Digite um telefone válido';
    }

    if (digits.length == 11 && digits[2] != '9') {
      return 'Digite um celular válido';
    }

    return null;
  }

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
                    const SizedBox(height: 4),
                    const Text(
                      'Preencha todos os campos para criar sua conta',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SignUpTextField(
                      label: 'Nome completo',
                      icon: Icons.person_outline,
                      validator: (value) => _requiredField(value, 'nome'),
                    ),
                    const SizedBox(height: 20),
                    _SignUpTextField(
                      label: 'E-mail',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 20),
                    _SignUpTextField(
                      label: 'Telefone',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: _validatePhone,
                    ),
                    const SizedBox(height: 20),
                    _SignUpTextField(
                      label: 'Senha',
                      icon: Icons.lock_outline,
                      obscureText: true,
                      controller: _passwordController,
                      validator: (value) => _requiredField(value, 'senha'),
                    ),
                    const SizedBox(height: 20),
                    _SignUpTextField(
                      label: 'Confirmar senha',
                      icon: Icons.lock_outline,
                      obscureText: true,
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
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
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
    this.controller,
    this.keyboardType,
    this.obscureText = false,
  });

  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?) validator;

  @override
  State<_SignUpTextField> createState() => _SignUpTextFieldState();
}

class _SignUpTextFieldState extends State<_SignUpTextField> {
  static const Color _gold = Color(0xFFD4AF37);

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
      keyboardType: widget.keyboardType,

      // Alterna entre senha escondida e visível
      obscureText: _isObscured,

      style: const TextStyle(color: Colors.white),

      validator: widget.validator,

      decoration: InputDecoration(
        labelText: widget.label,

        labelStyle: const TextStyle(color: Colors.white70),

        prefixIcon: Icon(widget.icon, color: _gold),

        // Mostra o olho apenas nos campos de senha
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
