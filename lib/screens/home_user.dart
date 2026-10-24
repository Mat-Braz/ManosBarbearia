import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../model/servico_model.dart';
import '../services/servico_service.dart';
import 'cadastrar_servico.dart';
import 'editar_servico.dart';
import 'perfil.dart';
import '../services/admin_service.dart';
import 'agendamentos.dart';

const Color brandYellow = Color(0xFFE19827);

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  late final Future<bool> _admin = AdminService().isAdmin();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<bool>(
        future: _admin,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Não foi possível verificar seu acesso. Entre novamente.',
                style: TextStyle(color: Colors.white),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: brandYellow),
            );
          }
          final admin = snapshot.data!;
          return [
            HomeView(isAdmin: admin),
            AppointmentsView(isAdmin: admin),
            ProfileScreen(isAdmin: admin),
          ][_currentIndex];
        },
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.black,
          indicatorColor: brandYellow.withValues(alpha: 0.2),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: brandYellow);
            }
            return const IconThemeData(color: Colors.white70);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: brandYellow,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              );
            }
            return const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (int index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Agendamentos',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    this.isAdmin = false,
    this.services,
    this.userName,
  });
  final bool isAdmin;
  final Stream<List<ServicoModel>>? services;
  final Future<String>? userName;

  Future<String> _getUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Cliente';

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim().split(' ').first;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final String fullName = data['name'] ?? data['nome'] ?? '';
        if (fullName.trim().isNotEmpty) {
          return fullName.trim().split(' ').first;
        }
      }
    } catch (_) {}

    return 'Cliente';
  }

  void _confirmarExclusao(BuildContext context, String servicoId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text(
          'Excluir Serviço',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Deseja realmente remover este serviço?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white60),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await ServicoService().deleteServico(servicoId);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Não foi possível excluir o serviço.'),
                    ),
                  );
                }
              }
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  /// Método robusto para converter Base64 sem estourar exceções
  Widget _buildServiceImage(String? imagemBase64) {
    if (imagemBase64 == null || imagemBase64.trim().isEmpty) {
      return Container(
        color: Colors.grey[900],
        child: const Center(
          child: Icon(Icons.content_cut, color: brandYellow, size: 50),
        ),
      );
    }

    try {
      String cleanBase64 = imagemBase64
          .trim()
          .replaceAll('\n', '')
          .replaceAll('\r', '');

      // Se vier com prefixo data URL (ex: data:image/png;base64,...), remove
      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }

      // Normaliza o preenchimento de Base64 caso falte '='
      final int remainder = cleanBase64.length % 4;
      if (remainder != 0) {
        cleanBase64 = cleanBase64.padRight(
          cleanBase64.length + (4 - remainder),
          '=',
        );
      }

      final Uint8List bytes = base64Decode(cleanBase64);

      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: Colors.grey[900],
          child: const Center(
            child: Icon(Icons.broken_image, color: Colors.white54, size: 50),
          ),
        ),
      );
    } catch (_) {
      return Container(
        color: Colors.grey[900],
        child: const Center(
          child: Icon(Icons.content_cut, color: brandYellow, size: 50),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = services == null
        ? FirebaseAuth.instance.currentUser
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Image.asset('assets/ManosBarbearia.png', height: 260)),
          FutureBuilder<String>(
            future: userName ?? _getUserName(),
            builder: (context, snapshot) {
              final userName = snapshot.data ?? '...';
              return Center(
                child: Text(
                  'OLÁ, $userName'.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: brandYellow,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // Gestão exclusiva do administrador.
          if (isAdmin)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CadastrarServicoScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add, color: Colors.black),
                label: const Text(
                  'CADASTRAR SERVIÇO',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandYellow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          const SizedBox(height: 28),

          // Listagem de serviços exclusivos do usuário logado via ServicoService
          if (currentUser == null && services == null)
            const Center(
              child: Text(
                'Faça login para gerenciar serviços.',
                style: TextStyle(color: Colors.white70),
              ),
            )
          else
            StreamBuilder<List<ServicoModel>>(
              stream: services ?? ServicoService().streamServicos(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(color: brandYellow),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Text(
                        'Erro ao carregar serviços: ${snapshot.error}',
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  );
                }

                final servicos = snapshot.data ?? [];

                if (servicos.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.0),
                      child: Text(
                        'Nenhum serviço cadastrado.',
                        style: TextStyle(color: Colors.white54, fontSize: 16),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: servicos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final servico = servicos[index];

                    return _buildServiceCard(
                      context: context,
                      servico: servico,
                      onEdit: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EditarServicoScreen(servico: servico),
                          ),
                        );
                      },
                      onDelete: () => _confirmarExclusao(context, servico.id!),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildServiceCard({
    required BuildContext context,
    required ServicoModel servico,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final String precoFormatado =
        'R\$ ${servico.preco.toStringAsFixed(2).replaceAll('.', ',')}';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Imagem do serviço no topo com o botão de excluir em overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: _buildServiceImage(servico.imagemBase64),
                ),
              ),
              if (isAdmin)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                      onPressed: onDelete,
                      tooltip: 'Excluir Serviço',
                    ),
                  ),
                ),
            ],
          ),

          // 2. Informações e Ações
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  servico.nome,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),

                if (servico.descricao.isNotEmpty) ...[
                  Text(
                    servico.descricao,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                ],

                Row(
                  children: [
                    const Icon(Icons.access_time, color: brandYellow, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Duração: ${servico.tempoMinutos} minutos',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      precoFormatado,
                      style: const TextStyle(
                        color: brandYellow,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: isAdmin
                          ? onEdit
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BookingScreen(initialService: servico),
                              ),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandYellow,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        elevation: 0,
                      ),
                      icon: Icon(
                        isAdmin ? Icons.edit : Icons.add_shopping_cart,
                        size: 16,
                      ),
                      label: Text(
                        isAdmin ? 'Editar Serviço' : 'Agendar',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
