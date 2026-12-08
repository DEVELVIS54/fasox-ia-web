# Passation déploiement — FasoX IA Web

À l'attention de l'agent de déploiement. Tout ce qu'il faut savoir pour mettre en ligne.

## 1. Ce qui est prêt

| Élément | Emplacement | État |
|---|---|---|
| Front web Flutter | `C:\Users\elvis\Desktop\ia_juridique_bf_web` | compile (`flutter analyze` sans erreur, `flutter build web` OK) |
| Workflow GitHub Pages | `.github/workflows/deploy-pages.yml` | prêt, déclenché sur push `main` |
| Backend Django (API) | `C:\Users\elvis\Desktop\ia_juridique_bf` → dépôt `DEVELVIS54/IA` (branche `master`) | correctif streaming fait **en local, non commité** |

Le dossier web n'est **pas encore un dépôt git** et n'a pas de remote.

## 2. Front (site statique)

- Build : `flutter build web --release --dart-define=API_BASE_URL=https://<API>/api`
  (ajouter `--base-href "/<nom-du-depot>/"` pour GitHub Pages ; le workflow le fait).
- Sortie : `build/web/` — 100 % statique, aucun secret dedans.
- L'URL de l'API est **figée à la compilation** : la changer = recompiler.
- Hébergeurs gratuits possibles : GitHub Pages (workflow fourni, variable de dépôt
  `API_BASE_URL`), Netlify, Cloudflare Pages, Vercel (publier `build/web`).
- Navigation interne sans routes d'URL : aucune règle de réécriture nécessaire.

## 3. Backend — points bloquants

1. **API injoignable** : `http://167.233.56.193:8000` ne répondait pas le 08/12/2026
   (le workflow `.github/workflows/deploy.yml` du backend vise ce VPS).
2. **HTTPS obligatoire** : le site sera servi en HTTPS ; le navigateur bloque les appels
   vers une API `http://` (contenu mixte). Il faut l'API derrière HTTPS
   (Nginx + Let's Encrypt avec un nom de domaine, ou hébergeur avec HTTPS).
3. **CORS** : `CORS_ALLOWED_ORIGINS` doit contenir l'origine exacte du site
   (ex. `https://develvis54.github.io`), `DEBUG=False` en production.
   `ALLOWED_HOSTS` doit contenir le domaine de l'API.
4. **Correctif à pousser** : `juridique/views.py` — suppression de
   `response['Connection'] = 'keep-alive'` dans `AskStreamView` (en-tête interdit en WSGI
   → 500 sur `/api/ask/stream/`, que le site web utilise pour les réponses).
   Attention : `juridique/services/rag_service.py` contient aussi des modifications
   locales antérieures, non liées à ce travail.
5. **Migration en attente** : `documents` a une migration non appliquée
   (`python manage.py migrate`) — nécessaire pour l'analyse de documents.
6. **Clé Groq** : la clé du `.env` local est refusée par Groq (« Invalid API Key »).
   Vérifier celle de production.
7. Le backend tourne avec `runserver` dans le Dockerfile : à remplacer par gunicorn
   en production (déjà dans `requirements.txt`) ; garder un timeout long (> 60 s)
   pour le streaming et l'analyse de PDF, et `proxy_buffering off` côté Nginx.

## 4. Vérification après mise en ligne

- Inscription puis connexion depuis le site.
- Question dans le chat : la réponse doit s'afficher progressivement.
- 👍 sur une réponse, suppression d'une conversation.
- Envoi d'un PDF texte < 10 Mo dans « Analyser un document ».
