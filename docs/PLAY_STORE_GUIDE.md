# Guía para compilar el `.aab` en GitHub Actions y publicar en Google Play Store

## Ficha recomendada en Google Play Console (ASO + Marca Segura)

> **Importante sobre la palabra `UFC`:** Google Play rechaza títulos o íconos que usen la marca registrada `UFC` si no tienes licencia oficial. Para posicionar por búsquedas sin riesgo de rechazo, mantén el título enfocado en **MMA** e incluye contexto fan en la descripción con el aviso de independencia.

- **Package / `applicationId`:** `com.josephpajuelo.mmaquiznews`
- **Ícono 512×512 PNG listo para subir:** `docs/play-store-icon-512.png`
- **Título en Inglés (máx. 30 caracteres):** `MMA Predictions, Quiz & News` *(28 caracteres)*
- **Título en Español (máx. 30 caracteres):** `MMA Pronósticos, Quiz y News` *(28 caracteres)*
- **Descripción breve ES (máx. 80 caracteres):** `Duelos cara a cara, quiz 60s, carteleras y noticias de MMA en vivo para fans.` *(78 caracteres)*
- **Descripción breve EN (máx. 80 caracteres):** `MMA head-to-head duels, 60s speed quiz, fight card picks & live combat news.` *(77 caracteres)*
- **Descripción completa sugerida (ES):**
  > Pon a prueba tu conocimiento de las artes marciales mixtas (MMA) con **MMA Predictions, Quiz & News**:
  >
  > - **Duelo Cara a Cara:** 19 tipos de preguntas estadísticas (KOs, sumisiones, alcance, defensa de derribo, ritmo de golpeo y más) con 4 niveles de dificultad y rotación sin repeticiones.
  > - **Octágono Blitz 60s:** Reto contrarreloj de 12 modos sobre más de 225 peleadores Top 15 y campeones de todas las divisiones.
  > - **Carteleras y Pronósticos:** Estadísticas pre-pelea, campamentos, cuotas informativas, comparación por estilos y simulador virtual de picks sin dinero real.
  > - **Noticias MMA en vivo:** Actualidad personal, retiros, lesiones, combates anunciados y resultados con fichas clicables del **Tale of the Tape**.
  >
  > *Aviso legal: Aplicación independiente creada para fans de las MMA. No realiza apuestas con dinero real y no está afiliada ni patrocinada por UFC®, TKO Group Holdings ni ninguna promotora oficial.*

---

## 1. Generar la firma Release (Keystore) en tu PC
1. Abre PowerShell en la carpeta raíz del proyecto y ejecuta:
   ```powershell
   .\scripts\generate-keystore.ps1
   ```
2. Ingresa una contraseña segura (mínimo 6 caracteres) y el alias (por defecto `upload`).
3. El script creará:
   - `android/app/upload-keystore.jks` (ignorado en Git)
   - `android/key.properties` (ignorado en Git)
   - `android/keystore_base64.txt` (temporal para copiar a GitHub)
4. **Respaldo obligatorio:** Guarda una copia de `upload-keystore.jks` y sus contraseñas en un lugar seguro (p. ej. gestor de contraseñas o Google Drive privado). Google Play exige la misma clave de subida para todas las futuras actualizaciones.

---

## 2. Configurar los 4 Secrets en GitHub (`Joseph-Pajuelo/MMA-APP`)
En GitHub ve a **Settings → Secrets and variables → Actions → New repository secret** y crea estos 4 secretos:

| Secret | Valor |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Todo el contenido de `android/keystore_base64.txt` |
| `ANDROID_KEYSTORE_PASSWORD` | Tu `storePassword` |
| `ANDROID_KEY_ALIAS` | Tu alias (ej. `upload`) |
| `ANDROID_KEY_PASSWORD` | Tu `keyPassword` |

Después de guardar `ANDROID_KEYSTORE_BASE64`, **elimina `android/keystore_base64.txt`** de tu PC.

---

## 3. Activar GitHub Pages para la Política de Privacidad
1. En el repo ve a **Settings → Pages**.
2. En **Source** elige **Deploy from a branch**.
3. Selecciona la rama **`main`** y la carpeta **`/docs`**, luego pulsa **Save**.
4. Tu Política de Privacidad quedará disponible en:
   `https://joseph-pajuelo.github.io/MMA-APP/privacy-policy.html`

---

## 4. Generar el `.aab` firmado con GitHub Actions
- Ve a la pestaña **Actions** en GitHub → selecciona **Build & Verify OctaPlay Android AAB** → **Run workflow** → deja `release_aab` → **Run workflow**.
- Cuando termine en verde, descarga el artefacto **`android-release-aab`**, que contiene:
  - `app-release.aab` (archivo para subir a Google Play Console)
  - `mapping.txt` (opcional, para desofuscar trazas de error en Play Console)
- También puedes crear un tag `v1.0.0` (`git tag v1.0.0 && git push origin v1.0.0`) para generar un **GitHub Release** automático con el `.aab` adjunto.

---

## 5. Respuestas recomendadas en Google Play Console

### Política de Privacidad y Seguridad de los datos (Data Safety)
- **URL de Política de Privacidad:** `https://joseph-pajuelo.github.io/MMA-APP/privacy-policy.html`
- **¿Recopila o comparte datos de usuario?** En v1 (con anuncios desactivados por defecto `ENABLE_ADS=false`), la app no recopila ni transmite datos personales del usuario (solo guarda progreso localmente en el dispositivo y lee titulares públicos deportivos de ESPN).

### Declaración de Anuncios (Ads)
- **¿Contiene anuncios?** En el build por defecto actual (`ENABLE_ADS=false`) se desactivaron los placeholders y simulaciones para cumplir Play Store, por lo que puedes declarar **"No, my app does not contain ads"** mientras no integres `google_mobile_ads`.
- Si más adelante activas AdMob real en una futura versión, actualiza esta declaración a **"Sí"** e incluye `app-ads.txt` + formulario UMP.

### Clasificación de contenido (IARC) y Simulador
- **¿Apuestas con dinero real?** **No** (es un simulador estadístico virtual con puntos sin dinero real, premios ni retiros).
- **Categoría sugerida:** Deportes (`Sports`) o Curiosidades (`Trivia`).

### Derechos de imagen y Noticias
- Antes del envío a Play Store asegúrate de que `assets/fighters/` no contenga imágenes comerciales con copyright de promotoras (usar fotos CC/PD verificadas o tarjetas vectoriales/estilizadas).
- No uses la marca registrada `UFC` en el título, descripción breve ni ícono de ficha de Play Store; utiliza términos genéricos como **MMA**, **Artes Marciales Mixtas**, **Octágono**.

### Pista de Pruebas Cerradas (cuentas personales nuevas)
- Si tu cuenta de desarrollador en Google Play es personal y creada después de noviembre de 2023, Google exige completar primero una **Prueba cerrada (Closed Testing)** con al menos **12 testers activos durante 14 días continuos** antes de habilitar **Producción**.
