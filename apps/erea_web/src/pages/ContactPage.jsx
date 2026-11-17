import React from 'react';
import { ArrowUpRight, MessageCircle, ShieldAlert } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Eyebrow, Reveal } from '../components/ui';

const WHATSAPP_NUMBER = '243817947605';
const WHATSAPP_MESSAGE = 'Bonjour eREA, je souhaite contacter l’assistance.';
const WHATSAPP_LINK = `https://wa.me/${WHATSAPP_NUMBER}?text=${encodeURIComponent(WHATSAPP_MESSAGE)}`;

export default function ContactPage() {
  return (
    <main className="bg-erea-paper">
      <header className="border-b border-erea-line bg-white">
        <div className="shell py-12 lg:py-16">
          <Reveal>
            <Eyebrow>Assistance · WhatsApp</Eyebrow>
            <div className="mt-5 grid grid-cols-1 gap-6 lg:grid-cols-12">
              <h1 className="display-lg lg:col-span-7">Contactez eREA sur WhatsApp.</h1>
              <p className="lead max-w-lg lg:col-span-5 lg:pt-2">
                Pour le moment, le contact avec eREA se fait directement sur WhatsApp au
                +243 817 947 605.
              </p>
            </div>
          </Reveal>
        </div>
      </header>

      <div className="shell grid grid-cols-1 gap-8 py-12 lg:grid-cols-12 lg:gap-12 lg:py-16">
        <Reveal className="lg:col-span-7">
          <section className="rounded-2xl border border-erea-line bg-white p-6 sm:p-8">
            <span className="grid h-12 w-12 place-items-center rounded-full bg-emerald-50 text-emerald-700">
              <MessageCircle className="h-6 w-6" aria-hidden="true" />
            </span>
            <h2 className="mt-5 font-display text-xl font-bold text-erea-ink">
              Écrire à l’assistance
            </h2>
            <p className="mt-2 max-w-md text-sm leading-relaxed text-erea-muted">
              Le bouton ouvre WhatsApp avec un message prérempli. Vous pourrez le compléter,
              le modifier et l’envoyer depuis WhatsApp.
            </p>
            <a
              href={WHATSAPP_LINK}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-primary mt-6 w-full sm:w-auto"
            >
              Ouvrir WhatsApp · +243 817 947 605
              <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
            </a>
            <p className="mt-4 text-[11px] leading-relaxed text-erea-muted">
              Ce site n’enregistre pas votre demande. Elle est transmise à eREA uniquement
              si vous l’envoyez dans WhatsApp.
            </p>
          </section>
        </Reveal>

        <Reveal delay={120} className="lg:col-span-5">
          <aside className="rounded-2xl border border-erea-line bg-erea-paper p-6">
            <h2 className="font-display text-sm font-bold text-erea-ink">
              Pour faciliter le traitement
            </h2>
            <p className="mt-3 text-sm leading-relaxed text-erea-muted">
              Indiquez le motif de votre demande et, si elle concerne une commande, sa
              référence et votre commune.
            </p>
            <div className="mt-5 flex items-start gap-3 rounded-xl border border-amber-200 bg-amber-50 p-4 text-xs leading-relaxed text-amber-950">
              <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
              <p>Ne communiquez jamais votre code PIN Mobile Money.</p>
            </div>
            <p className="mt-5 text-xs leading-relaxed text-erea-muted">
              Consultez aussi notre{' '}
              <Link to="/confidentialite" className="font-semibold text-erea-ink underline">
                politique de confidentialité
              </Link>
              .
            </p>
          </aside>
        </Reveal>
      </div>
    </main>
  );
}
