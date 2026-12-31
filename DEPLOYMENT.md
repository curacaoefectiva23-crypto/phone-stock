# Phone Stock — conexión Supabase y despliegue Vercel

## Estado de esta entrega
- Frontend conectado al proyecto Supabase indicado por el propietario.
- Inicio de sesión con Supabase Auth (correo y contraseña).
- Perfil/rol obtenido desde `public.profiles`.
- Vendedores leen exclusivamente `products_catalog` (sin `pro_price`).
- Administradores consultan `admin_products()` y guardan mediante `admin_save_product()`.
- Fichas técnicas compartidas; el primer inicio de sesión de administrador carga las fichas técnicas base que falten.
- Las altas, cambios de precio y stock se guardan en PostgreSQL.

## Paso 1 — crear el administrador
1. En Supabase, abre **Authentication → Users → Add user**.
2. Crea tu cuenta con correo y contraseña.
3. Copia el correo exacto que registraste.
4. Abre **SQL Editor**, reemplaza `TU_CORREO_ADMIN@DOMINIO.COM` en `ADMIN_SETUP.sql` y ejecuta el script.
5. Confirma que la consulta final muestre `admin`.

Los usuarios creados posteriormente en Authentication se registran automáticamente como `seller` por el trigger del esquema. No asignes el rol admin a vendedores.

## Paso 2 — publicar en Vercel
1. Sube el contenido de esta carpeta a un repositorio privado de GitHub (o importa el repositorio en Vercel).
2. En Vercel, selecciona **Add New → Project** e importa el repositorio.
3. Deja Framework Preset como **Other** y Root Directory como la carpeta que contiene `index.html`.
4. Pulsa **Deploy**. Es una web estática: no requiere `service_role` ni secretos en variables de entorno.
5. Abre la URL de Vercel e inicia sesión con la cuenta creada en Supabase.

La URL del proyecto y la publishable key están configuradas en `index.html`. La publishable key está diseñada para uso público; la protección de datos depende de RLS y de las funciones SQL con comprobación de rol.

## Paso 3 — cuentas de vendedores
1. En Supabase → Authentication → Users → Add user, crea una cuenta por vendedor.
2. Comparte las credenciales de forma segura con cada persona.
3. Cada usuario nuevo queda como `seller` automáticamente.

## Seguridad
- Nunca colocar la `service_role` / secret key en `index.html`, GitHub ni navegador.
- Los vendedores consultan `products_catalog`, que no contiene `pro_price`.
- El acceso al precio PRO se realiza solo por `admin_products()`, que valida el rol en el servidor.
- Las operaciones administrativas vuelven a validar el rol en funciones SQL.
- Mantén activas las políticas RLS del esquema.

## Validación antes de uso real
- Probar inicio de sesión admin y vendedor.
- Confirmar que el vendedor no recibe ni puede consultar el precio PRO.
- Cambiar un precio como admin y comprobar que aparece al recargar desde otro dispositivo.
- Probar desde una ventana privada y un teléfono.

Nota: el entorno de trabajo no tiene salida de red disponible, por lo que la conexión REST y el despliegue externo no pudieron verificarse desde aquí. La aplicación quedó preparada con la URL y publishable key proporcionadas; falta crear la cuenta admin, publicar en Vercel y realizar las pruebas de aceptación.
