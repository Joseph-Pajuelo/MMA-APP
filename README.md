# MMA Predictions, Quiz & News

Aplicación Flutter multiplataforma (Android & Web) para fans de las artes marciales mixtas (MMA):

- **Duelo Cara a Cara:** 19 métricas estadísticas reales con 4 niveles de dificultad y botón directo por peleador.
- **Octágono Blitz 60s:** Contrarreloj de 12 modos con combos, confeti, SFX y más de 225 peleadores Top 15 + campeones.
- **Carteleras y Pronósticos:** Análisis pre-pelea, campamentos, ventajas de estilo y simulador virtual de picks (sin dinero real).
- **Noticias MMA en vivo:** Feed en tiempo real en español (`ES`) e inglés (`EN`) con clasificación automática y fichas clicables del *Tale of the Tape*.
- **OctaDex Roster:** Enciclopedia completa filtrable por las 11 divisiones.

---

## Verificación local

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release --pwa-strategy=none
```

## Compilar `.aab` firmado para Google Play (GitHub Actions)

Este repositorio incluye el flujo [`.github/workflows/build-aab.yml`](.github/workflows/build-aab.yml) para generar `app-release.aab` firmado directamente en GitHub Actions sin necesidad de Android Studio en tu PC.

Consulta [`docs/PLAY_STORE_GUIDE.md`](docs/PLAY_STORE_GUIDE.md) para ver:
1. Cómo generar `upload-keystore.jks` con [`scripts/generate-keystore.ps1`](scripts/generate-keystore.ps1).
2. Qué 4 **GitHub Secrets** configurar.
3. Cómo activar GitHub Pages para [`docs/privacy-policy.html`](docs/privacy-policy.html).
4. Ficha ASO y respuestas de Google Play Console.

## Créditos y cumplimiento

- Las fotografías de peleadores incluidas en `assets/fighters/` cuentan con licencias Creative Commons / Dominio Público verificadas en Wikimedia Commons (atribuidas en `assets/data/attributions.json` y dentro de la app en **Créditos y legal**); los demás peleadores muestran tarjetas estilizadas originales.
- Aplicación independiente de entretenimiento y análisis estadístico; no acepta dinero real y no está afiliada a UFC® ni a ninguna promotora oficial.
