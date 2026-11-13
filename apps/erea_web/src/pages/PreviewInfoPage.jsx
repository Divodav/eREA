import React from 'react';
import { Link } from 'react-router-dom';

export default function PreviewInfoPage({ type }) {
  const isContact = type === 'contact';
  return (
    <main className="flex-1 bg-erea-paper">
      <div className="shell py-20 lg:py-28">
        <div className="max-w-2xl rounded-[1.5rem] border border-erea-line bg-white p-8 sm:p-12">
          <p className="text-xs font-semibold uppercase tracking-[0.16em] text-erea-muted">
            Informations eREA
          </p>
          <h1 className="mt-5 font-display text-3xl font-extrabold text-erea-ink sm:text-4xl">
            {isContact ? 'Coordonnées de contact à venir' : 'Informations légales en cours de validation'}
          </h1>
          <p className="mt-5 text-sm leading-relaxed text-erea-muted">
            {isContact
              ? 'Les coordonnées de contact seront publiées après vérification. Aucun formulaire ni numéro provisoire ne reçoit actuellement de messages.'
              : 'Les informations légales définitives seront publiées après vérification des coordonnées de l’éditeur. Cette page ne remplace pas les documents légaux requis pour la publication des applications.'}
          </p>
          <Link to="/" className="btn btn-primary mt-8 w-fit">
            Retour à l’accueil
          </Link>
        </div>
      </div>
    </main>
  );
}
