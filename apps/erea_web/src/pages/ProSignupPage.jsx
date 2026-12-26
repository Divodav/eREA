import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  Camera,
  Check,
  CheckCircle2,
  Clock3,
  IdCard,
  LogOut,
  MapPin,
  Plus,
  Trash2,
  UserRound,
  XCircle,
} from 'lucide-react';
import { Link, useLocation } from 'react-router-dom';
import { SERVICES } from '../data/servicesData';
import {
  DAYS,
  DOCUMENT_KINDS,
  DOCUMENT_TYPES,
  STEPS,
  accountError,
  clearSignupFlag,
  completion,
  defaultHours,
  documentsPayload,
  friendlyError,
  profileError,
  resumeStep,
  salonError,
  salonPayload,
  servicesPayload,
  whatsappNumber,
  writeSignupFlag,
} from '../lib/inscription.js';
import { preparePhoto } from '../lib/photo.js';
import { formatCdf } from '../lib/recharge.js';
import { supabase } from '../lib/supabase.js';
import { GoogleMark } from './ProPortalPage';

const SUPPORT_LINK = `https://wa.me/243817947605?text=${encodeURIComponent(
  'Bonjour eREA, j’ai besoin d’aide pour mon inscription eREA Pro.'
)}`;

const STEP_LABELS = {
  profil: 'Profil',
  services: 'Services',
  salon: 'Salon',
  identite: 'Identité',
  envoi: 'Envoi',
};

const DOCUMENT_LABELS = {
  front: ['Recto de la pièce', 'La face avec votre photo et votre nom.'],
  back: ['Verso de la pièce', 'L’autre face. Pour un passeport, photographiez la page de signature.'],
  selfie: ['Selfie', 'Votre visage de face, bien éclairé, sans lunettes ni casquette.'],
};

const EMPTY_SALON = { name: '', address: '', lat: null, lng: null, photos: [], share: false };

const EMPTY_DATA = {
  profile: null,
  status: 'draft',
  reason: null,
  documentType: 'voter_card',
  services: [],
  tariffs: {},
  commission: null,
  salon: null,
  documents: {},
};

/* Aperçu (/inscription-pro?apercu) : toutes les étapes avec des données fictives,
   pour montrer le parcours. Aucun compte, aucun appel réseau, rien d'enregistré. */
const PREVIEW_DATA = {
  ...EMPTY_DATA,
  profile: { id: 'apercu', role: 'pro', full_name: 'Grâce Mbuyi', phone_number: '+243812345678', avatar_path: 'apercu' },
  services: ['nails'],
  documents: { front: 'apercu', back: 'apercu', selfie: 'apercu' },
  tariffs: { coiffure_homme: 10000, nails: 15000, makeup: 30000 },
  commission: 0.2,
};

async function loadAccount(user) {
  const [profile, pro, services, tariffs, salon, documents, settings] = await Promise.all([
    supabase.from('profiles').select('id,role,full_name,phone_number,avatar_path').eq('id', user.id).maybeSingle(),
    supabase.from('pro_profiles').select('verification_status,verification_reason,document_type').eq('id', user.id).maybeSingle(),
    supabase.from('pro_services').select('service_type').eq('pro_id', user.id).eq('is_active', true),
    supabase.from('service_tariffs').select('service_type,price_cdf').eq('is_active', true),
    supabase.from('salons').select('name,address,lat,lng,photos,hours,share_opening,is_active').eq('pro_id', user.id).maybeSingle(),
    supabase.from('pro_documents').select('kind,object_path').eq('pro_id', user.id),
    supabase.from('app_settings').select('commission_rate').maybeSingle(),
  ]);
  const failed = [profile, pro, services, tariffs, salon, documents, settings].find((result) => result.error);
  if (failed) throw failed.error;
  if (!profile.data) throw new Error('Profil introuvable');

  const row = salon.data;
  return {
    profile: profile.data,
    status: pro.data?.verification_status ?? 'draft',
    reason: pro.data?.verification_reason ?? null,
    documentType: pro.data?.document_type ?? 'voter_card',
    services: [...new Set((services.data ?? []).map((item) => item.service_type))],
    tariffs: Object.fromEntries((tariffs.data ?? []).map((item) => [item.service_type, Number(item.price_cdf)])),
    commission: settings.data ? Number(settings.data.commission_rate) : null,
    salon: row ? { ...row, share: row.share_opening } : null,
    documents: Object.fromEntries((documents.data ?? []).map((item) => [item.kind, item.object_path])),
  };
}

async function rpc(name, params) {
  const { error } = await supabase.rpc(name, params);
  if (error) throw error;
}

async function upload(bucket, userId, blob) {
  const path = `${userId}/${window.crypto.randomUUID()}.jpg`;
  const { error } = await supabase.storage.from(bucket).upload(path, blob, { contentType: 'image/jpeg' });
  if (error) throw error;
  return path;
}

export default function ProSignupPage() {
  const location = useLocation();
  const preview = new URLSearchParams(location.search).has('apercu');
  const [user, setUser] = useState(null);
  const [data, setData] = useState(EMPTY_DATA);
  const [step, setStep] = useState('profil');
  const [phase, setPhase] = useState('loading'); // loading | account | form | failed
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState(
    location.state?.authFailed ? 'La connexion avec Google n’a pas abouti. Réessayez, ou utilisez votre email.' : '',
  );
  const topRef = useRef(null);
  const loadedFor = useRef(null);

  const open = useCallback(async (nextUser) => {
    setPhase('loading');
    try {
      const account = await loadAccount(nextUser);
      loadedFor.current = nextUser.id;
      setUser(nextUser);
      setData(account);
      setStep(resumeStep(completion(account)));
      setPhase('form');
    } catch {
      setUser(nextUser);
      setPhase('failed');
    }
  }, []);

  useEffect(() => {
    const previousTitle = document.title;
    document.title = 'Inscription des professionnels — eREA Pro';
    return () => { document.title = previousTitle; };
  }, []);

  useEffect(() => {
    if (preview) {
      setUser({ id: 'apercu', email: 'exemple@erea-app.com' });
      setData(PREVIEW_DATA);
      setStep('profil');
      setPhase('form');
      return undefined;
    }
    if (!supabase) {
      setPhase('account');
      setError('L’inscription est momentanément indisponible. Réessayez plus tard.');
      return undefined;
    }
    let mounted = true;
    const { data: { subscription } } = supabase.auth.onAuthStateChange((event, session) => {
      if (!mounted) return;
      if (event === 'SIGNED_OUT' || (event === 'INITIAL_SESSION' && !session)) {
        loadedFor.current = null;
        setUser(null);
        setData(EMPTY_DATA);
        setPhase('account');
      } else if (session && loadedFor.current !== session.user.id) {
        // Marqué tout de suite : le rafraîchissement du jeton ne doit pas
        // recharger la page et effacer une saisie en cours.
        loadedFor.current = session.user.id;
        window.setTimeout(() => { if (mounted) void open(session.user); }, 0);
      }
    });
    return () => { mounted = false; subscription.unsubscribe(); };
  }, [open, preview]);

  function goTo(nextStep) {
    setError('');
    setStep(nextStep);
    window.requestAnimationFrame(() => {
      window.scrollTo({ top: 0, behavior: 'auto' });
      topRef.current?.focus({ preventScroll: true });
    });
  }

  /** Exécute une action serveur ; renvoie true si elle a réussi. */
  async function run(action) {
    if (busy) return false;
    setError('');
    setBusy(true);
    try {
      await action();
      return true;
    } catch (failure) {
      setError(friendlyError(failure));
      return false;
    } finally {
      setBusy(false);
    }
  }

  const patch = (changes) => setData((current) => ({ ...current, ...changes }));

  async function signOut() {
    if (preview) { window.location.assign('/inscription-pro'); return; }
    setError('');
    await supabase.auth.signOut({ scope: 'local' });
  }

  async function saveProfile({ name, phone, photo }) {
    const invalid = profileError({ name, phone, hasPhoto: Boolean(photo || data.profile?.avatar_path) });
    if (invalid) { setError(invalid); return; }
    const done = await run(async () => {
      const number = whatsappNumber(phone);
      let avatar = null;
      if (!preview) {
        if (photo) avatar = await upload('avatars', user.id, photo);
        await rpc('save_profile', { p_name: name.trim(), p_phone: number, p_avatar: avatar, p_role: 'pro' });
      }
      patch({
        profile: {
          ...data.profile,
          role: 'pro',
          full_name: name.trim(),
          phone_number: number,
          avatar_path: avatar ?? data.profile?.avatar_path ?? 'apercu',
        },
      });
    });
    if (done) goTo('services');
  }

  async function saveServices(selected) {
    if (!selected.length) { setError('Choisissez au moins un service.'); return; }
    const done = await run(async () => {
      if (!preview) await rpc('save_services', { p_services: servicesPayload(selected) });
      patch({ services: selected });
    });
    if (done) goTo('salon');
  }

  async function saveSalon(salon) {
    const invalid = salon ? salonError(salon) : '';
    if (invalid) { setError(invalid); return; }
    const done = await run(async () => {
      // Sans salon : on ne désactive que s'il y en avait un d'enregistré.
      if (!preview && (salon || data.salon?.is_active)) {
        await rpc('save_salon', { p_salon: salon ? salonPayload(salon) : null });
      }
      patch({ salon: salon ? { ...salon, is_active: true } : null });
    });
    if (done) goTo('identite');
  }

  async function addSalonPhoto(file) {
    let path = null;
    await run(async () => {
      const blob = await preparePhoto(file);
      path = preview ? `apercu/${Date.now()}` : await upload('salons', user.id, blob);
    });
    return path;
  }

  async function saveDocument(kind, file) {
    return run(async () => {
      const blob = await preparePhoto(file);
      let path = 'apercu';
      if (!preview) {
        path = await upload('kyc-documents', user.id, blob);
        await rpc('save_kyc_document', { p_document_type: data.documentType, p_kind: kind, p_path: path });
      }
      setData((current) => ({
        ...current, status: 'draft', documents: { ...current.documents, [kind]: path },
      }));
    });
  }

  async function submit() {
    const done = await run(async () => {
      if (!preview) {
        await rpc('submit_kyc', {
          p_document_type: data.documentType,
          p_documents: documentsPayload(data.documents),
        });
      }
      patch({ status: 'pending', reason: null });
    });
    if (done) goTo('envoi');
  }

  const done = completion(data);
  const isAdmin = data.profile?.role === 'admin';
  const submitted = ['pending', 'approved'].includes(data.status);
  const inForm = phase === 'form' && !isAdmin && !submitted;
  const stepIndex = STEPS.indexOf(step);

  return (
    <main className="min-h-[100svh] bg-[#F6F5F1] text-erea-ink">
      <header className="sticky top-0 z-30 border-b border-erea-line bg-[#F6F5F1]/90 backdrop-blur-xl">
        <div className="mx-auto flex h-16 max-w-xl items-center justify-between gap-3 px-4 sm:px-6">
          <Link to="/" aria-label="eREA, retour au site" className="flex items-center gap-2">
            <img src="/logo.png" alt="eREA" className="h-8 w-auto object-contain" />
            <span className="rounded bg-erea-ink px-1.5 py-0.5 text-[10px] font-bold tracking-[0.14em] text-erea-yellow">PRO</span>
          </Link>
          {user && phase !== 'loading' ? (
            <button type="button" onClick={signOut} className="inline-flex h-10 items-center gap-1.5 rounded-full border border-erea-line bg-white px-4 text-[13px] font-semibold transition hover:border-erea-ink/30">
              <LogOut className="h-4 w-4" aria-hidden="true" />
              {preview ? 'Quitter' : 'Se déconnecter'}
            </button>
          ) : null}
        </div>
      </header>

      <div className="mx-auto w-full max-w-xl px-4 pb-14 pt-5 sm:px-6">
        {preview ? (
          <p role="note" className="mb-4 rounded-2xl bg-erea-yellowSoft px-4 py-3 text-sm leading-relaxed ring-1 ring-erea-yellow/60">
            <strong>Aperçu.</strong> Parcourez les étapes librement : rien n’est enregistré ni envoyé.
          </p>
        ) : null}

        {inForm ? <Progress current={stepIndex} done={done} onGo={goTo} free={preview} /> : null}
        <div ref={topRef} tabIndex={-1} className="outline-none" />

        {inForm && data.status === 'rejected' ? (
          <Notice tone="error" className="mt-5">
            <strong>Votre dossier est à corriger.</strong>{' '}
            {data.reason || 'Vérifiez vos photos puis envoyez-le à nouveau.'}
          </Notice>
        ) : null}

        <div className="mt-5">
          {phase === 'loading' ? <LoadingCard /> : null}
          {phase === 'failed' ? (
            <Card title="Votre dossier n’a pas pu être chargé" lead="Vérifiez votre connexion internet puis réessayez.">
              <PrimaryButton onClick={() => open(user)}>Réessayer</PrimaryButton>
            </Card>
          ) : null}
          {phase === 'account' ? <AccountStep busy={busy} error={error} setError={setError} run={run} /> : null}

          {phase === 'form' && isAdmin ? (
            <Card title="Ce compte sert à l’administration" lead="Déconnectez-vous, puis utilisez un autre compte pour une inscription Pro.">
              <PrimaryButton onClick={signOut}>Se déconnecter</PrimaryButton>
            </Card>
          ) : null}
          {phase === 'form' && !isAdmin && submitted ? (
            <SubmittedCard status={data.status} name={data.profile?.full_name} onRestart={signOut} preview={preview} />
          ) : null}

          {inForm && step === 'profil' ? (
            <ProfileStep key={data.profile?.id} data={data} email={user?.email} busy={busy} error={error} onSave={saveProfile} onError={setError} preview={preview} />
          ) : null}
          {inForm && step === 'services' ? (
            <ServicesStep data={data} busy={busy} error={error} onSave={saveServices} onBack={() => goTo('profil')} />
          ) : null}
          {inForm && step === 'salon' ? (
            <SalonStep data={data} busy={busy} error={error} onSave={saveSalon} onPhoto={addSalonPhoto} onBack={() => goTo('services')} onError={setError} />
          ) : null}
          {inForm && step === 'identite' ? (
            <IdentityStep data={data} busy={busy} error={error} onType={(documentType) => patch({ documentType })} onDocument={saveDocument} onNext={() => goTo('envoi')} onBack={() => goTo('salon')} />
          ) : null}
          {inForm && step === 'envoi' ? (
            <ReviewStep data={data} done={done} busy={busy} error={error} onGo={goTo} onSubmit={submit} />
          ) : null}
        </div>

        <p className="mt-8 text-center text-sm text-erea-muted">
          Une question ?{' '}
          <a href={SUPPORT_LINK} target="_blank" rel="noopener noreferrer" className="font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4">
            Écrivez-nous sur WhatsApp
          </a>
        </p>
      </div>
    </main>
  );
}

/* Étapes ------------------------------------------------------------------ */

function AccountStep({ busy, error, setError, run }) {
  const [creating, setCreating] = useState(true);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [accepted, setAccepted] = useState(false);

  async function withGoogle() {
    if (creating && !accepted) {
      setError(accountError({ creating, accepted }));
      return;
    }
    await run(async () => {
      writeSignupFlag(window.localStorage);
      const { error: failure } = await supabase.auth.signInWithOAuth({
        provider: 'google',
        options: {
          // Seule adresse de retour autorisée ; App.jsx ramène ensuite ici.
          redirectTo: `${window.location.origin}/espace-pro`,
          queryParams: { prompt: 'select_account' },
        },
      });
      if (failure) { clearSignupFlag(window.localStorage); throw failure; }
    });
  }

  async function withEmail(event) {
    event.preventDefault();
    const invalid = accountError({ email, password, accepted, creating });
    if (invalid) { setError(invalid); return; }
    const credentials = { email: email.trim().toLowerCase(), password };
    await run(async () => {
      const { data, error: failure } = creating
        ? await supabase.auth.signUp({
          ...credentials,
          options: {
            data: { requested_role: 'pro', app_role: 'pro' },
            emailRedirectTo: `${window.location.origin}/espace-pro`,
          },
        })
        : await supabase.auth.signInWithPassword(credentials);
      if (failure) throw failure;
      if (!data.session) {
        const pending = new Error('Ouvrez le lien reçu par email pour confirmer votre adresse, puis revenez sur cette page et choisissez « J’ai déjà un compte ».');
        pending.code = 'P0001';
        throw pending;
      }
    });
  }

  return (
    <>
      <section className="overflow-hidden rounded-[28px] bg-white ring-1 ring-erea-line">
        <div className="bg-erea-onyx px-5 py-7 text-white sm:px-7">
          <h1 className="font-display text-[1.75rem] font-extrabold leading-tight tracking-tight !text-white">
            Devenez professionnel eREA
          </h1>
          <p className="mt-2 text-[0.9375rem] leading-relaxed text-white/75">
            Coiffure homme, manucure ou maquillage à Kinshasa. Le client vous paie en espèces, à la fin de la prestation.
          </p>
          <ul className="mt-5 space-y-2.5 text-sm text-white/90">
            {[
              'Votre photo et votre numéro WhatsApp',
              'Votre carte d’électeur, passeport ou carte nationale',
              'L’adresse de votre salon, si vous en avez un',
            ].map((item) => (
              <li key={item} className="flex items-start gap-2.5">
                <Check className="mt-0.5 h-4 w-4 shrink-0 text-erea-yellow" aria-hidden="true" />
                {item}
              </li>
            ))}
          </ul>
        </div>

        <div className="px-5 py-6 sm:px-7">
          <div className="grid grid-cols-2 gap-1 rounded-2xl bg-erea-sand p-1" role="group" aria-label="Type de connexion">
            {[[true, 'Créer mon compte'], [false, 'J’ai déjà un compte']].map(([value, label]) => (
              <button
                key={label}
                type="button"
                aria-pressed={creating === value}
                onClick={() => { setCreating(value); setError(''); }}
                className={`min-h-11 rounded-xl px-2 text-sm font-semibold transition ${creating === value ? 'bg-white text-erea-ink shadow-soft' : 'text-erea-muted hover:text-erea-ink'}`}
              >
                {label}
              </button>
            ))}
          </div>

          {creating ? (
            <label className="mt-5 flex cursor-pointer items-start gap-3 text-sm leading-relaxed">
              <input type="checkbox" checked={accepted} onChange={(event) => { setAccepted(event.target.checked); setError(''); }} className="mt-0.5 h-5 w-5 shrink-0 accent-erea-ink" />
              <span>
                J’ai 18 ans ou plus et j’accepte les{' '}
                <a href="/cgu" target="_blank" rel="noopener noreferrer" className="font-semibold underline underline-offset-2">conditions générales</a>{' '}
                et la{' '}
                <a href="/confidentialite" target="_blank" rel="noopener noreferrer" className="font-semibold underline underline-offset-2">politique de confidentialité</a>.
              </span>
            </label>
          ) : null}

          <button type="button" onClick={withGoogle} disabled={busy} className="mt-5 flex h-14 w-full items-center justify-center gap-3 rounded-2xl border border-erea-line bg-white text-base font-bold transition hover:border-erea-ink/40 disabled:opacity-50">
            <GoogleMark />
            Continuer avec Google
          </button>

          <p className="my-5 flex items-center gap-3 text-sm text-erea-muted before:h-px before:flex-1 before:bg-erea-line after:h-px after:flex-1 after:bg-erea-line">
            ou avec votre email
          </p>

          <form onSubmit={withEmail} noValidate className="space-y-4">
            <TextField label="Email" type="email" autoComplete="email" inputMode="email" value={email} onChange={setEmail} />
            <TextField
              label="Mot de passe"
              type="password"
              autoComplete={creating ? 'new-password' : 'current-password'}
              value={password}
              onChange={setPassword}
              hint={creating ? '8 caractères minimum.' : 'Mot de passe oublié ? Réinitialisez-le depuis l’application eREA Pro.'}
            />
            {error ? <Notice tone="error">{error}</Notice> : null}
            <PrimaryButton type="submit" busy={busy}>{creating ? 'Créer mon compte' : 'Se connecter'}</PrimaryButton>
          </form>
        </div>
      </section>
      <p className="mt-4 text-center text-sm leading-relaxed text-erea-muted">
        Ce compte sera aussi le vôtre dans l’application eREA Pro.
      </p>
    </>
  );
}

function ProfileStep({ data, email, busy, error, onSave, onError, preview }) {
  // Sans nom fourni, le serveur met le début de l'email : on ne le propose pas.
  const known = data.profile?.full_name ?? '';
  const placeholderName = email && known === email.split('@')[0];
  const [name, setName] = useState(placeholderName || known === 'Utilisateur eREA' ? '' : known);
  const [phone, setPhone] = useState(data.profile?.phone_number ?? '');
  const [photo, setPhoto] = useState(null);
  const [photoUrl, setPhotoUrl] = useState('');
  const hasSaved = Boolean(data.profile?.avatar_path);

  useEffect(() => {
    if (!photo) return undefined;
    const url = URL.createObjectURL(photo);
    setPhotoUrl(url);
    return () => URL.revokeObjectURL(url);
  }, [photo]);

  async function choose(file) {
    onError('');
    try {
      setPhoto(await preparePhoto(file, { square: true, max: 1000 }));
    } catch (failure) {
      onError(friendlyError(failure));
    }
  }

  return (
    <Card title="Votre profil" lead="Votre photo et votre nom seront vus par les clients.">
      <form noValidate onSubmit={(event) => { event.preventDefault(); onSave({ name, phone, photo }); }} className="space-y-5">
        <div className="flex items-center gap-4">
          <span className="grid h-24 w-24 shrink-0 place-items-center overflow-hidden rounded-full bg-erea-sand ring-1 ring-erea-line">
            {photoUrl
              ? <img src={photoUrl} alt="Votre photo de profil" className="h-full w-full object-cover" />
              : hasSaved ? <CheckCircle2 className="h-8 w-8 text-emerald-600" aria-hidden="true" /> : <UserRound className="h-9 w-9 text-erea-muted" aria-hidden="true" />}
          </span>
          <div className="min-w-0">
            <p className="text-sm font-semibold">Photo de profil</p>
            <p className="mt-0.5 text-sm text-erea-muted">
              {hasSaved && !photo ? 'Photo enregistrée.' : 'Votre visage, seul sur la photo.'}
            </p>
            <FileButton className="mt-2" onFile={choose} disabled={busy}>
              {photo || hasSaved ? 'Changer la photo' : 'Ajouter une photo'}
            </FileButton>
          </div>
        </div>
        <TextField label="Nom complet" autoComplete="name" value={name} onChange={setName} hint="Exactement comme sur votre pièce d’identité." maxLength={120} />
        <TextField label="Numéro WhatsApp" type="tel" inputMode="tel" autoComplete="tel" placeholder="0812345678" value={phone} onChange={setPhone} hint="Les clients vous joindront sur ce numéro après une commande acceptée." />
        {error ? <Notice tone="error">{error}</Notice> : null}
        <PrimaryButton type="submit" busy={busy}>{preview ? 'Continuer' : 'Enregistrer et continuer'}</PrimaryButton>
      </form>
    </Card>
  );
}

function ServicesStep({ data, busy, error, onSave, onBack }) {
  const [selected, setSelected] = useState(data.services);
  const available = SERVICES.filter((service) => data.tariffs[service.id]);

  function toggle(id) {
    setSelected((current) => (current.includes(id) ? current.filter((item) => item !== id) : [...current, id]));
  }

  return (
    <Card title="Vos services" lead="Cochez ce que vous faites. Le tarif est fixé par eREA, le même pour tous les professionnels.">
      <form onSubmit={(event) => { event.preventDefault(); onSave(selected); }}>
        <fieldset>
          <legend className="sr-only">Services proposés</legend>
          <div className="space-y-3">
            {available.map((service) => {
              const checked = selected.includes(service.id);
              return (
                <label key={service.id} className={`flex cursor-pointer items-center gap-4 rounded-2xl p-3 transition has-[:focus-visible]:ring-4 has-[:focus-visible]:ring-erea-yellow/50 ${checked ? 'bg-erea-yellowSoft ring-2 ring-erea-ink' : 'bg-white ring-1 ring-erea-line hover:ring-erea-ink/30'}`}>
                  <img src={service.image} alt="" className="h-16 w-16 shrink-0 rounded-xl object-cover" />
                  <span className="min-w-0 flex-1">
                    <span className="block font-display text-base font-bold">{service.title}</span>
                    <span className="tnum mt-0.5 block text-sm text-erea-body">{formatCdf(data.tariffs[service.id])} la prestation</span>
                  </span>
                  <input type="checkbox" checked={checked} onChange={() => toggle(service.id)} className="h-6 w-6 shrink-0 accent-erea-ink" />
                </label>
              );
            })}
          </div>
        </fieldset>
        <p className="mt-4 text-sm leading-relaxed text-erea-muted">
          Le client vous paie en espèces.
          {data.commission !== null
            ? ` La commission eREA, ${Math.round(data.commission * 100)}\u00a0% actuellement, est débitée de votre compte de règlement dans l’application.`
            : ''}
        </p>
        {error ? <Notice tone="error" className="mt-4">{error}</Notice> : null}
        <StepActions busy={busy} onBack={onBack}>Continuer</StepActions>
      </form>
    </Card>
  );
}

function SalonStep({ data, busy, error, onSave, onPhoto, onBack, onError }) {
  const [hasSalon, setHasSalon] = useState(Boolean(data.salon?.is_active));
  const [salon, setSalon] = useState(() => ({
    ...EMPTY_SALON,
    ...(data.salon ?? {}),
    hours: { ...defaultHours(), ...(data.salon?.hours ?? {}) },
  }));
  const [locating, setLocating] = useState(false);
  const update = (changes) => setSalon((current) => ({ ...current, ...changes }));

  function setDay(day, changes) {
    setSalon((current) => ({
      ...current, hours: { ...current.hours, [day]: { ...current.hours[day], ...changes } },
    }));
  }

  function locate() {
    onError('');
    if (!navigator.geolocation) {
      onError('Votre navigateur ne donne pas la position. Vous pourrez ajouter le salon dans l’application.');
      return;
    }
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        setLocating(false);
        update({ lat: coords.latitude, lng: coords.longitude, accuracy: Math.round(coords.accuracy) });
      },
      () => {
        setLocating(false);
        onError('La position n’a pas été trouvée. Activez la localisation du téléphone et autorisez cette page.');
      },
      { enableHighAccuracy: true, timeout: 20000, maximumAge: 0 },
    );
  }

  async function addPhoto(file) {
    const path = await onPhoto(file);
    if (path) setSalon((current) => ({ ...current, photos: [...current.photos, path] }));
  }

  return (
    <Card title="Votre salon" lead="Facultatif. Avec un salon, les clients peuvent aussi venir chez vous.">
      <form noValidate onSubmit={(event) => { event.preventDefault(); onSave(hasSalon ? salon : null); }}>
        <div className="grid gap-3 sm:grid-cols-2" role="radiogroup" aria-label="Avez-vous un salon ?">
          {[
            [false, 'Je n’ai pas de salon', 'Je me déplace chez les clients.'],
            [true, 'J’ai un salon', 'Je reçois aussi les clients sur place.'],
          ].map(([value, title, text]) => (
            <label key={title} className={`relative cursor-pointer rounded-2xl p-4 transition has-[:focus-visible]:ring-4 has-[:focus-visible]:ring-erea-yellow/50 ${hasSalon === value ? 'bg-erea-yellowSoft ring-2 ring-erea-ink' : 'bg-white ring-1 ring-erea-line hover:ring-erea-ink/30'}`}>
              <input type="radio" name="salon" className="sr-only" checked={hasSalon === value} onChange={() => { setHasSalon(value); onError(''); }} />
              <span className="block font-display text-base font-bold">{title}</span>
              <span className="mt-0.5 block text-sm text-erea-muted">{text}</span>
            </label>
          ))}
        </div>

        {hasSalon ? (
          <div className="mt-6 space-y-5">
            <TextField label="Nom du salon" value={salon.name} onChange={(name) => update({ name })} maxLength={120} />
            <TextField label="Adresse" value={salon.address} onChange={(address) => update({ address })} placeholder="Avenue, numéro, commune" hint="Ajoutez un repère connu si possible." maxLength={300} />

            <div>
              <p className="text-sm font-semibold">Position du salon</p>
              <p className="mt-0.5 text-sm text-erea-muted">Appuyez sur le bouton quand vous êtes au salon.</p>
              <button type="button" onClick={locate} disabled={locating || busy} className="mt-2 inline-flex min-h-11 items-center gap-2 rounded-xl border border-erea-line bg-white px-4 text-sm font-semibold transition hover:border-erea-ink/40 disabled:opacity-50">
                <MapPin className="h-4 w-4" aria-hidden="true" />
                {locating ? 'Recherche de la position…' : salon.lat === null ? 'Utiliser ma position actuelle' : 'Refaire la position'}
              </button>
              {salon.lat !== null && !locating ? (
                <p role="status" className="mt-2 flex items-center gap-2 text-sm font-medium text-emerald-800">
                  <CheckCircle2 className="h-4 w-4 shrink-0" aria-hidden="true" />
                  Position enregistrée{salon.accuracy ? `, précise à ${salon.accuracy} m près` : ''}.
                </p>
              ) : null}
            </div>

            <fieldset>
              <legend className="text-sm font-semibold">Horaires d’ouverture</legend>
              <div className="mt-2 divide-y divide-erea-line rounded-2xl ring-1 ring-erea-line">
                {DAYS.map(([key, label]) => {
                  const day = salon.hours[key];
                  return (
                    <div key={key} className="flex min-h-[3.25rem] flex-wrap items-center gap-x-3 gap-y-1 px-3 py-1.5">
                      <label className="flex min-h-9 w-28 cursor-pointer items-center gap-2.5 text-sm font-medium">
                        <input type="checkbox" checked={day.open} onChange={(event) => setDay(key, { open: event.target.checked })} className="h-5 w-5 accent-erea-ink" />
                        {label}
                      </label>
                      {day.open ? (
                        <span className="flex items-center gap-1.5 text-sm">
                          <input type="time" aria-label={`Ouverture, ${label}`} value={day.start} onChange={(event) => setDay(key, { start: event.target.value })} className="h-10 rounded-lg border border-erea-line bg-white px-2 text-base" />
                          à
                          <input type="time" aria-label={`Fermeture, ${label}`} value={day.end} onChange={(event) => setDay(key, { end: event.target.value })} className="h-10 rounded-lg border border-erea-line bg-white px-2 text-base" />
                        </span>
                      ) : <span className="text-sm text-erea-muted">Fermé</span>}
                    </div>
                  );
                })}
              </div>
              <label className="mt-3 flex cursor-pointer items-center gap-3 text-sm">
                <input type="checkbox" checked={salon.share} onChange={(event) => update({ share: event.target.checked })} className="h-5 w-5 accent-erea-ink" />
                Montrer ces horaires aux clients
              </label>
            </fieldset>

            <div>
              <p className="text-sm font-semibold">Photos du salon</p>
              <p className="mt-0.5 text-sm text-erea-muted">Facultatif, 5 photos au plus.</p>
              {salon.photos.length ? (
                <ul className="mt-2 space-y-2">
                  {salon.photos.map((path, index) => (
                    <li key={path} className="flex items-center justify-between rounded-xl bg-erea-sand px-3 py-1.5 text-sm">
                      <span className="flex items-center gap-2 font-medium">
                        <CheckCircle2 className="h-4 w-4 text-emerald-600" aria-hidden="true" />
                        Photo {index + 1} ajoutée
                      </span>
                      <button type="button" aria-label={`Retirer la photo ${index + 1}`} onClick={() => update({ photos: salon.photos.filter((item) => item !== path) })} className="grid h-10 w-10 place-items-center rounded-lg text-erea-muted hover:text-erea-ink">
                        <Trash2 className="h-4 w-4" aria-hidden="true" />
                      </button>
                    </li>
                  ))}
                </ul>
              ) : null}
              {salon.photos.length < 5 ? (
                <FileButton className="mt-2" onFile={addPhoto} disabled={busy} Icon={Plus}>Ajouter une photo</FileButton>
              ) : null}
            </div>
          </div>
        ) : null}

        {error ? <Notice tone="error" className="mt-5">{error}</Notice> : null}
        <StepActions busy={busy} onBack={onBack}>Continuer</StepActions>
      </form>
    </Card>
  );
}

function IdentityStep({ data, busy, error, onType, onDocument, onNext, onBack }) {
  const [sending, setSending] = useState(null);
  const count = DOCUMENT_KINDS.filter((kind) => data.documents[kind]).length;

  async function add(kind, file) {
    setSending(kind);
    await onDocument(kind, file);
    setSending(null);
  }

  return (
    <Card title="Votre identité" lead="Trois photos : les deux faces de la pièce et votre visage. Elles restent privées et ne sont jamais montrées aux clients.">
      <fieldset>
        <legend className="text-sm font-semibold">Quelle pièce avez-vous ?</legend>
        <div className="mt-2 grid gap-2 sm:grid-cols-3">
          {DOCUMENT_TYPES.map((type) => (
            <label key={type.id} className={`relative flex min-h-12 cursor-pointer items-center justify-center rounded-xl px-3 text-center text-sm font-semibold transition has-[:focus-visible]:ring-4 has-[:focus-visible]:ring-erea-yellow/50 ${data.documentType === type.id ? 'bg-erea-yellowSoft ring-2 ring-erea-ink' : 'bg-white ring-1 ring-erea-line hover:ring-erea-ink/30'}`}>
              <input type="radio" name="document" className="sr-only" checked={data.documentType === type.id} onChange={() => onType(type.id)} />
              {type.label}
            </label>
          ))}
        </div>
      </fieldset>

      <ul className="mt-5 space-y-3">
        {DOCUMENT_KINDS.map((kind) => {
          const [title, hint] = DOCUMENT_LABELS[kind];
          const added = Boolean(data.documents[kind]);
          const Icon = kind === 'selfie' ? Camera : IdCard;
          return (
            <li key={kind} className="flex items-center gap-3 rounded-2xl p-3 ring-1 ring-erea-line sm:gap-4 sm:p-4">
              <span className={`grid h-11 w-11 shrink-0 place-items-center rounded-xl ${added ? 'bg-emerald-50 text-emerald-700' : 'bg-erea-sand text-erea-body'}`}>
                {added ? <Check className="h-5 w-5" aria-hidden="true" /> : <Icon className="h-5 w-5" aria-hidden="true" />}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block text-sm font-bold">{title}</span>
                <span className="mt-0.5 block text-sm leading-snug text-erea-muted" role="status">
                  {sending === kind ? 'Envoi de la photo…' : added ? 'Photo ajoutée' : hint}
                </span>
              </span>
              <FileButton onFile={(file) => add(kind, file)} disabled={busy} capture={kind === 'selfie' ? 'user' : undefined} label={`${added ? 'Changer' : 'Ajouter'} : ${title}`}>
                {added ? 'Changer' : 'Ajouter'}
              </FileButton>
            </li>
          );
        })}
      </ul>

      {error ? <Notice tone="error" className="mt-5">{error}</Notice> : null}
      <StepActions busy={busy} onBack={onBack} onNext={onNext} disabled={count < 3}>
        {count < 3 ? `${count} photo${count > 1 ? 's' : ''} sur 3` : 'Continuer'}
      </StepActions>
    </Card>
  );
}

function ReviewStep({ data, done, busy, error, onGo, onSubmit }) {
  const type = DOCUMENT_TYPES.find((item) => item.id === data.documentType)?.label;
  const services = SERVICES.filter((service) => data.services.includes(service.id)).map((service) => service.title);
  const rows = [
    ['profil', 'Profil', done.profil ? `${data.profile.full_name}, ${data.profile.phone_number}` : 'À compléter', done.profil],
    ['services', 'Services', services.join(', ') || 'À compléter', done.services],
    ['salon', 'Salon', done.salon ? data.salon.name : 'Pas de salon', true],
    ['identite', 'Identité', done.identite ? `${type} et selfie ajoutés` : 'À compléter', done.identite],
  ];
  const ready = done.profil && done.services && done.identite;

  return (
    <Card title="Vérifiez puis envoyez" lead="Après l’envoi, vous ne pourrez plus modifier votre dossier pendant son examen.">
      <dl className="divide-y divide-erea-line rounded-2xl ring-1 ring-erea-line">
        {rows.map(([key, label, value, ok]) => (
          <div key={key} className="flex items-center gap-3 px-4 py-3">
            <div className="min-w-0 flex-1">
              <dt className="text-sm text-erea-muted">{label}</dt>
              <dd className={`break-words text-[0.9375rem] font-semibold ${ok ? '' : 'text-red-800'}`}>{value}</dd>
            </div>
            <button type="button" onClick={() => onGo(key)} aria-label={`Modifier : ${label}`} className="min-h-11 shrink-0 px-2 text-sm font-semibold underline decoration-erea-yellow decoration-2 underline-offset-4">
              Modifier
            </button>
          </div>
        ))}
      </dl>
      {error ? <Notice tone="error" className="mt-5">{error}</Notice> : null}
      <div className="mt-6">
        <PrimaryButton busy={busy} disabled={!ready} onClick={onSubmit}>Envoyer mon dossier</PrimaryButton>
      </div>
    </Card>
  );
}

function SubmittedCard({ status, name, onRestart, preview }) {
  const approved = status === 'approved';
  const firstName = name?.trim().split(/\s+/)[0];
  const Icon = approved ? CheckCircle2 : Clock3;
  return (
    <section className="rounded-[28px] bg-white px-5 py-9 text-center ring-1 ring-erea-line sm:px-8">
      <span className={`mx-auto grid h-16 w-16 place-items-center rounded-full ${approved ? 'bg-emerald-50 text-emerald-700' : 'bg-erea-yellow text-erea-ink'}`}>
        <Icon className="h-8 w-8" aria-hidden="true" />
      </span>
      <h1 className="mt-5 font-display text-2xl font-extrabold tracking-tight">
        {approved ? 'Votre compte est validé' : `Dossier envoyé${firstName ? `, merci ${firstName}` : ''}`}
      </h1>
      <p className="mx-auto mt-3 max-w-md text-[0.9375rem] leading-relaxed text-erea-body">
        {approved
          ? 'Connectez-vous à l’application eREA Pro avec ce même compte pour recevoir des demandes.'
          : 'L’équipe eREA vérifie votre identité. Revenez sur cette page avec le même compte pour voir la réponse, ou suivez-la dans l’application eREA Pro.'}
      </p>
      <button type="button" onClick={onRestart} className="btn btn-outline mt-7">
        {preview ? 'Quitter l’aperçu' : 'Inscrire une autre personne'}
      </button>
    </section>
  );
}

/* Éléments communs --------------------------------------------------------- */

function Progress({ current, done, onGo, free }) {
  return (
    <nav aria-label="Étapes de l’inscription">
      <p className="text-sm font-semibold">
        Étape {current + 1} sur {STEPS.length} <span className="font-normal text-erea-muted">· {STEP_LABELS[STEPS[current]]}</span>
      </p>
      <ol className="mt-2 grid grid-cols-5 gap-1.5">
        {STEPS.map((id, index) => {
          const reachable = free || index < current || Boolean(done[id]);
          return (
            <li key={id}>
              <button
                type="button"
                disabled={!reachable || index === current}
                aria-current={index === current ? 'step' : undefined}
                aria-label={STEP_LABELS[id]}
                onClick={() => onGo(id)}
                className="block w-full py-2"
              >
                <span className={`block h-1.5 rounded-full ${index === current ? 'bg-erea-ink' : index < current ? 'bg-erea-yellow' : 'bg-erea-line'}`} />
              </button>
            </li>
          );
        })}
      </ol>
    </nav>
  );
}

function Card({ title, lead, children }) {
  return (
    <section className="rounded-[28px] bg-white px-5 py-6 ring-1 ring-erea-line sm:px-7 sm:py-7">
      <h1 className="font-display text-2xl font-extrabold tracking-tight">{title}</h1>
      {lead ? <p className="mt-1.5 text-[0.9375rem] leading-relaxed text-erea-muted">{lead}</p> : null}
      <div className="mt-6">{children}</div>
    </section>
  );
}

function LoadingCard() {
  return (
    <section aria-busy="true" aria-live="polite" className="rounded-[28px] bg-white px-5 py-16 text-center ring-1 ring-erea-line">
      <span className="mx-auto block h-6 w-6 animate-spin rounded-full border-2 border-erea-line border-t-erea-ink" aria-hidden="true" />
      <p className="mt-4 text-sm text-erea-muted">Chargement de votre dossier…</p>
    </section>
  );
}

function Notice({ tone = 'error', className = '', children }) {
  return (
    <div role={tone === 'error' ? 'alert' : 'status'} className={`flex gap-3 rounded-2xl bg-red-50 p-4 text-sm leading-relaxed text-red-900 ring-1 ring-red-200 ${className}`.trim()}>
      <XCircle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
      <div>{children}</div>
    </div>
  );
}

function TextField({ label, hint, onChange, type = 'text', ...props }) {
  const id = React.useId();
  return (
    <div>
      <label htmlFor={id} className="mb-1.5 block text-sm font-semibold">{label}</label>
      <input id={id} type={type} className="field !text-base" aria-describedby={hint ? `${id}-hint` : undefined} onChange={(event) => onChange(event.target.value)} {...props} />
      {hint ? <p id={`${id}-hint`} className="mt-1.5 text-sm leading-snug text-erea-muted">{hint}</p> : null}
    </div>
  );
}

function FileButton({ onFile, disabled, capture, label, className = '', Icon, children }) {
  return (
    <label className={`relative inline-flex min-h-11 shrink-0 cursor-pointer items-center gap-2 rounded-xl border border-erea-line bg-white px-4 text-sm font-semibold transition hover:border-erea-ink/40 has-[:focus-visible]:ring-4 has-[:focus-visible]:ring-erea-yellow/50 ${disabled ? 'pointer-events-none opacity-50' : ''} ${className}`.trim()}>
      {Icon ? <Icon className="h-4 w-4" aria-hidden="true" /> : null}
      {children}
      <input
        type="file"
        accept="image/*"
        capture={capture}
        disabled={disabled}
        aria-label={label}
        className="sr-only"
        onChange={(event) => {
          const file = event.target.files?.[0];
          event.target.value = '';
          if (file) onFile(file);
        }}
      />
    </label>
  );
}

function PrimaryButton({ busy = false, disabled = false, type = 'button', onClick, children }) {
  return (
    <button type={type} onClick={onClick} disabled={busy || disabled} className="flex h-14 w-full items-center justify-center gap-2 rounded-2xl bg-erea-yellow px-4 text-base font-bold text-erea-ink transition hover:bg-erea-yellowDeep active:scale-[0.99] disabled:cursor-not-allowed disabled:opacity-50">
      {busy ? <span className="h-4 w-4 animate-spin rounded-full border-2 border-erea-ink/25 border-t-erea-ink" aria-hidden="true" /> : null}
      {busy ? 'Un instant…' : children}
    </button>
  );
}

function StepActions({ busy, disabled, onBack, onNext, children }) {
  return (
    <div className="mt-6 flex gap-3">
      <button type="button" onClick={onBack} disabled={busy} aria-label="Étape précédente" className="grid h-14 w-14 shrink-0 place-items-center rounded-2xl border border-erea-line bg-white transition hover:border-erea-ink/40 disabled:opacity-50">
        <ArrowLeft className="h-5 w-5" aria-hidden="true" />
      </button>
      <div className="flex-1">
        <PrimaryButton type={onNext ? 'button' : 'submit'} busy={busy} disabled={disabled} onClick={onNext}>
          {children}
          {!disabled ? <ArrowRight className="h-5 w-5" aria-hidden="true" /> : null}
        </PrimaryButton>
      </div>
    </div>
  );
}
