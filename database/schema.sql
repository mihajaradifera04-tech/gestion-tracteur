PRAGMA foreign_keys = ON;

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
