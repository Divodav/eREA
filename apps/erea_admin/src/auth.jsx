import React, { createContext, useContext, useEffect, useMemo, useState } from 'react';
import { Eye, EyeOff, KeyRound, Lock, LogOut, Mail, ShieldCheck } from 'lucide-react';
import { db, rpc } from './backend.js';
import { Button, useToast } from './components/ui.jsx';

export const AuthContext = createContext(null);
export const useAuth = () => useContext(AuthContext);

function decodeAal(token) {
  try {
    const payload = JSON.parse(atob(token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
    return payload?.aal ?? null;
  } catch {
    return null;
  }
}

export function AuthProvider({ children }) {
  const [session, setSession] = useState(null);
  const [role, setRole] = useState(null);
  const [membership, setMembership] = useState(null);
  const [ready, setReady] = useState(false);
  const [error, setError] = useState('');
  const [recovering, setRecovering] = useState(false);
  const aal = session ? decodeAal(session.access_token) : null;

  useEffect(() => {
    db.auth
      .getSession()
      .then(({ data, error: sessionError }) => {
        setSession(data.session ?? null);
        if (sessionError) setError(sessionError.message);
        setReady(true);
      })
      .catch((exception) => {
        setError(exception.message);
        setReady(true);
      });

    const { data } = db.auth.onAuthStateChange((event, nextSession) => {
      setSession(nextSession ?? null);
      if (event === 'PASSWORD_RECOVERY') setRecovering(true);
      if (event === 'SIGNED_OUT') {
        setRole(null);
        setMembership(null);
      }
    });
    return () => data.subscription.unsubscribe();
  }, []);

  useEffect(() => {
    let active = true;
    if (!session) {
      setMembership(null);
      setRole(null);
      return () => {
        active = false;
      };
    }
    Promise.all([
      rpc('admin_access'),
      db.from('admin_memberships').select('user_id,admin_role,is_active').eq('user_id', session.user.id).maybeSingle(),
    ])
      .then(([accessRole, result]) => {
        if (!active) return;
        setRole(accessRole ?? null);
        setMembership(result.data ?? false);
        if (result.error) setError(result.error.message);
      })
      .catch((exception) => {
        if (active) {
          setError(exception.message);
          setMembership(false);
          setRole(null);
        }
      });
    return () => {
      active = false;
    };
  }, [session?.access_token, session?.user?.id]);

  const value = useMemo(
    () => ({
      session,
      role,
      membership,
      ready,
      error,
      setError,
      recovering,
      setRecovering,
      aal,
    }),
    [session, role, membership, ready, error, recovering, aal]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

function translateAuthError(err, fallback = 'Opération indisponible. Vérifiez votre connexion.') {
  if (!err) return '';
  const code = String(err.code || '').toLowerCase();
  const msg = String(err.message || err || '').toLowerCase();
  if (code === 'invalid_credentials' || msg.includes('invalid login credentials'))
    return 'Email ou mot de passe incorrect. Vérifiez vos identifiants.';
  if (code === 'email_not_confirmed' || msg.includes('email not confirmed'))
    return 'Votre adresse email n’est pas encore confirmée.';
  if (
    code === 'over_email_send_rate_limit' ||
    code === 'over_request_rate_limit' ||
    msg.includes('rate limit')
  )
    return 'Trop de tentatives. Patientez quelques instants avant de réessayer.';
  if (code === 'weak_password' || msg.includes('password should be'))
    return 'Le mot de passe est trop faible (8 caractères minimum).';
  if (code === 'same_password' || msg.includes('different from the old password'))
    return 'Le nouveau mot de passe doit être différent de l’ancien.';
  if (msg.includes('fetch') || msg.includes('network'))
    return 'Connexion réseau indisponible. Vérifiez votre accès internet.';
  return err.message || fallback;
}

export function Logo() {
  return (
    <div className="brand">
      <img src="/logo_dark.png" alt="eREA" />
      <span className="brand-badge">ADMIN</span>
    </div>
  );
}

function PasswordField({ id, label, value, onChange, autoComplete, show, onToggle, hint }) {
  return (
    <div className="field">
      <label className="field-label" htmlFor={id}>
        {label}
      </label>
      <div style={{ position: 'relative' }}>
        <input
          id={id}
          className="input"
          style={{ paddingRight: 38 }}
          type={show ? 'text' : 'password'}
          value={value}
          onChange={onChange}
          autoComplete={autoComplete}
          required
        />
        <button
          type="button"
          className="icon-btn"
          style={{ position: 'absolute', right: 2, top: 1 }}
          onClick={onToggle}
          aria-label={show ? 'Masquer le mot de passe' : 'Afficher le mot de passe'}
        >
          {show ? <EyeOff size={14} /> : <Eye size={14} />}
        </button>
      </div>
      {hint ? <span className="field-hint">{hint}</span> : null}
    </div>
  );
}

export function Login() {
  const { setError, error } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [mode, setMode] = useState('login');
  const [sent, setSent] = useState(false);
  const [attempts, setAttempts] = useState(0);
  const [lockUntil, setLockUntil] = useState(0);
  const [clock, setClock] = useState(Date.now());
  const { push } = useToast();
  const locked = lockUntil > clock;

  useEffect(() => {
    if (!lockUntil) return undefined;
    const timer = window.setInterval(() => setClock(Date.now()), 1000);
    return () => window.clearInterval(timer);
  }, [lockUntil]);

  async function login(event) {
    event.preventDefault();
    if (locked) return;
    setBusy(true);
    setError('');
    const { error: authError } = await db.auth.signInWithPassword({
      email: email.trim().toLowerCase(),
      password,
    });
    if (authError) {
      const nextAttempts = attempts + 1;
      setAttempts(nextAttempts);
      if (nextAttempts >= 5) {
        setLockUntil(Date.now() + 30000);
        push({
          title: 'Trop de tentatives',
          message: 'Connexion temporairement bloquée pendant 30 secondes.',
          tone: 'bad',
        });
      }
      setError(translateAuthError(authError, 'Identifiants incorrects ou connexion indisponible.'));
    } else {
      setAttempts(0);
    }
    setBusy(false);
  }

  async function reset(event) {
    event.preventDefault();
    setBusy(true);
    setError('');
    const { error: resetError } = await db.auth.resetPasswordForEmail(email.trim().toLowerCase(), {
      redirectTo: window.location.origin,
    });
    if (resetError) setError(translateAuthError(resetError));
    else setSent(true);
    setBusy(false);
  }

  return (
    <main className="auth">
      <section className="auth-card">
        <Logo />
        {mode === 'login' ? (
          <>
            <h1>Connexion opérateur</h1>
            <p className="auth-sub">
              Supervision des clients, artisans, commandes et opérations financières.
            </p>
            {error ? <div className="error">{error}</div> : null}
            <form onSubmit={login}>
              <div className="field">
                <label className="field-label" htmlFor="email">
                  Email professionnel
                </label>
                <input
                  id="email"
                  className="input"
                  type="email"
                  autoComplete="username"
                  value={email}
                  onChange={(event) => setEmail(event.target.value)}
                  required
                  autoFocus
                />
              </div>
              <PasswordField
                id="password"
                label="Mot de passe"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                autoComplete="current-password"
                show={showPassword}
                onToggle={() => setShowPassword((value) => !value)}
                hint="Minimum 8 caractères. Le second facteur sera demandé juste après."
              />
              <Button type="submit" variant="primary" size="lg" block loading={busy} disabled={locked}>
                {busy ? 'Connexion…' : locked ? 'Temporairement bloqué' : 'Se connecter'}
              </Button>
            </form>
            <div className="auth-links">
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setMode('reset')}>
                Mot de passe oublié ?
              </button>
              <span className="muted" style={{ fontSize: 12 }}>
                Accès AAL2 requis
              </span>
            </div>
            <div className="auth-note" style={{ marginTop: 14 }}>
              <ShieldCheck size={13} aria-hidden="true" />
              <span>
                Accès réservé aux opérateurs eREA autorisés. Toute connexion est
                journalisée ; les comptes partagés sont interdits.
              </span>
            </div>
            <p className="muted" style={{ marginTop: 10, fontSize: 12 }}>
              Pour protéger votre session, vous devrez vous reconnecter après avoir actualisé cette page.
            </p>
            <small>
              eREA Admin · Kinshasa · Console d’exploitation
              <br />
              Double authentification obligatoire après la connexion.
            </small>
          </>
        ) : (
          <>
            <h1>Réinitialiser le mot de passe</h1>
            <p className="auth-sub">
              Nous envoyons un lien sécurisé si l’adresse correspond à un compte opérateur.
            </p>
            {error ? <div className="error">{error}</div> : null}
            <form onSubmit={reset}>
              <div className="field">
                <label className="field-label" htmlFor="reset-email">
                  Email professionnel
                </label>
                <input
                  id="reset-email"
                  className="input"
                  type="email"
                  autoComplete="username"
                  value={email}
                  onChange={(event) => setEmail(event.target.value)}
                  required
                  autoFocus
                />
              </div>
              <Button type="submit" variant="primary" size="lg" block loading={busy}>
                Envoyer le lien
              </Button>
            </form>
            {sent ? (
              <div className="callout" style={{ marginTop: 12 }}>
                <Mail size={14} aria-hidden="true" />
                <span>
                  Si cette adresse possède un compte, un lien de réinitialisation vient
                  d’être envoyé. Le lien expire rapidement.
                </span>
              </div>
            ) : null}
            <div className="auth-links">
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setMode('login')}>
                Retour à la connexion
              </button>
            </div>
          </>
        )}
      </section>
    </main>
  );
}

export function Mfa() {
  const { error, setError, aal } = useAuth();
  const [factor, setFactor] = useState(null);
  const [totp, setTotp] = useState(null);
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [ready, setReady] = useState(false);
  const { push } = useToast();

  useEffect(() => {
    let active = true;
    db.auth.mfa
      .listFactors()
      .then(({ data, error: listError }) => {
        if (listError) throw listError;
        const verified = data.totp?.find((item) => item.status === 'verified');
        if (active && verified) setFactor(verified.id);
        if (active) setReady(true);
      })
      .catch((exception) => {
        if (active) setError(exception.message);
      });
    return () => {
      active = false;
    };
  }, [setError]);

  async function enroll() {
    setBusy(true);
    setError('');
    try {
      const { data: existing } = await db.auth.mfa.listFactors();
      for (const item of existing?.totp ?? []) {
        if (item.status !== 'verified') await db.auth.mfa.unenroll({ factorId: item.id });
      }
      const { data, error: enrollError } = await db.auth.mfa.enroll({
        factorType: 'totp',
        friendlyName: 'eREA Admin',
      });
      if (enrollError) throw enrollError;
      setFactor(data.id);
      setTotp(data.totp);
    } catch (exception) {
      setError(exception.message);
    } finally {
      setBusy(false);
    }
  }

  async function verify(event) {
    event.preventDefault();
    setBusy(true);
    setError('');
    try {
      const { error: verifyError } = await db.auth.mfa.challengeAndVerify({
        factorId: factor,
        code,
      });
      if (verifyError) throw verifyError;
      await db.auth.refreshSession();
      push({ title: 'Second facteur validé', message: 'Session élevée en AAL2.' });
    } catch {
      setError('Code incorrect ou expiré. Renseignez le code courant de votre application.');
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="auth">
      <section className="auth-card">
        <Logo />
        <h1>Sécurisez votre accès</h1>
        <p className="auth-sub">
          {aal === 'aal2'
            ? 'Votre session est déjà élevée. Un instant…'
            : 'Saisissez le code à six chiffres de votre application d’authentification.'}
        </p>
        {error ? <div className="error">{error}</div> : null}

        {!ready ? (
          <p className="muted" style={{ fontSize: 12, textAlign: 'center' }}>
            Vérification des facteurs…
          </p>
        ) : !factor ? (
          <>
            <div className="auth-note">
              <KeyRound size={13} aria-hidden="true" />
              <span>
                Aucun facteur TOTP vérifié. Configurez l’application Google
                Authenticator, Authy ou 1Password avec une clé à usage unique.
              </span>
            </div>
            <Button variant="primary" size="lg" block onClick={enroll} loading={busy} style={{ marginTop: 12 }}>
              Configurer la double authentification
            </Button>
          </>
        ) : (
          <form onSubmit={verify}>
            {totp ? (
              <>
                <img className="qr" alt="QR code de configuration TOTP" src={totp.qr_code} />
                <p className="muted" style={{ fontSize: 12, textAlign: 'center' }}>
                  Scannez le QR code, ou saisissez cette clé :
                </p>
                <code className="secret">{totp.secret}</code>
              </>
            ) : (
              <p className="muted" style={{ fontSize: 12, textAlign: 'center' }}>
                Saisissez le code généré par votre application d’authentification.
              </p>
            )}
            <div className="field">
              <label className="field-label" htmlFor="mfa-code">
                Code de sécurité
              </label>
              <input
                id="mfa-code"
                className="input"
                inputMode="numeric"
                autoComplete="one-time-code"
                pattern="[0-9]{6}"
                maxLength={6}
                value={code}
                onChange={(event) => setCode(event.target.value.replace(/\D/g, ''))}
                style={{ fontFamily: 'ui-monospace, monospace', letterSpacing: '0.3em', textAlign: 'center', fontSize: 14 }}
                required
                autoFocus
              />
            </div>
            <Button type="submit" variant="primary" size="lg" block disabled={busy || code.length !== 6} loading={busy}>
              Vérifier le code
            </Button>
          </form>
        )}

        <div className="auth-links">
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => db.auth.signOut()}>
            <LogOut size={12} aria-hidden="true" />
            Se déconnecter
          </button>
          <span className="muted" style={{ fontSize: 12 }}>
            Perte du facteur : contactez un super admin
          </span>
        </div>
      </section>
    </main>
  );
}

export function Recovery() {
  const { setRecovering, setError, error } = useAuth();
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [busy, setBusy] = useState(false);
  const [show, setShow] = useState(false);

  async function submit(event) {
    event.preventDefault();
    if (password !== confirm) {
      setError('Les deux mots de passe ne correspondent pas.');
      return;
    }
    setBusy(true);
    setError('');
    const { error: updateError } = await db.auth.updateUser({ password });
    if (updateError) setError(updateError.message);
    else {
      setRecovering(false);
      window.history.replaceState({}, '', window.location.pathname);
    }
    setBusy(false);
  }

  return (
    <main className="auth">
      <section className="auth-card">
        <Logo />
        <h1>Nouveau mot de passe</h1>
        <p className="auth-sub">Choisissez un mot de passe robuste et unique à eREA Admin.</p>
        {error ? <div className="error">{error}</div> : null}
        <form onSubmit={submit}>
          <PasswordField
            id="new-password"
            label="Nouveau mot de passe"
            value={password}
            onChange={(event) => setPassword(event.target.value)}
            autoComplete="new-password"
            show={show}
            onToggle={() => setShow((value) => !value)}
            hint="8 caractères minimum, différent de l’ancien."
          />
          <PasswordField
            id="confirm-password"
            label="Confirmer le mot de passe"
            value={confirm}
            onChange={(event) => setConfirm(event.target.value)}
            autoComplete="new-password"
            show={show}
            onToggle={() => setShow((value) => !value)}
          />
          <Button type="submit" variant="primary" size="lg" block loading={busy} disabled={password.length < 8}>
            <Lock size={14} aria-hidden="true" />
            Enregistrer le mot de passe
          </Button>
        </form>
        <div className="auth-note" style={{ marginTop: 14 }}>
          <ShieldCheck size={13} aria-hidden="true" />
          <span>Après l’enregistrement, reconnectez-vous et validez votre second facteur.</span>
        </div>
      </section>
    </main>
  );
}
