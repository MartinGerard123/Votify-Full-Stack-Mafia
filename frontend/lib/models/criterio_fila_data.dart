import 'package:flutter/material.dart';

/// Estado de una fila de criterio en el panel de configuración multicriterio
class CriterioFilaData {
  int? idCriterio;           // null si es personalizado
  bool esPersonalizado = false;
  TextEditingController nombreController;
  TextEditingController valorMinController;
  TextEditingController valorMaxController;
  TextEditingController pesoController;

  CriterioFilaData()
      : nombreController = TextEditingController(),
        valorMinController = TextEditingController(text: '0'),
        valorMaxController = TextEditingController(text: '10'),
        pesoController = TextEditingController();

  void dispose() {
    nombreController.dispose();
    valorMinController.dispose();
    valorMaxController.dispose();
    pesoController.dispose();
  }
}
