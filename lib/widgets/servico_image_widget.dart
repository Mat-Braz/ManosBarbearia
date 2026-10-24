import 'dart:convert';

import 'package:flutter/material.dart';

class ServicoImageWidget extends StatelessWidget {
  final String? imagemBase64;
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ServicoImageWidget({
    super.key,
    required this.imagemBase64,
    this.width = 60,
    this.height = 60,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    Widget conteudo;

    if (imagemBase64 == null || imagemBase64!.isEmpty) {
      conteudo = Container(
        color: Colors.grey[200],
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      );
    } else {
      try {
        conteudo = Image.memory(
          base64Decode(imagemBase64!),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey[200],
            child: const Icon(Icons.broken_image, color: Colors.grey),
          ),
        );
      } catch (e) {
        conteudo = Container(
          color: Colors.grey[200],
          child: const Icon(Icons.broken_image, color: Colors.grey),
        );
      }
    }

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(8),
      child: SizedBox(width: width, height: height, child: conteudo),
    );
  }
}
