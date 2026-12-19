# Verificación de Google (pantalla de consentimiento OAuth)

Google rechaza la verificación cuando la página principal o la política de
privacidad no cumplen estos requisitos. Un enlace de Google Drive **no sirve**
en ninguno de los dos campos.

## Por qué falla con Drive

- **Página principal**: Google exige que el dominio esté **verificado en Google
  Search Console con la misma cuenta** que administra el proyecto de Google
  Cloud. Un `drive.google.com/...` no es un dominio propio y no se puede
  verificar.
- **Política de privacidad**: debe ser una **página HTML pública** (sin login,
  sin PDF embebido) con contenido suficiente. Google no puede confirmar el
  contenido de un archivo de Drive y responde "no tiene suficiente contenido".

## Requisitos que debe cumplir el sitio

1. Dominio propio (ej. `beatdance.com` o `beatdance.com.bo`).
2. HTTPS y accesible sin iniciar sesión.
3. Página principal con contenido real sobre la app.
4. Política de privacidad en el **mismo dominio**, con secciones claras sobre:
   - responsable del tratamiento y contacto;
   - datos que se recopilan (cuenta, Google, perfil, actividad, pagos, push);
   - finalidades y base legal;
   - con quién se comparten (Supabase, Google, Firebase, PagosYa);
   - conservación, seguridad y derechos del usuario;
   - eliminación de cuenta y menores de edad.
5. Ambas URLs deben ser distintas: la home no puede ser la misma que la política.

## Archivos listos en el repo

```
site/index.html        → página principal
site/privacidad.html   → política de privacidad
```

Antes de publicar, completar los marcadores amarillos
(`[COMPLETAR: ...]`) con:

- nombre legal de la empresa o persona responsable,
- ciudad y país,
- correo de privacidad / contacto.

## Cómo publicarlo

**Opción A — hosting estático gratuito (recomendado)**

1. Subir el contenido de `site/` a Netlify Drop, Vercel, GitHub Pages o
   Firebase Hosting.
2. Configurar el dominio propio (o subdominio) en ese hosting.
3. Quedan:
   - Home: `https://tudominio.com`
   - Política: `https://tudominio.com/privacidad.html`

**Opción B — junto a la app web Flutter**

1. Copiar `site/privacidad.html` a `web/privacidad.html`.
2. Compilar y desplegar la app web.
3. La política queda en `https://app.tudominio.com/privacidad.html` y la home en
   `https://app.tudominio.com`. Si la home es solo el login, conviene usar la
   Opción A para la página principal.

## Verificar el dominio en Google Search Console

1. Entrar a <https://search.google.com/search-console> con la **misma cuenta**
   que administra el proyecto de Google Cloud.
2. Agregar una propiedad de tipo **Dominio**.
3. Verificar por **DNS** (registro TXT en el proveedor del dominio) o, si es
   subdominio, por archivo HTML o etiqueta meta.
4. Esperar la confirmación (puede tardar hasta 24 h).

## Volver a enviar la verificación

1. Google Cloud Console → **APIs y servicios → Pantalla de consentimiento OAuth**.
2. Completar:
   - **Nombre de la app**: `Beat Dance`.
   - **Página principal de la aplicación**: `https://tudominio.com`.
   - **Política de privacidad**: `https://tudominio.com/privacidad.html`.
   - **Dominio de la app** y **dominios autorizados**: `tudominio.com`.
3. Guardar y volver a enviar la verificación. Google pide esperar **24 h**
   después de verificar el dominio antes de reintentar.

## Notas

- La URL de la política debe ser estable: no la cambies durante la revisión.
- Si más adelante publicás en Google Play, la consola pedirá la misma política y
  el formulario de **Seguridad de los datos**; usá estas mismas URLs.
- El nombre y el dominio que muestra Google al iniciar sesión salen de esta
  pantalla de consentimiento, no de Supabase (ver `docs/auth-redirects.md`).
