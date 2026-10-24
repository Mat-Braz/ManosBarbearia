import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/servico_model.dart';
import 'admin_service.dart';

class ServicoService {
  final FirebaseFirestore? firestore;
  final AdminService? admin;

  ServicoService({this.firestore, this.admin});

  FirebaseFirestore get _firestore => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _servicosRef => _firestore.collection('servicos');

  // ==========================================================
  // CREATE (CRIAR)
  // ==========================================================
  Future<String> createServico({required ServicoModel servico}) async {
    await (admin ?? AdminService()).requireAdmin();
    final docRef = _servicosRef.doc();

    final novoServico = servico.copyWith(id: docRef.id);

    await docRef.set(novoServico.toMap());
    return docRef.id;
  }

  // ==========================================================
  // READ (LER / LISTAR)
  // ==========================================================
  Future<ServicoModel?> getServicoById(String id) async {
    final doc = await _servicosRef.doc(id).get();
    if (doc.exists && doc.data() != null) {
      return ServicoModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  Stream<List<ServicoModel>> streamServicos([String? userId]) {
    return _servicosRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ServicoModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // ==========================================================
  // UPDATE (ATUALIZAR)
  // ==========================================================
  Future<void> updateServico({required ServicoModel servico}) async {
    await (admin ?? AdminService()).requireAdmin();
    if (servico.id == null || servico.id!.isEmpty) {
      throw Exception("O ID do serviço é obrigatório para atualização.");
    }

    final dadosAtualizados = servico.toMap();
    dadosAtualizados['updatedAt'] = FieldValue.serverTimestamp();

    await _servicosRef.doc(servico.id).update(dadosAtualizados);
  }

  // ==========================================================
  // DELETE (EXCLUIR)
  // ==========================================================
  Future<void> deleteServico(String servicoId) async {
    await (admin ?? AdminService()).requireAdmin();
    await _servicosRef.doc(servicoId).delete();
  }
}
