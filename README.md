# Projet Blockchain – Traçabilité des médicaments

Prototype complet avec un backend Java Spring Boot (API + SQLite) et un frontend Flutter consommant l'API. Le backend prévoit une connexion à une blockchain locale Ganache via Web3j.

## Structure
- `backend/` : API REST Spring Boot (Maven) pour gérer les médicaments, les transferts et le statut.
- `frontend/` : application Flutter simple (Material) pour interagir avec l'API.

## Prérequis
- JDK 17, Maven, Flutter SDK
- Ganache en local sur `http://127.0.0.1:7545`

## Lancer le backend
```bash
cd backend
mvn spring-boot:run
```

> ⚠️ La première exécution Maven doit télécharger les dépendances Spring Boot depuis Maven Central. Vérifiez que votre poste a accès
> au registre ou préparez un cache Maven local (répertoire `~/.m2/repository`) pour un fonctionnement 100% hors ligne.

## Lancer le frontend
```bash
cd frontend
flutter run -d chrome --dart-define=API_URL=http://localhost:8080
```

Sur un émulateur Android, utilisez `--dart-define=API_URL=http://10.0.2.2:8080` ou laissez la valeur par défaut qui choisit automa
tiquement `10.0.2.2`.
