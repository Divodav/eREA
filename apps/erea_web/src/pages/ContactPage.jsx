import React, { useState } from 'react';
import { MessageCircle, Mail, MapPin, Phone, Clock, Send, CheckCircle2, ArrowLeft } from 'lucide-react';
import { Link } from 'react-router-dom';

export default function ContactPage() {
  const [submitted, setSubmitted] = useState(false);
  const [formData, setFormData] = useState({
    name: '',
    phone: '',
    role: 'client',
    subject: 'general',
    message: ''
  });

  const handleSubmit = (e) => {
    e.preventDefault();
    setSubmitted(true);
  };

  return (
    <div className="py-16 bg-zinc-50 min-h-screen">
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
        
        {/* Breadcrumb / Back button */}
        <div className="mb-8">
          <Link
            to="/"
            className="inline-flex items-center gap-2 text-xs font-bold text-zinc-600 hover:text-black transition-colors"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>Retour à l'accueil</span>
          </Link>
        </div>

        {/* Header */}
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-12">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-erea-yellow/20 text-erea-black text-xs font-bold uppercase tracking-wider">
            <MessageCircle className="w-3.5 h-3.5" />
            Support Client & Partenaires
          </div>
          <h1 className="font-display font-black text-3xl sm:text-4xl text-zinc-950">
            Contactez l'Équipe eREA
          </h1>
          <p className="text-zinc-600 text-sm sm:text-base">
            Une question sur une réservation, un différend avec un artisan ou une candidature Pro ? Nous vous répondons rapidement 7 jours sur 7.
          </p>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          
          {/* Left Column: Direct channels & Kinshasa address */}
          <div className="lg:col-span-5 space-y-6">
            
            {/* WhatsApp Priority Card */}
            <div className="p-6 rounded-3xl bg-emerald-950 border border-emerald-800 text-white space-y-4 shadow-lg">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-emerald-500 flex items-center justify-center text-white">
                  <MessageCircle className="w-6 h-6" />
                </div>
                <div>
                  <h3 className="font-display font-bold text-base">Assistance WhatsApp</h3>
                  <p className="text-xs text-emerald-300">Canal le plus rapide · Réponse &lt; 5 min</p>
                </div>
              </div>
              <p className="text-xs text-emerald-100 leading-relaxed">
                Nos coordinateurs basés à Kinshasa sont disponibles pour débloquer toute situation de course ou de paiement en direct.
              </p>
              <a
                href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20j%27ai%20besoin%20d%27assistance"
                target="_blank"
                rel="noopener noreferrer"
                className="w-full inline-flex items-center justify-center gap-2 py-3 rounded-xl bg-emerald-500 hover:bg-emerald-400 text-black font-extrabold text-xs transition-colors shadow-sm"
              >
                <span>Ouvrir WhatsApp (+243 81 000 0000)</span>
              </a>
            </div>

            {/* Coordinates info */}
            <div className="p-6 rounded-3xl bg-white border border-zinc-200 space-y-4 text-xs sm:text-sm text-zinc-700 shadow-sm">
              <h4 className="font-display font-bold text-zinc-900 text-sm border-b border-zinc-100 pb-2">
                Coordonnées de l'Agence eREA
              </h4>
              
              <div className="flex items-start gap-3">
                <MapPin className="w-4 h-4 text-erea-yellow flex-shrink-0 mt-0.5" />
                <div>
                  <p className="font-bold text-zinc-900">Bureau Kinshasa :</p>
                  <p className="text-zinc-500">Immeuble Crown Tower, Boulevard du 30 Juin, Gombe</p>
                </div>
              </div>

              <div className="flex items-start gap-3">
                <Clock className="w-4 h-4 text-erea-yellow flex-shrink-0 mt-0.5" />
                <div>
                  <p className="font-bold text-zinc-900">Horaires du support :</p>
                  <p className="text-zinc-500">Du Lundi au Dimanche · 07h00 à 22h00 (GMT+1)</p>
                </div>
              </div>

              <div className="flex items-start gap-3">
                <Mail className="w-4 h-4 text-erea-yellow flex-shrink-0 mt-0.5" />
                <div>
                  <p className="font-bold text-zinc-900">Courriel général :</p>
                  <p className="text-zinc-500">support@erea-app.com</p>
                </div>
              </div>
            </div>

          </div>

          {/* Right Column: Contact & Dispute Form */}
          <div className="lg:col-span-7 bg-white p-8 sm:p-10 rounded-3xl border border-zinc-200 shadow-sm">
            {submitted ? (
              <div className="text-center py-12 space-y-4">
                <div className="w-14 h-14 rounded-full bg-emerald-100 text-emerald-600 flex items-center justify-center mx-auto">
                  <CheckCircle2 className="w-8 h-8" />
                </div>
                <h3 className="font-display font-bold text-xl text-zinc-900">Message bien transmis</h3>
                <p className="text-sm text-zinc-600 max-w-md mx-auto">
                  Notre équipe d'assistance a bien reçu votre demande et reviendra vers vous par SMS ou appel sous 2 heures.
                </p>
                <button
                  onClick={() => setSubmitted(false)}
                  className="px-6 py-2.5 rounded-xl bg-zinc-100 hover:bg-zinc-200 text-zinc-900 text-xs font-bold transition-colors"
                >
                  Envoyer un autre message
                </button>
              </div>
            ) : (
              <form onSubmit={handleSubmit} className="space-y-4">
                <h3 className="font-display font-bold text-lg text-zinc-900 mb-2">
                  Formulaire de contact & signalement
                </h3>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-xs font-bold text-zinc-700 mb-1">Votre Nom & Prénom</label>
                    <input
                      type="text"
                      required
                      placeholder="Ex: Sarah Lukusa"
                      value={formData.name}
                      onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                      className="w-full px-4 py-2.5 rounded-xl border border-zinc-200 text-sm focus:outline-none focus:ring-2 focus:ring-yellow-400"
                    />
                  </div>
                  <div>
                    <label className="block text-xs font-bold text-zinc-700 mb-1">Numéro Téléphone / WhatsApp</label>
                    <input
                      type="tel"
                      required
                      placeholder="+243 81 234 5678"
                      value={formData.phone}
                      onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                      className="w-full px-4 py-2.5 rounded-xl border border-zinc-200 text-sm focus:outline-none focus:ring-2 focus:ring-yellow-400"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-xs font-bold text-zinc-700 mb-1">Vous êtes</label>
                    <select
                      value={formData.role}
                      onChange={(e) => setFormData({ ...formData, role: e.target.value })}
                      className="w-full px-4 py-2.5 rounded-xl border border-zinc-200 text-sm focus:outline-none focus:ring-2 focus:ring-yellow-400 bg-white"
                    >
                      <option value="client">Client particulier</option>
                      <option value="pro">Artisan / Prestataire Pro</option>
                      <option value="salon">Salon partenaire</option>
                      <option value="other">Autre / Partenariat</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-xs font-bold text-zinc-700 mb-1">Motif de votre message</label>
                    <select
                      value={formData.subject}
                      onChange={(e) => setFormData({ ...formData, subject: e.target.value })}
                      className="w-full px-4 py-2.5 rounded-xl border border-zinc-200 text-sm focus:outline-none focus:ring-2 focus:ring-yellow-400 bg-white"
                    >
                      <option value="general">Renseignement général</option>
                      <option value="booking">Assistance sur une réservation</option>
                      <option value="payment">Question de paiement / Mobile Money</option>
                      <option value="dispute">Signalement de litige ou retard</option>
                      <option value="pro_onboarding">Candidature prestataire eREA Pro</option>
                    </select>
                  </div>
                </div>

                <div>
                  <label className="block text-xs font-bold text-zinc-700 mb-1">Message détaillé</label>
                  <textarea
                    required
                    rows={4}
                    placeholder="Décrivez votre demande ou la situation rencontrée avec précision..."
                    value={formData.message}
                    onChange={(e) => setFormData({ ...formData, message: e.target.value })}
                    className="w-full px-4 py-2.5 rounded-xl border border-zinc-200 text-sm focus:outline-none focus:ring-2 focus:ring-yellow-400"
                  />
                </div>

                <button
                  type="submit"
                  className="w-full py-3.5 rounded-xl bg-erea-yellow hover:bg-erea-yellowHover text-erea-black font-extrabold text-sm shadow-sm transition-all flex items-center justify-center gap-2"
                >
                  <Send className="w-4 h-4" />
                  <span>Envoyer mon message</span>
                </button>
              </form>
            )}
          </div>

        </div>

      </div>
    </div>
  );
}
