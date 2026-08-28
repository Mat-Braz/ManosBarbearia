import 'dart:ui';

import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color _gold = Color(0xFFE19827);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Logo e Ícone de Menu
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 0.68,
                      child: Image.asset(
                        'assets/ManosBarbearia.png',
                        width: 110,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.content_cut,
                              color: _gold,
                              size: 32,
                            ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.menu, color: _gold, size: 30),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Mensagem de Boas-Vindas em Dourado
              const Text(
                'Olá,',
                style: TextStyle(
                  color: _gold,
                  fontSize: 24,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.5,
                ),
              ),
              const Text(
                'Usuário',
                style: TextStyle(
                  color: _gold,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),

              // Linha divisória sutil em dourado
              Container(
                height: 1.5,
                width: double.infinity,
                color: _gold.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 32),

              // Título da Seção em Dourado
              const Text(
                'Services',
                style: TextStyle(
                  color: _gold,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),

              // Grid de Serviços com nomes em inglês e ícones/textos em dourado
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 18,
                mainAxisSpacing: 18,
                childAspectRatio: 0.92,
                children: const [
                  _ServiceCard(
                    title: 'Hair Washing',
                    icon: Icons.waves,
                    goldColor: _gold,
                  ),
                  _ServiceCard(
                    title: 'Classic Shaving',
                    icon: Icons.cut_outlined,
                    goldColor: _gold,
                  ),
                  _ServiceCard(
                    title: 'Hair Care',
                    icon: Icons.sanitizer_outlined,
                    goldColor: _gold,
                  ),
                  _ServiceCard(
                    title: 'Beard Trimming',
                    icon: Icons.face_retouching_natural,
                    goldColor: _gold,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.title,
    required this.icon,
    required this.goldColor,
  });

  final String title;
  final IconData icon;
  final Color goldColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F0F0F).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: goldColor.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Área do Ícone em dourado
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: goldColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: goldColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Icon(icon, size: 30, color: goldColor),
                ),
              ),

              // Título do Serviço em dourado
              Center(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: goldColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
