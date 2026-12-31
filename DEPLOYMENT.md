# Phone Stock — actualización con recuperación y gestión de usuarios

## Qué incluye
- Inicio de sesión y recuperación de contraseña con Supabase Auth.
- Panel de administración para crear cuentas, asignar roles administrador/vendedor y activar/desactivar usuarios.
- El registro público permanece deshabilitado.
- El endpoint `/api/admin-users` valida el token de Supabase y vuelve a comprobar en la base de datos que quien llama tenga rol `admin`.
- La clave privada de Supabase solo se utiliza en una función de servidor de Vercel; nunca se incluye en `index.html`.
- Se conserva la consulta de vendedores a `products_catalog`, que no expone `pro_price`.

## Paso 1 — Actualizar el proyecto en GitHub
1. Descomprime el ZIP.
2. Sube y reemplaza los archivos manteniendo esta estructura: `index.html`, carpeta `api/`, carpeta `supabase/`, `vercel.json`, `ADMIN_SETUP.sql` y este archivo.
3. Haz commit y espera el despliegue automático de Vercel.

## Paso 2 — Configurar variables privadas en Vercel
En Vercel → proyecto `phone-stock` → Settings → Environment Variables, agrega:
- `SUPABASE_URL` = `https://TU_PROYECTO.supabase.co` (sin `/rest/v1/` al final).
- `SUPABASE_ANON_KEY` = la publishable key `sb_publishable_...` del proyecto.
- `SUPABASE_SERVICE_ROLE_KEY` = la clave `service_role`/secret del proyecto, tomada directamente desde Supabase API Keys.

IMPORTANTE: la clave service role/secret es privada. No la pegues en el código, GitHub, chats ni `index.html`. Guárdala únicamente como variable de entorno de Vercel. No uses esta clave en el navegador. Después de guardarlas, haz un nuevo Deploy (Redeploy) para que la función la reciba.

## Paso 3 — URL de recuperación
En Supabase → Authentication → URL Configuration:
- Site URL: `https://phone-stock-git-main-ai-collections-manager.vercel.app`
- Redirect URLs: `https://phone-stock-git-main-ai-collections-manager.vercel.app/**`

## Paso 4 — Uso
1. Inicia sesión con la cuenta que ya tiene rol `admin`.
2. Abre “Gestión de usuarios”.
3. Completa nombre, correo, contraseña inicial y rol; pulsa “Crear usuario”.
4. Comparte la contraseña inicial por un canal privado. El usuario podrá cambiarla con “¿Olvidaste tu contraseña?” después de iniciar sesión.
5. Usa Activar/Desactivar para suspender o reactivar cuentas.

Las cuentas se crean confirmadas por el administrador; no dependen del envío de correos de confirmación. La recuperación sí utiliza el servicio de correo de Supabase y está sujeta a los límites de correo del plan gratuito.

## Límites y costos
Esta entrega no requiere instalar paquetes ni contratar un servicio externo. Utiliza una función Node.js de Vercel y los endpoints de administración de Supabase. Los planes gratuitos tienen cuotas y límites variables; revisa el panel Usage de ambos proveedores. No se debe cambiar a un plan pagado sin autorización.

## Seguridad y validación
- No publicar nunca la clave service role/secret.
- El servidor comprueba el token de sesión y el rol admin en cada llamada.
- Los vendedores no pueden llamar a la gestión de usuarios.
- Las consultas de vendedor continúan usando la vista `products_catalog`, sin precio PRO.
- Antes de uso real, probar: creación de vendedor, creación de administrador (solo si se necesita), inicio de sesión de cada rol, desactivación y reactivación, recuperación de contraseña y acceso directo a `/api/admin-users` sin sesión (debe responder 401).

## Nota
El entorno de desarrollo no puede comprobar el estado del proyecto remoto ni ejecutar el despliegue en la cuenta del usuario. Esta actualización queda preparada; la configuración de las variables privadas y el despliegue deben realizarse en la cuenta del propietario.
