import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:manosbarbearia/screens/profile.dart';

// Nova cor personalizada da barbearia
const Color brandYellow = Color(0xFFE19827);

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeView(),
    const AppointmentsView(),
    const ProfileScreen(), // ✅ Conecta a nova tela diretamente na aba
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Fundo preto da tela inteira
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.black, // Fundo preto
          indicatorColor: brandYellow.withValues(
            alpha: 0.2,
          ), // Pílula de seleção dourada suave
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(
                color: brandYellow,
              ); // Ícone selecionado em dourado
            }
            return const IconThemeData(
              color: Colors.white70,
            ); // Ícones não selecionados
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: brandYellow, // Texto selecionado em dourado
                fontWeight: FontWeight.bold,
                fontSize: 12,
              );
            }
            return const TextStyle(
              color: Colors.white70, // Textos não selecionados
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
  const HomeView({super.key});

  // Função isolada fora do build para buscar apenas o primeiro nome
  Future<String> _getUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Cliente';

    // Se tiver nome definido no Firebase Auth, pega apenas o primeiro nome
    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim().split(' ').first;
    }

    // Caso contrário, busca no Firestore e pega o primeiro nome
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Logo centralizada e ampliada
          Center(child: Image.asset('assets/ManosBarbearia.png', height: 260)),

          // 2. Saudação com o primeiro nome do usuário centralizado
          FutureBuilder<String>(
            future: _getUserName(),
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
          const SizedBox(height: 30),

          // 4. Lista dos Serviços
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('services')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(color: brandYellow),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isNotEmpty) {
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final String title = data['name'] ?? 'Serviço';
                    final num rawPrice = data['price'] ?? 0;
                    final String price =
                        'R\$ ${rawPrice.toStringAsFixed(2).replaceAll('.', ',')}';

                    return _buildServiceCard(
                      title: title,
                      price: price,
                      icon: Icons.content_cut,
                      onTap: () {},
                    );
                  },
                );
              }

              return Column(
                children: [
                  _buildServiceCard(
                    title: 'Corte Masculino',
                    price: 'R\$ 35,00',
                    icon: Icons.content_cut,
                    onTap: () {},
                  ),
                  const SizedBox(height: 14),
                  _buildServiceCard(
                    title: 'Barba Completa',
                    price: 'R\$ 30,00',
                    icon: Icons.face,
                    onTap: () {},
                  ),
                  const SizedBox(height: 14),
                  _buildServiceCard(
                    title: 'Combo Cabelo + Barba',
                    price: 'R\$ 60,00',
                    icon: Icons.design_services,
                    onTap: () {},
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // Card com cantos arredondados e cores personalizadas
  Widget _buildServiceCard({
    required String title,
    required String price,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      color: brandYellow,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.black, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      price,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: brandYellow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Agendar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppointmentsView extends StatelessWidget {
  const AppointmentsView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Meus Agendamentos',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: brandYellow,
        ),
      ),
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Meu Perfil',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: brandYellow,
        ),
      ),
    );
  }
}
