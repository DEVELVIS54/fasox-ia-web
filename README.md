# FasoX IA — version web

Version web (Flutter Web) de l'assistant juridique **FasoX IA / IA Juridique BF**,
inspirée de l'app mobile Flutter ([DEVELVIS54/FX](https://github.com/DEVELVIS54/FX))
et branchée sur la même API Django ([DEVELVIS54/IA](https://github.com/DEVELVIS54/IA)).

## Fonctionnalités

- Connexion / inscription (JWT, rafraîchissement automatique du jeton, session conservée)
- Chat juridique avec **réponses en streaming** (`/api/ask/stream/`) et rendu Markdown
- Historique des conversations (ouvrir, supprimer), nouvelle conversation
- 👍 / 👎 sur les réponses (`/api/messages/<id>/feedback/`), copie d'une réponse
- Analyse de PDF (`/api/documents/upload/`), historique des documents analysés,
  bouton « Poser des questions sur ce document »
- Changement de mot de passe, déconnexion
- Mise en page adaptative : barre latérale fixe sur ordinateur, tiroir sur mobile
- Design repris de l’app mobile finale (AndroidStudioProjects/fX) : noir et or, logo étoile, thème sombre par défaut avec bascule clair/sombre

## Structure

```
lib/
  config/     api_config.dart (URL de l'API), theme.dart (couleurs, polices)
  models/     modèles User, Conversation, Message, Document
  services/   api_client.dart (HTTP, JWT, SSE, upload), services.dart
  providers/  auth, chat, documents (Provider)
  screens/    auth_screen, home_shell (barre latérale), chat_view, documents_view
  widgets/    logo, rendu Markdown, indicateur de frappe…
```

## Lancer en local

```bash
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api
```

Le backend Django doit tourner avec `DEBUG=True` (CORS ouvert) ou avoir l'origine
du site web dans `CORS_ALLOWED_ORIGINS`.

## Construire pour la production

```bash
flutter build web --release --dart-define=API_BASE_URL=https://VOTRE-API/api
```

Le site statique est dans `build/web/` : il peut être hébergé gratuitement sur
GitHub Pages, Netlify, Cloudflare Pages ou Vercel.

### GitHub Pages (workflow inclus)

1. Pousser ce dossier dans un dépôt GitHub (branche `main`).
2. *Settings → Pages → Source* : **GitHub Actions**.
3. *Settings → Secrets and variables → Actions → Variables* : créer
   `API_BASE_URL` = `https://VOTRE-API/api`.
4. Chaque push sur `main` construit et publie le site
   (`.github/workflows/deploy-pages.yml`).

## Côté backend (obligatoire avant la mise en ligne)

- **HTTPS** : un site servi en HTTPS ne peut pas appeler une API en `http://`
  (contenu mixte bloqué par le navigateur). L'API doit donc être en HTTPS
  (Nginx + Let's Encrypt sur le VPS, ou hébergeur qui fournit HTTPS).
- **CORS** : ajouter l'URL du site web dans `CORS_ALLOWED_ORIGINS`, par ex.
  `CORS_ALLOWED_ORIGINS=https://develvis54.github.io`.
- **Streaming** : `juridique/views.py` (`AskStreamView`) ne doit plus envoyer
  l'en-tête `Connection: keep-alive` (interdit en WSGI → erreur 500).
  Si l'API passe derrière Nginx, garder `X-Accel-Buffering: no` (déjà présent).
