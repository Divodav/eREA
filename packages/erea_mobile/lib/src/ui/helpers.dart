import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:erea_ui/erea_ui.dart';

import '../controller.dart';
import '../domain.dart';
import '../../l10n/french_catalog.dart';

const gold = ReaColors.yellow;
const ink = ReaColors.black;
const success = ReaColors.success;
const danger = ReaColors.error;

String tr(String value) => frenchMessages[value] ?? value;

AppController app(BuildContext context) => context.read<AppController>();

void open(BuildContext context, Widget page) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => BlocProvider.value(value: app(context), child: page),
  ),
);

void back(BuildContext context) => Navigator.of(context).pop();

Future<bool> confirm(
  BuildContext context,
  String title,
  String body, {
  String action = 'Confirmer',
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? ReaColors.darkCard
          : ReaColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr(title),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  tr(body),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                ReaButton(
                  label: tr(action),
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 10),
                ReaButton(
                  label: tr('Retour'),
                  isSecondary: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ),
      ),
    ) ??
    false;

/// Ouvre WhatsApp sur la conversation avec [number] : l'appel WhatsApp se
/// lance ensuite d'un appui (aucun lien ne démarre l'appel directement).
/// Repli : lien wa.me (WhatsApp ou WhatsApp Business), puis appel normal.
Future<void> contact(BuildContext context, String number) async {
  final normalized = phone(number);
  final digits = normalized.substring(1);
  final whatsapp = Uri.parse('whatsapp://send?phone=$digits');
  try {
    if (await canLaunchUrl(whatsapp) &&
        await launchUrl(whatsapp, mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {}
  try {
    if (await launchUrl(
      Uri.parse('https://wa.me/$digits'),
      mode: LaunchMode.externalNonBrowserApplication,
    )) {
      return;
    }
  } catch (_) {}
  if (!context.mounted) return;
  if (await confirm(
    context,
    'WhatsApp indisponible',
    'Souhaitez-vous appeler ce numéro par téléphone ?',
    action: 'Appeler',
  )) {
    await launchUrl(Uri.parse('tel:$normalized'));
  }
}
