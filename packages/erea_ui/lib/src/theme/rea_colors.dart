import 'package:flutter/material.dart';

class ReaColors {
  ReaColors._();

  // Couleurs primaires REA
  static const Color yellow = Color(0xFFFFCC00); // Accent numérique eREA
  static const Color goldLight = Color(0xFFFFF6D1);
  static const Color goldDark = Color(0xFFE6B800);
  static const Color black = Color(0xFF0F0F11); // Noir onyx
  static const Color dark = Color(0xFF18181B); // Anthracite zinc-900
  static const Color darkCard = Color(0xFF1A1A1E); // Surface carte sombre
  static const Color darkBorder = Color(0xFF2E2E34); // Bordure sombre
  static const Color white = Color(0xFFFFFFFF); // Blanc
  static const Color grey = Color(0xFFFBFBF8); // Fond clair doux
  static const Color greyCard = Color(0xFFFFFFFF); // Carte blanche
  static const Color greyBorder = Color(0xFFE6E3DC); // Bordure claire
  static const Color textMuted = Color(0xFF6D6D74);
  static const Color textSubtle = Color(0xFF9CA3AF);

  // Surfaces chaudes (thème clair)
  static const Color warmSurface = Color(0xFFF7F4EC); // Fond de bloc crème
  static const Color hairline = Color(0xFFE8E4DA); // Filet de séparation
  static const Color accentInk = Color(0xFF7A5200); // Texte d'accent sur clair

  // Thème sombre (Pro)
  static const Color darkHero = Color(0xFF101013); // Carte héros (LIVE, profil)
  static const Color darkRaised = Color(0xFF26262B); // Bloc surélevé
  static const Color darkTextMuted = Color(0xFFA1A1AA); // Texte secondaire
  static const Color darkTextSoft = Color(0xFFD4D4D8); // Texte tertiaire clair

  // Marques tierces
  static const Color whatsapp = Color(0xFF25D366);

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
  static const Color statusInProgress = yellow;
  static const Color statusDone = Color(0xFF10B981);
  static const Color statusCancelled = Color(0xFFEF4444);
}
