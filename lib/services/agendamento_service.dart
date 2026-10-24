import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class AgendamentoService {
  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;
  final http.Client? client;
  AgendamentoService({this.auth, this.firestore, this.client});

  String newRequestId() {
    final random = Random.secure();
    return base64Url.encode(List.generate(24, (_) => random.nextInt(256)));
  }

  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    final user = (auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) throw Exception('Entre na sua conta.');
    final token = await user.getIdToken();
    const baseUrl = String.fromEnvironment(
      'AGENDA_API_URL',
      defaultValue: 'http://127.0.0.1:3030',
    );
    late final http.Response response;
    try {
      response = await (client?.post ?? http.post)(
        Uri.parse('$baseUrl/$name'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'data': data}),
      ).timeout(const Duration(seconds: 30));
    } on http.ClientException {
      throw Exception(
        'Não foi possível conectar ao servidor local. Verifique se npm start está aberto e o endereço AGENDA_API_URL.',
      );
    } on TimeoutException {
      throw Exception(
        'O servidor local demorou para responder. Verifique a conexão e tente novamente.',
      );
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['error'] != null) {
      throw Exception(
        (body['error'] as Map)['message'] ??
            'Não foi possível atualizar a agenda.',
      );
    }
    if (response.statusCode != 200) {
      throw Exception('Agenda indisponível. Tente novamente.');
    }
    return Map<String, dynamic>.from(body['result'] as Map);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamAppointments(bool admin) {
    final db = firestore ?? FirebaseFirestore.instance;
    final uid = (auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) return const Stream.empty();
    final ref = db.collection('agendamentos');
    return (admin ? ref : ref.where('userId', isEqualTo: uid)).snapshots();
  }
}
