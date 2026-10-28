import React,{useState} from 'react';
import {NavLink,Routes,Route,useNavigate} from 'react-router-dom';
import {LayoutDashboard,MapPin,Users,Scissors,ShieldCheck,ClipboardList,MessageSquare,Wallet,Star,Settings,Shield,History,LogOut,Menu,Search} from 'lucide-react';
import {AuthProvider,useAuth,Login,Mfa,Recovery,Logo} from './auth.jsx';
import {db,canRead} from './backend.js';
import {Dashboard,DataPage,DetailPage,Finance,Live,Settings as SettingsPage} from './pages.jsx';
import {Loading,ErrorBanner} from './components.jsx';
import {catalog} from './catalog.js';
export default function App(){return <AuthProvider><Gate/></AuthProvider>;}
function Gate(){
 const {session,role,membership,ready,error,recovering}=useAuth();
 if(!ready)return <Loading/>;if(recovering)return <Recovery/>;if(!session)return <Login/>;
 if(membership===null)return <Loading/>;
 if(membership===false||!membership.is_active)return <main className="auth"><section className="auth-card"><Logo/><h1>Accès refusé</h1><p>Votre compte ne dispose pas d’un accès administrateur actif.</p><ErrorBanner message={error}/><button onClick={()=>db.auth.signOut()}>Se déconnecter</button></section></main>;
 if(!role)return <Mfa/>;
 return <Shell/>;
}
const navigation=[['/','Dashboard',LayoutDashboard],['/live','Carte live',MapPin],['/clients','Clients',Users],['/pros','Professionnels',Scissors],['/kyc','Validations',ShieldCheck],['/orders','Commandes',ClipboardList],['/disputes','Litiges',MessageSquare],['/finance','Finance',Wallet],['/reviews','Avis',Star],['/settings','Paramètres',Settings],['/admins','Administrateurs',Shield],['/audit','Audit',History]];
function Shell(){const {role,session}=useAuth();const [menu,setMenu]=useState(false),[search,setSearch]=useState('');const navigate=useNavigate();
 function find(e){e.preventDefault();if(/^[0-9a-f-]{36}$/i.test(search))navigate('/orders/'+search);else navigate('/clients?search='+encodeURIComponent(search));}
 return <div className="shell"><aside className={menu?'sidebar open':'sidebar'}><Logo/><p className="eyebrow">PILOTAGE DE L’ACTIVITÉ</p><nav>{navigation.filter(([url])=>canRead(role,url.slice(1))).map(([url,label,Icon])=><NavLink end={url==='/'} key={url} to={url} onClick={()=>setMenu(false)}><Icon size={18} className="nav-icon"/><span>{label}</span></NavLink>)}</nav><div className="sidebar-bottom"><span className="dev-dot"/><div className="sidebar-bottom-text"><span className="sidebar-brand">eREA Back-Office</span><small>Kinshasa · En ligne</small></div></div></aside><div className="main-shell"><header className="topbar"><button className="quiet mobile-menu" aria-label="Ouvrir le menu" onClick={()=>setMenu(v=>!v)}><Menu size={20}/></button><form onSubmit={find} className="global-search"><Search size={16} className="search-icon"/><input aria-label="Recherche globale" placeholder="Rechercher un client, pro ou commande…" value={search} onChange={e=>setSearch(e.target.value)}/></form><div className="operator"><div className="operator-meta"><span className="operator-email">{session.user.email}</span><small className="operator-role">{role==='super_admin'?'Super admin':role==='read_only'?'Lecture seule':role==='finance'?'Finance':'Support'}</small></div><button className="quiet logout-btn" title="Se déconnecter" aria-label="Se déconnecter" onClick={()=>db.auth.signOut()}><LogOut size={18}/></button></div></header><main className="content"><Routes><Route path="/" element={<Dashboard/>}/><Route path="/live" element={<Live/>}/><Route path="/finance" element={<Access section="finance"><Finance/></Access>}/><Route path="/settings" element={<SettingsPage/>}/>{Object.keys(catalog).map(kind=><React.Fragment key={kind}><Route path={'/'+kind} element={<Access section={kind}><DataPage key={kind} kind={kind}/></Access>}/>{catalog[kind].detail===kind&&<Route path={'/'+kind+'/:id'} element={<Access section={kind}><DetailPage key={kind} kind={kind}/></Access>}/>}</React.Fragment>)}<Route path="*" element={<section className="panel"><h1>Page introuvable</h1><NavLink to="/">Retour au dashboard</NavLink></section>}/></Routes></main></div></div>;
}

function Access({section,children}){const {role}=useAuth();return canRead(role,section)?children:<section className="panel"><h1>Accès refusé</h1><p>Votre rôle ne permet pas de consulter cette rubrique.</p><NavLink to="/">Retour au dashboard</NavLink></section>;}
