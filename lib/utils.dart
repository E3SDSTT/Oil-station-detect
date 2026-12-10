import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

String formaterDistance(double metres) => metres < 1000
    ? '${metres.round()} m'
    : '${(metres / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

String formaterPrix(double? prix) {
  if (prix == null) return '';
  final entier = prix.round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ' ',
      );
  return '$entier FCFA';
}

/// Ne garde que les chiffres et le "+" initial.
String nettoyerTelephone(String tel) {
  final t = tel.trim();
  final chiffres = t.replaceAll(RegExp(r'[^0-9]'), '');
  return t.startsWith('+') ? '+$chiffres' : chiffres;
}

Future<void> ouvrirLien(BuildContext context, Uri uri) async {
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Impossible d'ouvrir ce lien.")),
    );
  }
}

Uri lienAppel(String tel) => Uri(scheme: 'tel', path: nettoyerTelephone(tel));

Uri lienWhatsApp(String tel, {String? message}) => Uri.https(
      'wa.me',
      '/${nettoyerTelephone(tel).replaceAll('+', '')}',
      message == null ? null : {'text': message},
    );

Uri lienItineraire(LatLng destination) => Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',
        'destination': '${destination.latitude},${destination.longitude}',
      },
    );

/// « il y a 5 min », « il y a 2 h », « il y a 3 j ».
String formaterIlYa(DateTime date, {DateTime? maintenant}) {
  final d = (maintenant ?? DateTime.now()).difference(date);
  if (d.inMinutes < 1) return "à l'instant";
  if (d.inMinutes < 60) return 'il y a ${d.inMinutes} min';
  if (d.inHours < 24) return 'il y a ${d.inHours} h';
  return 'il y a ${d.inDays} j';
}

/// Lit un prix saisi (« 1 250 », « 700,5 »). `null` si vide ou invalide.
double? lirePrix(String texte) {
  final p = double.tryParse(
      texte.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));
  return (p == null || p < 0) ? null : p;
}
