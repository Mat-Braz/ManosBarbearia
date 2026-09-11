class ServicoModel {
  final String? id;
  final String userId;
  final String nome;
  final String descricao;
  final double preco;
  final int tempoMinutos;
  final String? imagemBase64;

  ServicoModel({
    this.id,
    required this.userId,
    required this.nome,
    required this.descricao,
    required this.preco,
    required this.tempoMinutos,
    this.imagemBase64,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'nome': nome,
      'descricao': descricao,
      'preco': preco,
      'tempoMinutos': tempoMinutos,
      'imagemBase64': imagemBase64,
    };
  }

  factory ServicoModel.fromMap(Map<String, dynamic> map, String docId) {
    return ServicoModel(
      id: docId,
      userId: map['userId'] ?? '',
      nome: map['nome'] ?? '',
      descricao: map['descricao'] ?? '',
      preco: (map['preco'] is num) ? (map['preco'] as num).toDouble() : 0.0,
      tempoMinutos: (map['tempoMinutos'] is num)
          ? (map['tempoMinutos'] as num).toInt()
          : 0,
      imagemBase64: map['imagemBase64'] as String?,
    );
  }

  ServicoModel copyWith({
    String? id,
    String? userId,
    String? nome,
    String? descricao,
    double? preco,
    int? tempoMinutos,
    String? imagemBase64,
  }) {
    return ServicoModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      preco: preco ?? this.preco,
      tempoMinutos: tempoMinutos ?? this.tempoMinutos,
      imagemBase64: imagemBase64 ?? this.imagemBase64,
    );
  }
}
