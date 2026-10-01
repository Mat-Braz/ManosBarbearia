import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../model/servico_model.dart';
import '../services/servico_service.dart';
import '../services/whatsapp_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const Color brandYellow = Color(0xFFE19827);

class CadastrarServicoScreen extends StatefulWidget {
  const CadastrarServicoScreen({super.key});

  @override
  State<CadastrarServicoScreen> createState() => _CadastrarServicoScreenState();
}

class _CadastrarServicoScreenState extends State<CadastrarServicoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _precoController = TextEditingController();
  final _tempoController = TextEditingController();

  Uint8List? _imageBytes;
  String? _base64Image;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        final Uint8List bytes = await pickedFile.readAsBytes();
        final String base64String = base64Encode(
          bytes,
        ).replaceAll('\n', '').replaceAll('\r', '');

        setState(() {
          _imageBytes = bytes;
          _base64Image = base64String;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao selecionar foto: $e')));
      }
    }
  }

  Future<void> _salvarServico() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Usuário não autenticado!')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final double preco = double.parse(
        _precoController.text.trim().replaceAll(',', '.'),
      );
      final int tempo = int.parse(_tempoController.text.trim());
      final String nomeServico = _nomeController.text.trim();

      final servico = ServicoModel(
        userId: user.uid,
        nome: nomeServico,
        descricao: _descricaoController.text.trim(),
        preco: preco,
        tempoMinutos: tempo,
        imagemBase64: _base64Image,
      );

      // 1. Salva o serviço no Firestore usando o seu service existente
      await ServicoService().createServico(servico: servico);

      // ==========================================================
      // BUSCAR DADOS DE FORMA AUTOMÁTICA (Exemplo via Firestore)
      // ==========================================================
      String nomeClienteAutomatico = "Cliente";
      String telefoneAutomatico =
          "5517996392288"; // Número padrão/fallback ou do admin

      try {
        // Tenta buscar o documento do usuário logado na coleção 'users' ou 'clientes'
        final userDoc = await FirebaseFirestore.instance
            .collection(
              'users',
            ) // Altere para a coleção onde guarda os dados do perfil (ex: 'usuarios', 'clientes')
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          final data = userDoc.data()!;
          // Pega o nome e o telefone salvos no perfil do usuário
          nomeClienteAutomatico = data['nome'] ?? user.displayName ?? "Cliente";
          telefoneAutomatico =
              data['telefone'] ?? data['phone'] ?? "5517996392288";
        } else {
          // Se não encontrar o doc, usa o displayName do Firebase Auth se houver
          nomeClienteAutomatico = user.displayName ?? "Administrador";
        }
      } catch (e) {
        print("Erro ao buscar dados automáticos do usuário: $e");
      }

      // 2. Dispara a mensagem personalizada do WhatsApp automaticamente
      await WhatsappService.enviarMensagemPersonalizada(
        telefone: telefoneAutomatico, // Pego automaticamente
        nomeCliente: nomeClienteAutomatico, // Pego automaticamente
        servico: nomeServico,
        preco: preco,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Serviço cadastrado e WhatsApp enviado com sucesso!'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar serviço: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _precoController.dispose();
    _tempoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Cadastrar Serviço',
          style: TextStyle(color: brandYellow),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: brandYellow),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner de upload com preview instantâneo
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _imageBytes != null ? brandYellow : Colors.white24,
                      width: 1.5,
                    ),
                  ),
                  child: _imageBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.memory(
                                _imageBytes!,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.edit,
                                      color: brandYellow,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Trocar',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              color: brandYellow,
                              size: 48,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Selecionar Foto do Serviço',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Toque para abrir a galeria',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),

              _buildTextFormField(
                controller: _nomeController,
                label: 'Nome do Serviço',
                validator: (val) =>
                    val == null || val.isEmpty ? 'Informe o nome' : null,
              ),
              const SizedBox(height: 16),

              _buildTextFormField(
                controller: _descricaoController,
                label: 'Descrição',
                maxLines: 3,
                validator: (val) =>
                    val == null || val.isEmpty ? 'Informe a descrição' : null,
              ),
              const SizedBox(height: 16),

              _buildTextFormField(
                controller: _precoController,
                label: 'Preço (Ex: 35.00)',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Informe o preço';
                  final parsed = double.tryParse(val.replaceAll(',', '.'));
                  if (parsed == null || parsed <= 0) return 'Preço inválido';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              _buildTextFormField(
                controller: _tempoController,
                label: 'Duração em minutos (Ex: 30)',
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Informe a duração';
                  final parsed = int.tryParse(val);
                  if (parsed == null || parsed <= 0) return 'Duração inválida';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _salvarServico,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandYellow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                          'SALVAR SERVIÇO',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brandYellow),
        ),
        filled: true,
        fillColor: const Color(0xFF1E1E1E),
      ),
    );
  }
}
