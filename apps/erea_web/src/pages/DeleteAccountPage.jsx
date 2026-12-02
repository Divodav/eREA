import React, { useEffect } from 'react';
import { ArrowLeft, ArrowUpRight, Check, Mail, ShieldAlert, Trash2 } from 'lucide-react';
import { Link } from 'react-router-dom';

const PRIVACY_EMAIL = 'privacy@erea-app.com';
const EMAIL_SUBJECT = 'Demande de suppression de compte eREA';
const EMAIL_BODY = [
  'Bonjour eREA,',
  '',
  'Je souhaite demander la suppression de mon compte et des données associées.',
  '',
  'Application utilisée (eREA Client ou eREA Pro) :',
  'Adresse e-mail du compte :',
  'Numéro de téléphone lié au compte (facultatif) :',
  '',
  'Merci de me confirmer la réception de ma demande et de m’indiquer les données qui doivent éventuellement être conservées, ainsi que leur durée de conservation.',
  '',
  'Cordialement,',
].join('\n');

const EMAIL_LINK = `mailto:${PRIVACY_EMAIL}?subject=${encodeURIComponent(EMAIL_SUBJECT)}&body=${encodeURIComponent(EMAIL_BODY)}`;

export default function DeleteAccountPage() {
  useEffect(() => {
    const previousTitle = document.title;
    const description = document.querySelector('meta[name="description"]');
    const previousDescription = description?.content;

    document.title = 'Suppression de compte eREA';
    if (description) {
      description.content =
        'Demandez la suppression de votre compte eREA Client ou eREA Pro et des données qui y sont associées.';
    }

    return () => {
      document.title = previousTitle;
      if (description && previousDescription) description.content = previousDescription;
    };
  }, []);

  return (
    <main className="bg-erea-paper">
      <header className="border-b border-white/10 bg-erea-onyx text-white">
        <div className="shell py-10 sm:py-14">
          <Link
            to="/confidentialite#droits"
            className="inline-flex items-center gap-2 text-xs font-semibold text-white/60 transition-colors hover:text-white"
          >
            <ArrowLeft className="h-4 w-4" aria-hidden="true" />
            Confidentialité et vos droits
          </Link>
          <div className="mt-8 max-w-3xl">
            <p className="eyebrow text-erea-yellow">Suppression de compte</p>
            <h1 className="mt-5 font-display text-[clamp(2rem,5vw,3.5rem)] font-extrabold leading-[1.03] tracking-tightest text-white">
              Demander la suppression de votre compte eREA
            </h1>
            <p className="mt-5 max-w-2xl text-base leading-relaxed text-white/65 sm:text-lg">
              Vous pouvez envoyer une demande pour votre compte <strong className="text-white">eREA Client</strong> ou{' '}
              <strong className="text-white">eREA Pro</strong> depuis cette page, même si vous n’avez plus accès à l’application.
            </p>
          </div>
        </div>
      </header>

      <div className="shell grid gap-8 py-10 sm:py-14 lg:grid-cols-12 lg:gap-12">
        <section className="lg:col-span-7" aria-labelledby="demande-title">
          <div className="rounded-2xl border border-erea-line bg-white p-6 shadow-card sm:p-9">
            <span className="grid h-12 w-12 place-items-center rounded-full bg-erea-yellow/20 text-erea-ink">
              <Trash2 className="h-5 w-5" aria-hidden="true" />
            </span>
            <h2 id="demande-title" className="mt-5 font-display text-xl font-bold text-erea-ink sm:text-2xl">
              Envoyer une demande
            </h2>
            <ol className="mt-6 space-y-5 text-sm leading-relaxed text-erea-muted">
              <li className="flex gap-3">
                <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-erea-ink text-xs font-bold text-white">1</span>
                <span>Ouvrez le message prérempli et indiquez si votre compte concerne eREA Client ou eREA Pro.</span>
              </li>
              <li className="flex gap-3">
                <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-erea-ink text-xs font-bold text-white">2</span>
                <span>Envoyez-le de préférence depuis l’adresse e-mail associée à votre compte. Vous pouvez ajouter le numéro de téléphone lié au compte pour aider à le retrouver.</span>
              </li>
              <li className="flex gap-3">
                <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-erea-ink text-xs font-bold text-white">3</span>
                <span>L’équipe eREA vérifiera la demande, vous indiquera les éventuelles données qui doivent être conservées, puis vous confirmera son traitement.</span>
              </li>
            </ol>

            <a href={EMAIL_LINK} className="btn btn-primary mt-8 w-full sm:w-auto">
              <Mail className="h-4 w-4" aria-hidden="true" />
              Préparer ma demande par e-mail
              <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
            </a>
            <p className="mt-4 text-xs leading-relaxed text-erea-muted">
              Votre application e-mail va s’ouvrir. Le site ne transmet rien automatiquement : la demande est envoyée seulement lorsque vous appuyez sur « Envoyer » dans votre messagerie.
            </p>
            <p className="mt-3 break-all text-sm text-erea-muted">
              Vous pouvez aussi écrire directement à{' '}
              <a href={`mailto:${PRIVACY_EMAIL}`} className="font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4">
                {PRIVACY_EMAIL}
              </a>.
            </p>
          </div>

          <div className="mt-6 flex items-start gap-3 rounded-2xl border border-amber-200 bg-amber-50 p-5 text-sm leading-relaxed text-amber-950">
            <ShieldAlert className="mt-0.5 h-5 w-5 shrink-0" aria-hidden="true" />
            <p>
              <strong>N’envoyez jamais votre mot de passe, code OTP, code PIN Mobile Money ni photo de pièce d’identité par e-mail.</strong>{' '}
              eREA ne vous les demandera pas pour recevoir une demande de suppression.
            </p>
          </div>
        </section>

        <aside className="lg:col-span-5">
          <div className="rounded-2xl border border-erea-line bg-white p-6 sm:p-8">
            <h2 className="font-display text-lg font-bold text-erea-ink">Ce qui est supprimé et ce qui peut rester</h2>
            <p className="mt-3 text-sm leading-relaxed text-erea-muted">
              Après vérification, l’accès au compte est désactivé et les données de profil qui peuvent être supprimées — comme le nom affiché, le téléphone et la photo — sont effacées ou anonymisées.
            </p>
            <div className="mt-5 border-t border-erea-line pt-5">
              <p className="flex items-start gap-2 text-sm font-semibold leading-relaxed text-erea-ink">
                <Check className="mt-0.5 h-4 w-4 shrink-0 text-emerald-700" aria-hidden="true" />
                Vous pouvez faire cette demande sans vous connecter à l’application.
              </p>
              <p className="mt-4 text-sm leading-relaxed text-erea-muted">
                Certaines informations liées à l’authentification, aux commandes, paiements, wallets et recharges, dossiers KYC, réclamations ou litiges peuvent devoir être conservées pour la sécurité, la prévention de la fraude, la traçabilité ou les obligations applicables. Elles sont conservées selon leur nature et supprimées ou anonymisées lorsqu’elles ne sont plus nécessaires. L’équipe vous précisera ce qui s’applique à votre demande.
              </p>
            </div>
            <Link
              to="/confidentialite#conservation"
              className="mt-5 inline-flex items-center gap-2 text-sm font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4 hover:decoration-erea-ink"
            >
              Lire les règles de conservation des données
              <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
            </Link>
          </div>
          <p className="mt-5 px-1 text-xs leading-relaxed text-erea-muted">
            Une commande en cours ou un solde wallet à régulariser peut nécessiter une étape de résolution avant la fermeture complète du compte. Vous pouvez tout de même initier votre demande ici.
          </p>
        </aside>
      </div>
    </main>
  );
}
