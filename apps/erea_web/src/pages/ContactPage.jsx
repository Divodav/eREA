import React, { useState } from 'react';
import { ArrowUpRight, CheckCircle2, Clock3, Mail, MapPin, MessageCircle, Send } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Eyebrow, Reveal } from '../components/ui';

const SUBJECTS = [
  ['general', 'Renseignement général'],
  ['booking', 'Assistance sur une réservation'],
  ['payment', 'Paiement / Mobile Money'],
  ['dispute', 'Litige, retard ou incident'],
  ['pro_onboarding', 'Candidature prestataire eREA Pro'],
];

const INITIAL = {
  name: '',
  phone: '',
  role: 'client',
  subject: 'general',
  message: '',
  consent: false,
};

export default function ContactPage() {
  const [form, setForm] = useState(INITIAL);
  const [reference, setReference] = useState('');
  const [error, setError] = useState('');

  const update = (key) => (event) =>
    setForm((current) => ({
      ...current,
      [key]: event.target.type === 'checkbox' ? event.target.checked : event.target.value,
    }));

  const onSubmit = (event) => {
    event.preventDefault();
    if (!form.consent) {
      setError('Merci d’accepter la politique de confidentialité pour envoyer le message.');
      return;
    }
    if (form.message.trim().length < 20) {
      setError('Décrivez votre demande en au moins 20 caractères.');
      return;
    }
    setError('');
    setReference(`EREA-${Date.now().toString(36).toUpperCase().slice(-6)}`);
  };

  return (
    <main className="bg-erea-paper">
      <header className="border-b border-erea-line bg-white">
        <div className="shell py-12 lg:py-16">
          <Reveal>
            <Eyebrow>Assistance · Kinshasa</Eyebrow>
            <div className="mt-5 grid grid-cols-1 gap-6 lg:grid-cols-12">
              <h1 className="display-lg lg:col-span-7">Parlons de votre demande.</h1>
              <p className="lead max-w-lg lg:col-span-5 lg:pt-2">
                Réservation à modifier, paiement à vérifier, candidature Pro :
                l’équipe répond 7 jours sur 7, de 07 h à 22 h (GMT+1).
              </p>
            </div>
          </Reveal>
        </div>
      </header>

      <div className="shell grid grid-cols-1 gap-10 py-12 lg:grid-cols-12 lg:gap-12 lg:py-16">
        <div className="lg:col-span-7">
          <Reveal>
            {reference ? (
              <div className="rounded-2xl border border-erea-line bg-white p-8">
                <span className="grid h-12 w-12 place-items-center rounded-full bg-emerald-50 text-emerald-600">
                  <CheckCircle2 className="h-6 w-6" aria-hidden="true" />
                </span>
                <h2 className="mt-5 font-display text-xl font-bold text-erea-ink">
                  Message enregistré
                </h2>
                <p className="mt-2 max-w-md text-sm leading-relaxed text-erea-muted">
                  Votre demande porte la référence{' '}
                  <strong className="font-semibold text-erea-ink">{reference}</strong>.
                  Un coordinateur vous rappelle sous 2 heures ouvrées au numéro indiqué.
                </p>
                <div className="mt-6 flex flex-wrap gap-3">
                  <button
                    type="button"
                    onClick={() => {
                      setReference('');
                      setForm(INITIAL);
                    }}
                    className="btn btn-outline btn-sm"
                  >
                    Envoyer une autre demande
                  </button>
                  <Link to="/#faq" className="btn btn-dark btn-sm">
                    Consulter la FAQ
                  </Link>
                </div>
              </div>
            ) : (
              <form
                onSubmit={onSubmit}
                noValidate
                className="rounded-2xl border border-erea-line bg-white p-6 sm:p-8"
              >
                <div className="flex items-baseline justify-between gap-4">
                  <h2 className="font-display text-lg font-bold text-erea-ink">
                    Formulaire de contact
                  </h2>
                  <span className="text-[11px] text-erea-muted">Réponse &lt; 2 h</span>
                </div>
                <p className="mt-2 text-xs leading-relaxed text-erea-muted">
                  Les champs marqués d’un astérisque sont nécessaires au traitement de
                  votre demande.
                </p>

                {error ? (
                  <p
                    role="alert"
                    className="mt-4 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-xs font-medium text-red-700"
                  >
                    {error}
                  </p>
                ) : null}

                <div className="mt-6 grid grid-cols-1 gap-5 sm:grid-cols-2">
                  <div>
                    <label className="field-label" htmlFor="name">
                      Nom et prénom *
                    </label>
                    <input
                      id="name"
                      className="field"
                      required
                      autoComplete="name"
                      placeholder="Sarah Lukusa"
                      value={form.name}
                      onChange={update('name')}
                    />
                  </div>
                  <div>
                    <label className="field-label" htmlFor="phone">
                      Téléphone / WhatsApp *
                    </label>
                    <div className="flex items-center gap-2">
                      <span className="inline-flex h-[46px] items-center rounded-xl border border-erea-line bg-erea-paper px-3 text-xs font-semibold text-erea-muted">
                        +243
                      </span>
                      <input
                        id="phone"
                        className="field"
                        required
                        inputMode="tel"
                        autoComplete="tel"
                        placeholder="81 234 5678"
                        value={form.phone}
                        onChange={update('phone')}
                      />
                    </div>
                  </div>
                  <div>
                    <label className="field-label" htmlFor="role">
                      Vous êtes
                    </label>
                    <select id="role" className="field field-select" value={form.role} onChange={update('role')}>
                      <option value="client">Client particulier</option>
                      <option value="pro">Artisan / prestataire Pro</option>
                      <option value="salon">Salon partenaire</option>
                      <option value="other">Autre / partenariat</option>
                    </select>
                  </div>
                  <div>
                    <label className="field-label" htmlFor="subject">
                      Motif de la demande
                    </label>
                    <select
                      id="subject"
                      className="field field-select"
                      value={form.subject}
                      onChange={update('subject')}
                    >
                      {SUBJECTS.map(([value, label]) => (
                        <option key={value} value={value}>
                          {label}
                        </option>
                      ))}
                    </select>
                  </div>
                </div>

                <div className="mt-5">
                  <label className="field-label" htmlFor="message">
                    Votre message *
                  </label>
                  <textarea
                    id="message"
                    className="field min-h-[132px] resize-y"
                    required
                    rows={5}
                    placeholder="Décrivez la situation : référence de commande, date, commune, montant concerné…"
                    value={form.message}
                    onChange={update('message')}
                  />
                  <p className="mt-1.5 text-[11px] text-erea-muted">
                    Ne communiquez jamais votre code secret Mobile Money.
                  </p>
                </div>

                <label className="mt-5 flex items-start gap-3 text-xs leading-relaxed text-erea-muted">
                  <input
                    type="checkbox"
                    checked={form.consent}
                    onChange={update('consent')}
                    className="mt-0.5 h-4 w-4 rounded border-erea-line text-erea-ink focus:ring-erea-yellow"
                  />
                  <span>
                    J’accepte que mes données soient traitées pour répondre à ma demande,
                    conformément à la{' '}
                    <Link
                      to="/confidentialite"
                      className="font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-2"
                    >
                      politique de confidentialité
                    </Link>
                    .
                  </span>
                </label>

                <button type="submit" className="btn btn-primary mt-6 w-full sm:w-auto">
                  <Send className="h-4 w-4" aria-hidden="true" />
                  Envoyer ma demande
                </button>
              </form>
            )}
          </Reveal>
        </div>

        <aside className="lg:col-span-5">
          <Reveal delay={80}>
            <div className="rounded-2xl bg-erea-onyx p-6 text-white">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-erea-yellow">
                    Canal prioritaire
                  </p>
                  <h2 className="mt-2 font-display text-lg font-bold text-white">
                    WhatsApp support
                  </h2>
                </div>
                <MessageCircle className="h-5 w-5 text-erea-yellow" aria-hidden="true" />
              </div>
              <p className="mt-3 text-xs leading-relaxed text-white/60">
                Les coordinateurs de Kinshasa traitent en direct les blocages de commande et
                de paiement.
              </p>
              <a
                href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20j%27ai%20besoin%20d%27assistance"
                target="_blank"
                rel="noopener noreferrer"
                className="btn btn-primary mt-5 w-full"
              >
                Ouvrir WhatsApp
                <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
              </a>
              <p className="mt-3 text-center text-[11px] text-white/40">
                +243 81 000 0000 · 7j/7, 07 h – 22 h
              </p>
            </div>
          </Reveal>

          <Reveal delay={140}>
            <div className="mt-6 rounded-2xl border border-erea-line bg-white p-6">
              <h2 className="font-display text-sm font-bold text-erea-ink">
                Coordonnées de l’agence
              </h2>
              <dl className="mt-5 space-y-5 text-[0.8125rem]">
                <div className="flex items-start gap-3">
                  <MapPin className="mt-0.5 h-4 w-4 shrink-0 text-erea-ink" aria-hidden="true" />
                  <div>
                    <dt className="font-semibold text-erea-ink">Bureau</dt>
                    <dd className="mt-0.5 leading-relaxed text-erea-muted">
                      Immeuble Crown Tower, Boulevard du 30 Juin, Gombe, Kinshasa
                    </dd>
                  </div>
                </div>
                <div className="flex items-start gap-3">
                  <Clock3 className="mt-0.5 h-4 w-4 shrink-0 text-erea-ink" aria-hidden="true" />
                  <div>
                    <dt className="font-semibold text-erea-ink">Horaires</dt>
                    <dd className="mt-0.5 text-erea-muted">Tous les jours · 07 h – 22 h (GMT+1)</dd>
                  </div>
                </div>
                <div className="flex items-start gap-3">
                  <Mail className="mt-0.5 h-4 w-4 shrink-0 text-erea-ink" aria-hidden="true" />
                  <div>
                    <dt className="font-semibold text-erea-ink">Email</dt>
                    <dd className="mt-0.5">
                      <a
                        href="mailto:support@erea-app.com"
                        className="text-erea-muted underline decoration-erea-line decoration-1 underline-offset-4 hover:text-erea-ink"
                      >
                        support@erea-app.com
                      </a>
                    </dd>
                  </div>
                </div>
              </dl>
              <div className="mt-6 border-t border-erea-line pt-4 text-[11px] leading-relaxed text-erea-muted">
                Pour les urgences de sécurité, précisez « URGENCE » dans l’objet de votre
                message WhatsApp.
              </div>
            </div>
          </Reveal>

          <Reveal delay={200}>
            <div className="mt-6 rounded-2xl border border-erea-line bg-erea-paper p-5">
              <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
                Documents utiles
              </p>
              <nav className="mt-3 flex flex-col gap-2 text-[0.8125rem]">
                {[
                  ['Conditions générales', '/cgu'],
                  ['Politique de confidentialité', '/confidentialite'],
                  ['Mentions légales', '/mentions-legales'],
                  ['Questions fréquentes', '/#faq'],
                ].map(([label, href]) => (
                  <Link
                    key={href}
                    to={href}
                    className="inline-flex items-center justify-between gap-3 border-b border-erea-line py-2 text-erea-body last:border-0 hover:text-erea-ink"
                  >
                    {label}
                    <ArrowUpRight className="h-3.5 w-3.5 text-erea-muted" aria-hidden="true" />
                  </Link>
                ))}
              </nav>
            </div>
          </Reveal>
        </aside>
      </div>
    </main>
  );
}
