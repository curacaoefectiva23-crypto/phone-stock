-- Ejecutar después de crear el usuario administrador en Supabase > Authentication > Users.
-- Reemplaza el correo por el correo exacto de esa cuenta.
update public.profiles
set role = 'admin'
where id = (
  select id from auth.users where email = 'TU_CORREO_ADMIN@DOMINIO.COM'
);

-- Verifica que el rol quedó asignado:
select p.id, u.email, p.role
from public.profiles p
join auth.users u on u.id = p.id
where u.email = 'TU_CORREO_ADMIN@DOMINIO.COM';
