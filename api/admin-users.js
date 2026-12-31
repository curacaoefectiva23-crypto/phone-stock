const BASE = (process.env.SUPABASE_URL || '').replace(/\/$/, '');
const ANON = process.env.SUPABASE_ANON_KEY || '';
const SERVICE = process.env.SUPABASE_SERVICE_ROLE_KEY || '';

function send(res, status, body) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(body));
}
async function sb(path, options = {}, key = SERVICE, bearer = key) {
  return fetch(`${BASE}${path}`, {
    ...options,
    headers: {
      apikey: key,
      Authorization: `Bearer ${bearer}`,
      'Content-Type': 'application/json',
      ...(options.headers || {})
    }
  });
}
module.exports = async (req, res) => {
  if (!BASE || !ANON || !SERVICE) return send(res, 500, { error: 'Faltan variables de entorno de Supabase en Vercel.' });
  const auth = req.headers.authorization || '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7) : '';
  if (!token) return send(res, 401, { error: 'Sesión no válida. Inicia sesión nuevamente.' });
  try {
    const who = await fetch(`${BASE}/auth/v1/user`, { headers: { apikey: ANON, Authorization: `Bearer ${token}` } });
    if (!who.ok) return send(res, 401, { error: 'La sesión expiró. Inicia sesión nuevamente.' });
    const user = await who.json();
    const profileRes = await sb(`/rest/v1/profiles?id=eq.${encodeURIComponent(user.id)}&select=role`);
    if (!profileRes.ok) return send(res, 500, { error: 'No se pudo validar el rol del administrador.' });
    const profiles = await profileRes.json();
    if (!profiles[0] || profiles[0].role !== 'admin') return send(res, 403, { error: 'Solo un administrador puede gestionar usuarios.' });

    if (req.method === 'GET') {
      const listRes = await sb('/auth/v1/admin/users?page=1&per_page=100');
      const list = await listRes.json();
      if (!listRes.ok) return send(res, listRes.status, { error: list.message || 'No se pudieron listar los usuarios.' });
      const users = list.users || [];
      const ids = users.map(u => u.id);
      let roleMap = {};
      if (ids.length) {
        const pRes = await sb(`/rest/v1/profiles?id=in.(${ids.join(',')})&select=id,role,full_name`);
        if (pRes.ok) for (const p of await pRes.json()) roleMap[p.id] = p;
      }
      return send(res, 200, { users: users.map(u => ({ id: u.id, email: u.email, full_name: u.user_metadata?.full_name || '', role: roleMap[u.id]?.role || 'seller', disabled: !!u.banned_until, created_at: u.created_at })) });
    }

    if (req.method === 'POST') {
      let body = req.body;
      if (!body || typeof body !== 'object') {
        let raw = ''; for await (const chunk of req) raw += chunk;
        try { body = JSON.parse(raw || '{}'); } catch { return send(res, 400, { error: 'Solicitud inválida.' }); }
      }
      const email = String(body.email || '').trim().toLowerCase();
      const full_name = String(body.full_name || '').trim();
      const password = String(body.password || '');
      const role = body.role === 'admin' ? 'admin' : 'seller';
      if (!/^\S+@\S+\.\S+$/.test(email) || password.length < 8 || !full_name) return send(res, 400, { error: 'Completa nombre, correo válido y contraseña de al menos 8 caracteres.' });
      const createRes = await sb('/auth/v1/admin/users', { method: 'POST', body: JSON.stringify({ email, password, email_confirm: true, user_metadata: { full_name } }) });
      const created = await createRes.json();
      if (!createRes.ok) return send(res, createRes.status, { error: created.msg || created.message || created.error_description || 'No se pudo crear la cuenta.' });
      const updateProfile = await sb(`/rest/v1/profiles?id=eq.${encodeURIComponent(created.id)}`, { method: 'PATCH', headers: { Prefer: 'return=minimal' }, body: JSON.stringify({ full_name, role }) });
      if (!updateProfile.ok) return send(res, 500, { error: 'La cuenta fue creada, pero no se pudo asignar el rol. Contacta al administrador antes de entregar el acceso.' });
      return send(res, 201, { ok: true, message: 'Usuario creado correctamente.', user: { id: created.id, email, full_name, role } });
    }

    if (req.method === 'PATCH') {
      let body = req.body;
      if (!body || typeof body !== 'object') { let raw = ''; for await (const chunk of req) raw += chunk; try { body = JSON.parse(raw || '{}'); } catch { return send(res, 400, { error: 'Solicitud inválida.' }); } }
      const id = String(body.id || '');
      if (!/^[0-9a-f-]{36}$/i.test(id) || typeof body.disabled !== 'boolean') return send(res, 400, { error: 'Datos de usuario inválidos.' });
      if (id === user.id && body.disabled) return send(res, 400, { error: 'No puedes desactivar tu propia cuenta.' });
      const updateRes = await sb(`/auth/v1/admin/users/${encodeURIComponent(id)}`, { method: 'PUT', body: JSON.stringify({ ban_duration: body.disabled ? '876000h' : 'none' }) });
      const updated = await updateRes.json();
      if (!updateRes.ok) return send(res, updateRes.status, { error: updated.msg || updated.message || 'No se pudo actualizar el usuario.' });
      return send(res, 200, { ok: true, message: body.disabled ? 'Usuario desactivado.' : 'Usuario activado.' });
    }
    res.setHeader('Allow', 'GET, POST, PATCH');
    return send(res, 405, { error: 'Método no permitido.' });
  } catch (e) {
    return send(res, 500, { error: 'Error interno al gestionar usuarios.' });
  }
};
