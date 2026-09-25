import 'package:flutter/material.dart';

class ReaColors {
  ReaColors._();

  // Couleurs primaires REA
  static const Color yellow = Color(0xFFFFC400);    // Jaune REA — couleur signature
  static const Color black = Color(0xFF111111);     // Noir profond
  static const Color dark = Color(0xFF292929);      // Anthracite
  static const Color white = Color(0xFFFFFFFF);     // Blanc
  static const Color grey = Color(0xFFF5F5F5);      // Gris clair

  // Couleurs fonctionnelles
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF97316);
  static const Color info = Color(0xFF3B82F6);

  // Statuts réservation
  static const Color statusPending = Color(0xFF9CA3AF);
  static const Color statusAccepted = Color(0xFF3B82F6);
  static const Color statusInProgress = Color(0xFFFFC400);
  static const Color statusDone = Color(0xFF22C55E);
  static const Color statusCancelled = Color(0xFFEF4444);
}
