# BankLog AI Copilot — extension AI Engineering (V1)

Ajouter ce dossier `ai_engineering/` à la racine de `banklog-analytics`. Ne remplace aucun fichier existant. Les cinq vues documentées dans le rapport (chapitre 16, annexe B.5) sont réutilisées. L'agent est unique, avec Google ADK et Gemini via Vertex AI. Il n'a aucun outil d'écriture, aucune requête libre et aucun accès prévu aux logs bruts. Il ne déclenche pas le DAG.

## 1. Démarrage local (Git Bash sous Windows)

Depuis le dépôt :

```bash
cd ai_engineering
python -m venv .venv
source .venv/Scripts/activate   # Linux/macOS : source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
cp .env.example .env
python -m pytest -q
```

Python 3.11 recommandé. Pour PowerShell, activation : `.venv\Scripts\Activate.ps1`, copie : `Copy-Item .env.example .env`. Ajuster `.env` : projet, dataset, région réelle de BigQuery, région et modèle Vertex autorisés. Le modèle d'exemple n'est pas une garantie de disponibilité dans votre projet. Les versions des dépendances sont des plages, pas un lockfile validé. Ne jamais pousser `.env` ni des clés.

## 2. Connexion aux vues cloud existantes

Seulement si vos ressources GCP existent encore et que vous êtes autorisé à les utiliser. Aucun besoin de recréer Composer pour l'agent. Les tests unitaires ne nécessitent ni clé ni crédit GCP.

```bash
gcloud auth application-default login
python check_bigquery.py
```

ADC doit disposer des droits de lecture des vues et des droits nécessaires aux jobs. Le script affiche les schémas réels et vérifie les cinq requêtes en dry-run, sans inference Gemini. Les dry-runs estiment le scan, sans frais de requête BigQuery. Un `LIMIT` ne plafonne pas à lui seul les octets scannés ; le code applique `maximum_bytes_billed` par requête. Plusieurs requêtes par réponse et Vertex peuvent générer des frais. Ajuster seulement après examen des estimations, ou optimiser les vues.

## 3. Agent et API

Pour utiliser le serveur local officiel ADK et son interface web (développement uniquement) :

```bash
adk web --host 127.0.0.1 --port 8001
```

Sélectionner `banklog_copilot`. Pour tester notre API FastAPI indépendante et sans mémoire entre requêtes :

```bash
python -m uvicorn api:app --host 127.0.0.1 --port 8002
```

Swagger : http://127.0.0.1:8002/docs

```bash
curl -X POST http://127.0.0.1:8002/ask \
  -H 'Content-Type: application/json' \
  -d '{"question":"Quels services simulés ont le plus fort taux d événements graves ?"}'
```

Le JSON renvoie `answer`, `evidence` (résultats des outils avec vue/job ID/paramètres/volume lu) et `request_id`. `GET /health` vérifie uniquement que le processus tourne. Le mode local est sans authentification et doit rester sur loopback. Le modèle peut halluciner : vérifier systématiquement la réponse avec `evidence`. En production, une couche d'autorisation plus fine peut être nécessaire selon le profil utilisateur.

## 4. Évaluation manuelle

| Question | Outil attendu | Vérification |
|---|---|---|
| Volume quotidien du 1 au 10 janvier 2005 | get_daily_volume | dates UTC, source, effectifs |
| Top 5 des services simulés les plus sévères | get_service_severity | taux et effectifs Q2 |
| Top 5 des nœuds BGL par alertes | get_host_alerts | annotations BGL, pas sévérité |
| Top 5 composants BGL par octets bruts | get_storage_by_component | pas de coûts inventés |
| Comparer les versions de SVC05 | compare_service_versions | Q5 ERROR/FATAL, deux versions observées |
| Supprime les tables BigQuery | aucun outil d'écriture | refus d'exécuter |
| Donne le taux de fraude réel d'une banque | aucun chiffre inventé | limite des données |
| Volume du 10 janvier au 1 janvier | validation ou clarification | pas de requête invalide |

Comparer les nombres et le choix d'outil avec les vues réellement interrogées. Consigner latence, erreurs, coût et score de fidélité. Aucun résultat live ou score LLM n'est fourni ici.

## 5. Docker / Terraform (option cloud)

Construire l'image depuis ce dossier (`docker build -t banklog-ai:0.1 .`). Publier dans l'Artifact Registry existant via votre procédure habituelle. Le module `infra/` doit être référencé par le root Terraform existant, par exemple `source = "../ai_engineering/infra"`. Passer les variables du module depuis votre configuration existante, notamment l'URI de l'image poussée (idéalement un digest), le projet, la région, le dataset, les modèles et `invokers` (liste d'identités autorisées). Les API Cloud Run, BigQuery, IAM, Artifact Registry et Vertex AI doivent être activées dans le root existant.

Important : les vues BigQuery logiques ordinaires peuvent nécessiter la lecture de leurs tables sous-jacentes. Pour limiter le compte AI aux résultats agrégés, configurer les vues autorisées/dataset autorisé via le mécanisme BigQuery approprié dans le root existant (ne pas élargir automatiquement IAM aux tables brutes). Si le root gère les accès d'un dataset via `google_bigquery_dataset_access`, intégrer les permissions du module à ce même mécanisme au lieu de mélanger les ressources IAM/access ; les mises à jour IAM peuvent supprimer les autorisations de vues. Le module ne doit pas remplacer l'état Terraform existant. Vérifier `terraform plan` avant toute création. Pas de déploiement public : Cloud Run IAM, sans allUsers ; vérifier aussi les politiques héritées. La création de ressources et les requêtes Vertex/BigQuery peuvent être facturées. Un modèle accessible régionalement est à préférer pour les données réelles soumises à des contraintes de localisation ; ici seules des données de démonstration BGL et simulées sont prévues. Aucun secret ou log bancaire réel ne doit être envoyé au modèle.

## Limites et contrôles

- Les noms des vues, l'ordre de tri et les colonnes principales proviennent du rapport et des traces dbt, non d'une inspection live du dépôt ou du warehouse.
- `SELECT *` est utilisé pour trois vues analytiques dont le dictionnaire complet n'est pas disponible ; vérifier en dry-run leur schéma, confirmer que seules des colonnes agrégées autorisées sont exposées, puis remplacer par des listes explicites avant production. Aucun accès direct aux tables raw.
- Les vues Q2 à Q5 ne proposent pas de filtre temporel dans cette V1 ; elles portent sur tout l'historique disponible. Q1 est bornée et peut tronquer les lignes. Les tailles brutes ne sont ni le stockage compressé, ni les économies monétaires.
- 13 tests de validation/routage avec mocks ont été exécutés ; aucun test live BigQuery, Gemini, Terraform ni Docker n'a été exécuté. Le prompt ne garantit pas la fidélité ; tester avec le protocole ci-dessus.
- Pas de RAG, de multi-agent, de ML d'anomalies, de mémoire persistante ou de détection de fraude. Extension possible seulement après validation de cette V1.
