import React from 'react';
import { Link } from 'react-router-dom';
import { MapPin, Phone, Mail, MessageCircle, ShieldCheck, Heart } from 'lucide-react';

export default function Footer() {
  const currentYear = new Date().getFullYear();

  return (
    <footer className="bg-zinc-950 text-zinc-400 border-t border-zinc-800">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pt-16 pb-12">
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-5 gap-10 pb-12 border-b border-zinc-800">
          {/* Brand & About */}
          <div className="lg:col-span-2 space-y-4">
            <Link to="/" className="flex items-center group py-1">
              <img
                src="/logo_dark.png"
                alt="eREA — Votre style, en un clic."
                className="h-12 w-auto object-contain group-hover:scale-105 transition-transform duration-200"
              />
            </Link>
            <p className="text-sm text-zinc-400 leading-relaxed pr-6">
              Première plateforme numérique de réservation de soins de beauté et de bien-être à Kinshasa. Coiffeurs, barbiers, maquilleuses et esthéticiennes certifiés, disponibles à domicile ou dans leurs salons partenaires dans les 24 communes.
            </p>
            <div className="flex items-center gap-3 pt-2">
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-emerald-950/80 text-emerald-400 border border-emerald-800 text-xs font-semibold">
                <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse"></span>
                Réseau actif 7j/7 · Kinshasa
              </span>
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-zinc-900 text-zinc-300 border border-zinc-800 text-xs font-semibold">
                <ShieldCheck className="w-3.5 h-3.5 text-erea-yellow" />
                Artisans KYC Vérifiés
              </span>
            </div>
          </div>

          {/* Services Links */}
          <div className="space-y-3">
            <h4 className="text-white text-sm font-bold uppercase tracking-wider font-display">
              Prestations
            </h4>
            <ul className="space-y-2 text-sm">
              <li><a href="#services" className="hover:text-white transition-colors">Coiffure & Tresses</a></li>
              <li><a href="#services" className="hover:text-white transition-colors">Barbier & Dégradés</a></li>
              <li><a href="#services" className="hover:text-white transition-colors">Manucure & Onglerie</a></li>
              <li><a href="#services" className="hover:text-white transition-colors">Maquillage Professionnel</a></li>
              <li><a href="#services" className="hover:text-white transition-colors">Massages & Soins Spa</a></li>
              <li><a href="#couverture" className="hover:text-white transition-colors">Intervention à Domicile</a></li>
            </ul>
          </div>

          {/* Artisans & Plateforme */}
          <div className="space-y-3">
            <h4 className="text-white text-sm font-bold uppercase tracking-wider font-display">
              Professionnels
            </h4>
            <ul className="space-y-2 text-sm">
              <li><a href="#devenir-pro" className="hover:text-white transition-colors">Devenir Prestataire eREA</a></li>
              <li><a href="#devenir-pro" className="hover:text-white transition-colors">Rémunération & Commission 20%</a></li>
              <li><a href="#devenir-pro" className="hover:text-white transition-colors">Processus de vérification KYC</a></li>
              <li><a href="#telecharger" className="hover:text-white transition-colors">Télécharger eREA Pro APK</a></li>
              <li><a href="#faq" className="hover:text-white transition-colors">Aide Prestataire</a></li>
            </ul>
          </div>

          {/* Legal & Contact */}
          <div className="space-y-3">
            <h4 className="text-white text-sm font-bold uppercase tracking-wider font-display">
              Informations & Légal
            </h4>
            <ul className="space-y-2 text-sm">
              <li><Link to="/cgu" className="hover:text-white transition-colors">Conditions Générales (CGU)</Link></li>
              <li><Link to="/confidentialite" className="hover:text-white transition-colors">Politique de Confidentialité</Link></li>
              <li><Link to="/mentions-legales" className="hover:text-white transition-colors">Mentions Légales</Link></li>
              <li><Link to="/contact" className="hover:text-white transition-colors">Assistance & Litiges</Link></li>
              <li className="pt-2">
                <a
                  href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20j%27ai%20une%20question"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-2 px-3 py-1.5 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white text-xs font-bold transition-colors"
                >
                  <MessageCircle className="w-3.5 h-3.5" />
                  Support WhatsApp 7j/7
                </a>
              </li>
            </ul>
          </div>
        </div>

        {/* Bottom bar */}
        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-zinc-500">
          <p>© {currentYear} eREA SARL · RCCM CD/KIN/RCCM/24-B-01429 · ID Nat 01-G4700-N88129Q · Kinshasa, RDC.</p>
          <p className="flex items-center gap-1">
            Fait avec passion pour l'artisanat congolais <Heart className="w-3.5 h-3.5 text-red-500 fill-red-500 inline" /> à Kinshasa.
          </p>
        </div>
      </div>
    </footer>
  );
}
