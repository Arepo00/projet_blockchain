# MedTrace Backend (Spring Boot)

Ce service fournit une API REST pour tracer les médicaments sur une blockchain locale (Ganache) et stocker les métadonnées patients dans SQLite.

## Démarrer l'API

```bash
cd backend
mvn spring-boot:run
```

Assurez-vous que Ganache tourne sur `http://127.0.0.1:7545`. L'API écoute sur `http://localhost:8080`.

> ⚠️ La première compilation Maven télécharge le parent Spring Boot depuis Maven Central. Si vous êtes en environnement restreint,
> prévoyez un accès réseau ou copiez un cache Maven existant dans `~/.m2/repository` afin de démarrer l'API sans échec de
> résolution de dépendances.

## Endpoints principaux
- `POST /api/medications` : ajouter un médicament (`medId`, `owner`, `patientId` optionnel, `details` optionnel).
- `POST /api/medications/transfer` : transférer un médicament (`medId`, `fromOwner`, `toOwner`).
- `POST /api/medications/status` : mettre à jour le statut (`medId`, `status`, `actor` qui doit être le propriétaire courant).
- `GET /api/medications` : liste des médicaments.
- `GET /api/medications/{medId}/history` : historique des opérations.
