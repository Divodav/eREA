import React from 'react';
import { Link } from 'react-router-dom';

export default function PreviewInfoPage({ type }) {
  const isContact = type === 'contact';
  return (
    <main className="flex-1 bg-erea-paper">
      <div className="shell py-20 lg:py-28">
        <div className="max-w-2xl rounded-[1.5rem] border border-erea-line bg-white p-8 sm:p-12">
          <p className="text-xs font-semibold uppercase tracking-[0.16em] text-erea-muted">
            Prévisualisation eREA
          </p>
          <h1 className="mt-5 font-display text-3xl font-extrabold text-erea-ink sm:text-4xl">
            {isContact ? 'Contact en préparation' : 'Document en cours de validation'}
          </h1>
          <p className="mt-5 text-sm leading-relaxed text-erea-muted">
            {isContact
              ? 'Le canal de contact public sera affiché ici dès que ses coordonnées auront été vérifiées. Aucun formulaire ni numéro provisoire ne reçoit actuellement de messages.'
              : 'Ce document sera publié après validation des informations légales et des coordonnées de l’éditeur. Cette prévisualisation ne constitue pas une version définitive.'}
          </p>
          <Link to="/" className="btn btn-primary mt-8 w-fit">
            Retour à l’accueil
          </Link>
        </div>
      </div>
    </main>
  );
}
