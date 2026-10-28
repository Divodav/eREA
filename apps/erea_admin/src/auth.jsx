import React,{createContext,useContext,useEffect,useState} from 'react';
import {db,rpc} from './backend.js';
export const AuthContext=createContext(null);
export const useAuth=()=>useContext(AuthContext);
export function AuthProvider({children}){
 const [session,setSession]=useState(null),[role,setRole]=useState(null),[membership,setMembership]=useState(null),[ready,setReady]=useState(false),[error,setError]=useState(''),[recovering,setRecovering]=useState(false);
 useEffect(()=>{db.auth.getSession().then(({data,error})=>{setSession(data.session);if(error)setError(error.message);setReady(true);});const {data}=db.auth.onAuthStateChange((event,session)=>{setSession(session);if(event==='PASSWORD_RECOVERY')setRecovering(true);});return()=>data.subscription.unsubscribe();},[]);
 useEffect(()=>{let active=true;setRole(null);setMembership(null);if(!session)return;
  Promise.all([rpc('admin_access'),db.from('admin_memberships').select('*').eq('user_id',session.user.id).maybeSingle()]).then(([role,res])=>{if(active){setRole(role);setMembership(res.data??false);if(res.error)setError(res.error.message);}}).catch(e=>active&&setError(e.message));
  return()=>{active=false;};
 },[session?.access_token]);
 return <AuthContext.Provider value={{session,role,membership,ready,error,setError,recovering,setRecovering}}>{children}</AuthContext.Provider>;
}
function translateAuthError(err, fallback = 'Opération indisponible. Vérifiez votre connexion.'){
 if(!err)return '';
 const code=String(err.code||'').toLowerCase();
 const msg=String(err.message||err||'').toLowerCase();
 if(code==='invalid_credentials'||msg.includes('invalid login credentials'))return 'Email ou mot de passe incorrect. Vérifiez vos identifiants.';
 if(code==='email_not_confirmed'||msg.includes('email not confirmed'))return 'Votre adresse email n’est pas encore confirmée.';
 if(code==='over_email_send_rate_limit'||code==='over_request_rate_limit'||msg.includes('rate limit'))return 'Trop de tentatives. Veuillez patienter quelques instants avant de réessayer.';
 if(code==='weak_password'||msg.includes('password should be'))return 'Le mot de passe est trop faible (8 caractères minimum).';
 if(code==='same_password'||msg.includes('different from the old password'))return 'Le nouveau mot de passe doit être différent de l’ancien.';
 if(msg.includes('fetch')||msg.includes('network'))return 'Connexion réseau indisponible. Vérifiez votre accès internet.';
 return err.message||fallback;
}
export function Login(){
 const {setError,error}=useAuth();const [email,setEmail]=useState(''),[password,setPassword]=useState(''),[busy,setBusy]=useState(false),[sent,setSent]=useState(false);
 async function login(e){e.preventDefault();setBusy(true);setError('');const {error}=await db.auth.signInWithPassword({email:email.trim().toLowerCase(),password});if(error)setError(translateAuthError(error,'Identifiants incorrects ou connexion indisponible.'));setBusy(false);}
 async function reset(){setBusy(true);setError('');const {error}=await db.auth.resetPasswordForEmail(email.trim().toLowerCase(),{redirectTo:window.location.origin});if(error)setError(translateAuthError(error));else setSent(true);setBusy(false);}
 return <main className="auth"><form className="auth-card" onSubmit={login}><Logo/><p className="eyebrow">ESPACE D’EXPLOITATION</p><h1>Connexion à eREA Admin</h1><p>Supervisez l’activité et accompagnez les professionnels.</p>{error&&<div role="alert" className="error">{error}</div>}<label>Email<input type="email" autoComplete="username" value={email} onChange={e=>setEmail(e.target.value)} required/></label><label>Mot de passe<input type="password" autoComplete="current-password" value={password} onChange={e=>setPassword(e.target.value)} required/></label><button disabled={busy}>{busy?'Connexion…':'Se connecter'}</button><button className="quiet" type="button" disabled={!email||busy} onClick={reset}>Mot de passe oublié ?</button>{sent&&<p role="status">Vérifiez votre boîte mail si cette adresse possède un compte.</p>}<small>Accès sécurisé AAL2 · Réservé aux opérateurs autorisés eREA</small></form></main>;
}
export function Logo({className = ''}){
 return (
  <div className={`logo ${className}`.trim()}>
   <img src="/logo_dark.png" alt="eREA" className="logo-banner" />
   <span className="logo-badge">ADMIN</span>
  </div>
 );
}
export function Mfa(){
 const {error,setError}=useAuth();const [factor,setFactor]=useState(null),[totp,setTotp]=useState(null),[code,setCode]=useState(''),[busy,setBusy]=useState(false);
 useEffect(()=>{let active=true;db.auth.mfa.listFactors().then(({data,error})=>{if(error)throw error;const factor=data.totp?.find(f=>f.status==='verified');if(active&&factor)setFactor(factor.id);}).catch(e=>setError(e.message));return()=>{active=false;};},[]);
 async function enroll(){setBusy(true);try{const {data:existing}=await db.auth.mfa.listFactors();for(const f of existing?.totp??[])if(f.status!=='verified')await db.auth.mfa.unenroll({factorId:f.id});const {data,error}=await db.auth.mfa.enroll({factorType:'totp',friendlyName:'eREA Admin'});if(error)throw error;setFactor(data.id);setTotp(data.totp);}catch(e){setError(e.message);}finally{setBusy(false);}}
 async function verify(e){e.preventDefault();setBusy(true);try{const {error}=await db.auth.mfa.challengeAndVerify({factorId:factor,code});if(error)throw error;await db.auth.refreshSession();}catch(e){setError('Code incorrect ou expiré. Réessayez avec un nouveau code.');}finally{setBusy(false);}}
 return <main className="auth"><section className="auth-card"><Logo/><h1>Sécurisez votre accès</h1><p>Utilisez le code à six chiffres de votre application d’authentification.</p>{error&&<div role="alert" className="error">{error}</div>}{!factor?<button onClick={enroll} disabled={busy}>Configurer la double authentification</button>:<form onSubmit={verify}>{totp&&<><img className="qr" alt="QR code de configuration TOTP" src={totp.qr_code}/><p>Ou saisissez cette clé dans votre application :</p><code className="secret">{totp.secret}</code></>}<label>Code de sécurité<input inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,''))} required/></label><button disabled={busy||code.length!==6}>Vérifier le code</button></form>}<button className="quiet" onClick={()=>db.auth.signOut()}>Se déconnecter</button></section></main>;
}
export function Recovery(){const {setRecovering,setError,error}=useAuth();const [password,setPassword]=useState(''),[busy,setBusy]=useState(false);async function submit(e){e.preventDefault();setBusy(true);const {error}=await db.auth.updateUser({password});if(error)setError(error.message);else{setRecovering(false);window.history.replaceState({},'',window.location.pathname);}setBusy(false);}return <main className="auth"><form className="auth-card" onSubmit={submit}><Logo/><h1>Nouveau mot de passe</h1>{error&&<div className="error">{error}</div>}<label>Mot de passe<input type="password" minLength={8} value={password} onChange={e=>setPassword(e.target.value)} required/></label><button disabled={busy}>Enregistrer</button></form></main>;}
