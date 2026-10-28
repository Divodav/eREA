import 'package:flutter/material.dart';

class ReaColors {
  ReaColors._();

  // Couleurs primaires REA
  static const Color yellow = Color(
    0xFFFFC400,
  ); // Jaune REA — couleur signature
  static const Color goldLight = Color(0xFFFFE58F);
  static const Color goldDark = Color(0xFFD49A00);
  static const Color black = Color(0xFF111111); // Noir profond
  static const Color dark = Color(0xFF18181B); // Anthracite zinc-900
  static const Color darkCard = Color(0xFF1E1E22); // Surface carte sombre
  static const Color darkBorder = Color(0xFF2E2E34); // Bordure sombre
  static const Color white = Color(0xFFFFFFFF); // Blanc
  static const Color grey = Color(0xFFF8F9FA); // Fond clair doux
  static const Color greyCard = Color(0xFFFFFFFF); // Carte blanche
  static const Color greyBorder = Color(0xFFE5E7EB); // Bordure claire
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textSubtle = Color(0xFF9CA3AF);

  // Couleurs fonctionnelles
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF97316);
  static const Color warningLight = Color(0xFFFFEDD5);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // Statuts réservation
  static const Color statusPending = Color(0xFF9CA3AF);
  static const Color statusAccepted = Color(0xFF3B82F6);
  static const Color statusInProgress = Color(0xFFFFC400);
  static const Color statusDone = Color(0xFF10B981);
  static const Color statusCancelled = Color(0xFFEF4444);
}
