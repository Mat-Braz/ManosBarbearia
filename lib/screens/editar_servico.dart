import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../model/servico_model.dart';
import '../services/servico_service.dart';

const Color brandYellow = Color(0xFFE19827);

class EditarServicoScreen extends StatefulWidget {
  final ServicoModel servico;

  const EditarServicoScreen({super.key, required this.servico});

  @override
  State<EditarServicoScreen> createState() => _EditarServicoScreenState();
}

class _EditarServicoScreenState extends State<EditarServicoScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;
  late final TextEditingController _descricaoController;
  late final TextEditingController _precoController;
  late final TextEditingController _tempoController;

  Uint8List? _newImageBytes;
  String? _currentBase64Image;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.servico.nome);
    _descricaoController = TextEditingController(
      text: widget.servico.descricao,
    );
    _precoController = TextEditingController(
      text: widget.servico.preco.toStringAsFixed(2),
    );
    _tempoController = TextEditingController(
      text: widget.servico.tempoMinutos.toString(),
    );
    _currentBase64Image = widget.servico.imagemBase64;
  }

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
          _newImageBytes = bytes;
          _currentBase64Image = base64String;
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

  Future<void> _atualizarServico() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final double preco = double.parse(
        _precoController.text.trim().replaceAll(',', '.'),
      );
      final int tempo = int.parse(_tempoController.text.trim());

      final servicoAtualizado = widget.servico.copyWith(
        nome: _nomeController.text.trim(),
        descricao: _descricaoController.text.trim(),
        preco: preco,
        tempoMinutos: tempo,
        imagemBase64: _currentBase64Image,
      );

      await ServicoService().updateServico(servico: servicoAtualizado);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao atualizar serviço: $e')),
        );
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
          'Editar Serviço',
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
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: brandYellow, width: 1.5),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImageWidget(),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.edit, color: brandYellow, size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Alterar Foto',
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
                  if (parsed == null ||
                      !parsed.isFinite ||
                      parsed <= 0 ||
                      parsed > 100000) {
                    return 'Preço inválido';
                  }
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
                  if (parsed == null || parsed <= 0 || parsed > 600) {
                    return 'Informe entre 1 e 600 minutos';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _atualizarServico,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandYellow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                          'SALVAR ALTERAÇÕES',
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

  Widget _buildImageWidget() {
    // 1. Nova imagem recém-selecionada (Uint8List funciona perfeitamente na Web)
    if (_newImageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.memory(_newImageBytes!, fit: BoxFit.cover),
      );
    }

    // 2. Imagem que já estava salva no serviço em Base64
    if (_currentBase64Image != null && _currentBase64Image!.isNotEmpty) {
      try {
        final cleanBase64 = _currentBase64Image!
            .replaceAll('\n', '')
            .replaceAll('\r', '');
        return ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.memory(
            base64Decode(cleanBase64),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
            ),
          ),
        );
      } catch (_) {}
    }

    // 3. Sem imagem
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, color: brandYellow, size: 48),
        SizedBox(height: 8),
        Text(
          'Adicionar Foto',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
      ],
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
