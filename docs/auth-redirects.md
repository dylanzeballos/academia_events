# Correos de Supabase y login con Google

Cómo deben quedar los enlaces que Supabase envía por correo (confirmar cuenta,
recuperar contraseña, cambiar correo) y qué configura el nombre que muestra
Google al iniciar sesión.

## 1. Qué hace la app (código)

`lib/data/services/auth_service.dart` calcula el destino una sola vez:

| Plataforma | `redirectTo` |
|---|---|
| Android / iOS | `io.supabase.academia-events://login-callback/` |
| Web | `<origin actual>/auth/callback` (p. ej. `https://app.tudominio.com/auth/callback`) |

Ese destino se envía en:

- `signUp` → `emailRedirectTo`
- `resetPasswordForEmail` → `redirectTo`
- `updateUser` (cambio de correo) → `emailRedirectTo`

Sin esto Supabase usa el **Site URL** del proyecto, que por defecto suele quedar
en `http://localhost:3000`, y por eso los correos abrían localhost.

El deep link ya está registrado en:

- `android/app/src/main/AndroidManifest.xml` (`scheme="io.supabase.academia-events"`, `host="login-callback"`)
- `ios/Runner/Info.plist` (`CFBundleURLSchemes`)

Al abrir el enlace, `supabase_flutter` procesa la sesión y el router manda a
`/update-password` cuando el evento es `passwordRecovery`.

## 2. Configuración obligatoria en Supabase (Dashboard)

El MCP de Supabase no expone la configuración de Auth (solo SQL, edge functions,
logs y migraciones), así que estos valores se cambian a mano:

**Authentication → URL Configuration**

- **Site URL**: la URL pública de la web, nunca `localhost`.
  Ej.: `https://app.beatdance.com`
- **Redirect URLs** (agregar todas):
  - `io.supabase.academia-events://login-callback/`
  - `https://app.beatdance.com/auth/callback`
  - `http://localhost:PUERTO/auth/callback` (solo desarrollo)

Si una URL no está en la lista, GoTrue la descarta y usa el Site URL: vuelve a
aparecer `localhost:3000`.

**Authentication → Email Templates**

Los templates deben usar `{{ .ConfirmationURL }}`. Si alguien reemplazó el
enlace por uno fijo a `http://localhost:3000`, el `redirectTo` del código no
tiene efecto.

## 3. Nombre al entrar con Google

Lo que muestra Google (nombre de la app y dominio "ir a …") **no** se configura
en Supabase ni en el código: sale del cliente OAuth de Google.

En **Google Cloud Console → APIs y servicios → Pantalla de consentimiento OAuth**
(proyecto donde se creó el Client ID que está cargado en Supabase):

- **Nombre de la app**: `Beat Dance`
- **Correo de asistencia** y **dominio de la app**: el dominio propio
- **Dominios autorizados**: el dominio propio
- Publicar la app en producción y completar la verificación: así desaparece el
  aviso de "app no verificada" y el enlace "ir a …" deja de mostrar el dominio
  `*.supabase.co`.

El dominio de la redirección (`<project-ref>.supabase.co`) solo cambia si se
configura un **Custom Domain** del proyecto en Supabase (Project Settings →
Custom Domains) y se actualiza el `SUPABASE_URL` del `.env` y la redirect URI
del cliente OAuth.

El nombre de la app/web (`Beat Dance`) ya está configurado en:

- `web/index.html` (`<title>`, `apple-mobile-web-app-title`)
- `web/manifest.json` (`name`, `short_name`)
- `ios/Runner/Info.plist` (`CFBundleDisplayName`)
- `android/app/src/main/AndroidManifest.xml` (`android:label`)
- `lib/main.dart` (`MaterialApp.title`)
