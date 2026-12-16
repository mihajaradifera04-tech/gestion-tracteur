# Journal de travail – TP Préparation Examen (sujet B : coopérative de tracteurs)

> Fichier à remplir **en parallèle** du travail et à rendre avec le projet.
> Renseigner chaque section au fur et à mesure, sans attendre la fin. Les heures sont notées au moment réel de l'action.

---

## 1. Identification du groupe

| Champ | Valeur |
|---|---|
| Promotion | 6 |
| Groupe (numéro ou nom) | |
| Lien du dépôt Git | |
| SGBD choisi (MySQL ou PostgreSQL) | MQLight |
| Heure de début du TP | 8h36 |
| Heure de fin du TP | |

### Membres du binôme

| Nom et prénom | Numéro d'étudiant | Adresse e-mail | Compte Git |
|---|---|---|---|
| Étudiant 1 |RADIFERA ANDRIAMISEZA Solo Mihaja| ETU004983| mihaja.radifera04@gmail.com | mihajaradifera04-tech (GitHub)
| Étudiant 2 |RAMAROKOTO Nirina Anthonie | ETU004917 | niea200606@gmail.com |

---

## 2. Répartition du travail

Indiquer pour chaque étape le responsable principal, l'heure de début et l'heure de fin.

| Étape | Responsable (E1, E2 ou les deux) | Début | Fin | Terminée (oui, non, partielle) |
|---|---|---|---|---|
| 1. Conception et base de données | E1 | 8h40| 9h01 | Oui |
| 2. Requêtes SQL : activité et bénéfices | E1 | 9h02| 9h05| Oui |
| 3. Pannes et disponibilité | E2 | 9h06| 9h08 | Oui|
| 4. Salaire et pourcentages modifiables | E2 | 9h10 | 9h15| Oui|
| 5. Application web (3 pages) | E2 | 9h16 | 9h20 | Oui |
| Bonus : interventions les plus rentables | E1 et E2 | 9h22 | 9h45| Requete fournie|
| Bonus : taux de pannes mensuel | E1 | 9h45| 9h56| Requete fournie|

### Commits principaux

| Heure | Auteur | Message du commit | Étape concernée |
|---|---|---|---|
| 9h58| RADIFERA ANDRIAMISEZA Solo Mihaja | Ajoutez le journal du TP| Creation du journal |
| | | | |
| | | | |

---

## 3. Étape 1 – Conception et base de données

### 3.1 Tables identifiées

| Table | Rôle | Colonnes principales |
|--tracteurs-|- Seuil journalier--|--id, immatriculation, modele, recette_minimum-|
| chauffeurs| Employees | nom, telephone|
| parcelle | parcelle des clients | nom, localiter, surface|
| intervention| table realiser et somme| id ,tracteur_id, chauffeur_id, parcelle_id, debut, fin, recette, gasoil|
| panne | Périodes d'indisponibilité | tracteur_id, debut, fin, description
| taux_salaire |Historique des taux | date_effet, taux_bas, taux_haut

### 3.2 Schéma (MCD ou MLD)

Coller ici le schéma (image ou texte) :

```
TRACTEURS (id , immatriculation, modele, recette_minimum)
CHAUFFEURS (nom, telephone)
PARCELLES (id , nom, localite, surface_ha)
INTERVENTIONS (id, tracteur_id, chauffeur_id, parcelle_id,
               debut, fin, recette, gasoil)
PANNES (id PK, tracteur_id, debut, fin, description)
TAUX_SALAIRE (id , date_effet , taux_bas, taux_haut)

TRACTEURS 1---N INTERVENTIONS N---1 CHAUFFEURS
PARCELLES 1---N INTERVENTIONS
TRACTEURS 1---N PANNES
TAUX_SALAIRE : historique des taux, sélectionné selon date_effet

```

### 3.3 Choix de conception à justifier

- Où est enregistré le couple chauffeur et tracteur pour une journée ?
  Réponse : chaque intervention mémorise le chauffeur et le tracteur.
- Comment est modélisée la panne (période avec date de début et date de fin) ?
  Réponse : table `pannes` avec `debut` et `fin` horodatés; un intervalle qui chevauche la date demandée rend le tracteur indisponible.
- Où est stocké le montant de recette minimum par tracteur ?
  Réponse :  colonne `tracteurs.recette_minimum`, puisque le seuil est propre à chaque tracteur.
- Où sont stockés les pourcentages de salaire (6 % et 20 %) ?
  Réponse : table `taux_salaire` historisée par date d'effet. Le calcul d'une journée sélectionne le taux le plus récent dont la date d'effet est antérieure ou égale au jour travaillé.


### 3.4 Script de création et données de test

Fichiers du dépôt : `sql/` (indiquer les noms)

```sql
    CREATE TABLE IF NOT EXISTS tracteurs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  immatriculation TEXT NOT NULL UNIQUE,
  modele TEXT NOT NULL,
  recette_minimum REAL NOT NULL CHECK (recette_minimum >= 0)
);
CREATE TABLE IF NOT EXISTS chauffeurs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom TEXT NOT NULL,
  telephone TEXT
);
CREATE TABLE IF NOT EXISTS parcelles (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom TEXT NOT NULL,
  localite TEXT NOT NULL,
  surface_ha REAL NOT NULL CHECK (surface_ha > 0)
);
CREATE TABLE IF NOT EXISTS interventions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tracteur_id INTEGER NOT NULL REFERENCES tracteurs(id),
  chauffeur_id INTEGER NOT NULL REFERENCES chauffeurs(id),
  parcelle_id INTEGER NOT NULL REFERENCES parcelles(id),
  debut TEXT NOT NULL,
  fin TEXT NOT NULL,
  recette REAL NOT NULL CHECK (recette >= 0),
  gasoil REAL NOT NULL CHECK (gasoil >= 0),
  CHECK (datetime(fin) > datetime(debut)),
  CHECK (date(fin) = date(debut))
);
CREATE INDEX IF NOT EXISTS idx_interventions_debut ON interventions(debut);
CREATE TABLE IF NOT EXISTS pannes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tracteur_id INTEGER NOT NULL REFERENCES tracteurs(id),
  debut TEXT NOT NULL,
  fin TEXT NOT NULL,
  description TEXT,
  CHECK (datetime(fin) > datetime(debut))
);
CREATE TABLE IF NOT EXISTS taux_salaire (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  date_effet TEXT NOT NULL UNIQUE,
  taux_bas REAL NOT NULL CHECK (taux_bas BETWEEN 0 AND 1),
  taux_haut REAL NOT NULL CHECK (taux_haut BETWEEN 0 AND 1),
  CHECK (taux_bas <= taux_haut)
);
-- Un chauffeur et un tracteur ne changent pas au cours d'une même journée.
CREATE TRIGGER IF NOT EXISTS intervention_journee_coherente
BEFORE INSERT ON interventions
WHEN EXISTS (
  SELECT 1 FROM interventions i
  WHERE date(i.debut) = date(NEW.debut)
    AND (
      i.chauffeur_id <> NEW.chauffeur_id
      OR i.tracteur_id <> NEW.tracteur_id
    )
)
BEGIN
  SELECT RAISE(ABORT, 'Un chauffeur et un tracteur sont fixes pour toute la journée.');
END;
CREATE TRIGGER IF NOT EXISTS intervention_journee_coherente_update
BEFORE UPDATE OF debut, chauffeur_id, tracteur_id ON interventions
WHEN EXISTS (
  SELECT 1 FROM interventions i
  WHERE i.id <> NEW.id AND date(i.debut) = date(NEW.debut)
    AND (
      i.chauffeur_id <> NEW.chauffeur_id
      OR i.tracteur_id <> NEW.tracteur_id
    )
)
BEGIN
  SELECT RAISE(ABORT, 'Un chauffeur et un tracteur sont fixes pour toute la journée.');
END;

```

Jeu de données : nombre de tracteurs, de chauffeurs, d'interventions, de jours couverts.
 3 tracteurs, 3 chauffeurs, 4 parcelles, 12 interventions réparties sur les 1er, 2 et 3 juin 2026, 1 période de panne et 1 taux initial.
---

## 4. Étape 2 – Requêtes SQL : activité et bénéfices

### Demande 1 – Liste par jour des tracteurs et du chauffeur (hectares, recette, gasoil)

```sql

SELECT date(i.debut) jour,t.immatriculation tracteur,c.nom chauffeur,
       ROUND(SUM(p.surface_ha),2) hectares,SUM(i.recette) recette,SUM(i.gasoil) gasoil
FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id
JOIN chauffeurs c ON c.id=i.chauffeur_id JOIN parcelles p ON p.id=i.parcelle_id
GROUP BY date(i.debut),t.id,c.id ORDER BY jour,tracteur;
```

Résultat obtenu (copie du tableau ou capture) :

```
  2026-06-01 | 7421 TB | Rabe Jean  | 5.7 | 230000 | 65000
2026-06-01 | 3186 TB | Rakoto Marie | 5.8 | 190000 | 60000
2026-06-02 | 9054 TB | Andria Paul | 5.7 | 280000 | 78000
2026-06-02 | 7421 TB | Rakoto Marie | 5.8 | 190000 | 58000
2026-06-03 | 3186 TB | Rabe Jean  | 5.7 | 245000 | 63000
2026-06-03 | 9054 TB | Andria Paul | 5.8 | 275000 | 79000
```

Difficultés rencontrées : On avais du mal a inserer les donnes aux departs

### Demande 2 – Total du bénéfice par tracteur

```sql

SELECT t.immatriculation,SUM(i.recette-i.gasoil) benefice
FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id
GROUP BY t.id ORDER BY benefice DESC;
```

Résultat obtenu :

``
9054 TB = 398000 Ar; 3186 TB = 312000 Ar; 7421 TB = 297000 Ar. Vérification manuelle pour 7421 TB : (230000−65000)+(190000−58000)=297000 Ar.

```

Vérification manuelle d'au moins un total (calcul à la main) :

### Demande 3 – Total du bénéfice par jour

```
SELECT date(debut) jour,SUM(recette-gasoil) benefice
FROM interventions GROUP BY date(debut) ORDER BY jour;
```

Résultat attendu : 01/06 = 295000 Ar; 02/06 = 334000 Ar; 03/06 = 378000 Ar.

Difficultés rencontrées : 


```

Résultat obtenu :

```
SELECT t.immatriculation,t.modele FROM tracteurs t
WHERE NOT EXISTS (SELECT 1 FROM pannes p WHERE p.tracteur_id=t.id
 AND date(p.debut)<=:jour AND date(p.fin)>=:jour);
```

```

---

## 5. Étape 3 – Pannes et disponibilité

### Demande 4 – Tracteurs disponibles à une date donnée

Dates testées (au moins une date avec panne, une date sans panne, une date en limite de période) :

| Date testée | Tracteurs attendus | Tracteurs obtenus | Conforme |
|--2026-06-01-|- Les trois tracteurs--|--Les trois tracteurs-|-Oui--|
| 2026-06-02 | 7421 TB et 9054 TB| 7421 TB et 9054 TB | Oui |
| 2026-06-03 | Les trois tracteurs | Les trois tracteurs | Oui |
| | | | |

```sql

SELECT t.immatriculation,t.modele FROM tracteurs t
WHERE NOT EXISTS (SELECT 1 FROM pannes p WHERE p.tracteur_id=t.id
 AND date(p.debut)<=:jour AND date(p.fin)>=:jour);
```


---

## 6. Étape 4 – Salaire des chauffeurs

### Demande 5 – Salaire journalier de chaque chauffeur

Règle appliquée : 20 % si recette journalière ≥ recette minimum, 6 % sinon.

```
WITH recettes AS (
 SELECT date(debut) jour,chauffeur_id,tracteur_id,SUM(recette) recette
 FROM interventions GROUP BY date(debut),chauffeur_id,tracteur_id
)
SELECT r.jour,c.nom,r.recette,t.recette_minimum,
 ROUND(r.recette*CASE WHEN r.recette>=t.recette_minimum THEN ts.taux_haut ELSE ts.taux_bas END,2) salaire
FROM recettes r JOIN chauffeurs c ON c.id=r.chauffeur_id
JOIN tracteurs t ON t.id=r.tracteur_id
JOIN taux_salaire ts ON ts.date_effet=(SELECT MAX(date_effet) FROM taux_salaire WHERE date_effet<=r.jour);



Résultat obtenu :

```
2026-06-01 Rabe Jean     recette 230000 seuil 180000 salaire 46000
2026-06-01 Rakoto Marie  recette 190000 seuil 160000 salaire 38000
2026-06-02 Andria Paul   recette 280000 seuil 200000 salaire 56000
2026-06-02 Rakoto Marie  recette 190000 seuil 180000 salaire 38000
2026-06-03 Rabe Jean     recette 245000 seuil 160000 salaire 49000
2026-06-03 Andria Paul   recette 275000 seuil 200000 salaire 55000
```

```

### Modification des pourcentages

Méthode choisie pour conserver les anciens salaires corrects (historique, date d'effet, autre) :

Schéma de la table des pourcentages :

```


```

Test réalisé (avant et après modification) :

| Chauffeur | Jour | Salaire avant modification | Salaire après modification | Identique pour les anciens jours |
|---|---|---|---|---|
| | | | | |
| | | | | |

---

## 7. Étape 5 – Application web (PHP Flight MVC)

### 7.1 Structure du projet

| Élément | Fichier ou dossier |
|---|---|
| Fichier de routes | |
| Contrôleurs | |
| Modèles ou accès base de données | |
| Vues | |
| Configuration de la base | |

### 7.2 Pages réalisées

| Page | Route | Contrôleur et méthode | Réalisée (oui, non, partielle) | Responsable |
|---|---|---|---|---|
| Saisie d'une intervention | | | | |
| Liste par jour avec filtre sur la date | | | | |
| Salaire journalier et modification des pourcentages | | | | |

### 7.3 Captures d'écran

Ajouter les images dans le dossier `captures/` du dépôt et les référencer :

- Saisie d'une intervention : `![saisie](captures/saisie.png)`
- Liste par jour : `![liste](captures/liste.png)`
- Salaire : `![salaire](captures/salaire.png)`

### 7.4 Fonctionnalités non terminées ou limites connues

-
-

---

## 8. Bonus (si le temps le permet)

### Interventions les plus rentables par jour

```sql

```

### Taux de pannes par mois (en pourcentage, 22 jours de travail par mois)

```sql

```

---

## 9. Usage de l'IA

Lister **chaque** prompt utilisé (assistant IA, moteur de recherche, forum), sans en omettre.

| N° | Heure | Étudiant | Outil | Prompt envoyé (copie intégrale) | Utilisation de la réponse (reprise telle quelle, adaptée, rejetée) |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |

### Exemple de réponse de l'IA corrigée ou rejetée

Décrire un cas où la réponse proposée était fausse ou inadaptée, et la correction apportée :

---

## 10. Bilan

### Fonctionnalités opérationnelles

-

### Points bloquants restants

-

### Apprentissages principaux (3 lignes maximum par étudiant)

- Étudiant 1 :
- Étudiant 2 :

### Déclaration

Nous déclarons que chaque membre du binôme peut expliquer l'ensemble du code et des requêtes rendus.

Signatures (noms) : 
