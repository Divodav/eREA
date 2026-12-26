import { createClient } from '@supabase/supabase-js';
import { isAuthReturn, readSignupFlag } from './inscription.js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL?.trim();
const supabaseKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();

// Google ramène toujours vers /espace-pro, seule adresse autorisée dans Supabase
// Auth. À lire avant createClient, qui retire les jetons de l'adresse.
export const resumesSignup = typeof window !== 'undefined'
  && isAuthReturn(window.location.hash, window.location.search)
  && readSignupFlag(window.localStorage);

/** Client unique du site : deux clients se disputeraient la même session. */
export const supabase = supabaseUrl && supabaseKey
  ? createClient(supabaseUrl, supabaseKey)
  : null;
