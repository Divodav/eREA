import { db } from './backend.js';

export function profileTableFor(role) {
  return role === 'super_admin' ? 'profiles' : 'admin_profiles';
}

export async function searchProfiles(term, limit = 8) {
  const query = String(term ?? '').trim();
  if (query.length < 2) return { rows: [], count: 0 };
  const { data, error } = await db.rpc('admin_search_profiles', {
    p_query: query,
    p_limit: limit,
  });
  if (error) throw error;
  return {
    rows: data ?? [],
    count: Number(data?.[0]?.total_count ?? 0),
  };
}
