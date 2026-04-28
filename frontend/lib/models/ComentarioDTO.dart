import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;


class ComentarioDTO {
  final String categoria;
  final String comentario;

  ComentarioDTO({required this.categoria, required this.comentario});

  factory ComentarioDTO.fromJson(Map<String, dynamic> json) {
    String categoria = 'Categoría General';

    if (json['categoria'] != null) {
      if (json['categoria'] is String) {
        categoria = json['categoria'];
      } else if (json['categoria'] is Map && json['categoria']['nombre'] != null) {
        categoria = json['categoria']['nombre'].toString();
      }
    } else if (json['nombreCategoria'] != null) {
      categoria = json['nombreCategoria'].toString();
    } else if (json['votacion'] is Map && json['votacion']['nombre'] != null) {
      categoria = json['votacion']['nombre'].toString();
    } else if (json['nombre'] != null) {
      categoria = json['nombre'].toString();
    }

    return ComentarioDTO(
      categoria: categoria,
      comentario: json['comentario'] ?? '',
    );
  }
}