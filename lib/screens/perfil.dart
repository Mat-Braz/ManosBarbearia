import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:manosbarbearia/screens/editar_usuario.dart';

const Color brandYellow = Color(0xFFE19827);
const Color fieldBgColor = Color(0xFF1C1C1E);

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // Função auxiliar para formatar o telefone com máscara
  String _formatPhoneNumber(String rawPhone) {
    final cleanDigits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanDigits.isEmpty) return 'Não cadastrado';

    // Aplica a máscara padrão (##) #####-#### para celulares (11 dígitos)
    // ou (##) ####-#### para fixos (10 dígitos)
    final maskFormatter = MaskTextInputFormatter(
      mask: cleanDigits.length > 10 ? '(##) #####-####' : '(##) ####-####',
      filter: {"#": RegExp(r'[0-9]')},
    );

    return maskFormatter.maskText(cleanDigits);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'PERFIL',
          style: TextStyle(
            color: brandYellow,
            letterSpacing: 8,
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        centerTitle: true,
      ),
      body: user == null
          ? const Center(
              child: Text(
                'Nenhum usuário conectado.',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: brandYellow),
                  );
                }

                final data =
                    snapshot.data?.data() as Map<String, dynamic>? ?? {};

                // Prioriza Firestore e usa Auth como fallback
                final String name =
                    data['name'] ??
                    data['nome'] ??
                    user.displayName ??
                    'Usuário';
                final String email =
                    data['email'] ?? user.email ?? 'Não cadastrado';
                final String rawPhone =
                    data['phone'] ?? data['telefone'] ?? user.phoneNumber ?? '';

                // Aplica a formatação com máscara
                final String formattedPhone = _formatPhoneNumber(rawPhone);

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 48),

                      // Avatar com botão de câmera
                      Center(
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white12,
                              ),
                              child: const CircleAvatar(
                                radius: 56,
                                backgroundColor: Color(0xFF2C2C2E),
                                child: Icon(
                                  Icons.person,
                                  size: 64,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                height: 38,
                                width: 38,
                                decoration: const BoxDecoration(
                                  color: brandYellow,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 20,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Nome do usuário com ícone de edição
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const UpdateProfileScreen(),
                                ),
                              );
                            },
                            child: const Icon(
                              Icons.edit,
                              color: brandYellow,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Cliente Manos Barbearia',
                        style: TextStyle(color: Colors.white54, fontSize: 14),
                      ),
                      const SizedBox(height: 40),

                      // Campo: Email
                      _buildInfoField(icon: Icons.email_outlined, value: email),
                      const SizedBox(height: 16),

                      // Campo: Telefone Mascarado
                      _buildInfoField(
                        icon: Icons.phone_outlined,
                        value: formattedPhone,
                      ),
                      const SizedBox(height: 36),

                      // Botão Editar Perfil
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const UpdateProfileScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandYellow,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          child: const Text(
                            'Editar Perfil',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildInfoField({required IconData icon, required String value}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: fieldBgColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: brandYellow, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
