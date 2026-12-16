INSERT INTO tracteurs (immatriculation, modele, recette_minimum) VALUES
('7421 TB', 'Kubota M7040', 180000), ('3186 TB', 'Massey Ferguson 375', 160000), ('9054 TB', 'New Holland TT75', 200000);
INSERT INTO chauffeurs (nom, telephone) VALUES
('Rabe Jean', '034 12 345 67'), ('Rakoto Marie', '032 45 678 90'), ('Andria Paul', '033 78 901 23');
INSERT INTO parcelles (nom, localite, surface_ha) VALUES
('Parcelle Antanety', 'Antanety', 2.5), ('Parcelle Vinaninkarena', 'Vinaninkarena', 3.2),
('Parcelle Ambohimena', 'Ambohimena', 1.8), ('Parcelle Andranomanelatra', 'Andranomanelatra', 4.0);
INSERT INTO taux_salaire (date_effet, taux_bas, taux_haut) VALUES ('2026-01-01', 0.06, 0.20);
-- 12 interventions, réparties sur trois jours. Une seule paire chauffeur/tracteur par jour.
INSERT INTO interventions (tracteur_id, chauffeur_id, parcelle_id, debut, fin, recette, gasoil) VALUES
(1,1,1,'2026-06-01 07:00','2026-06-01 10:00',120000,35000),
(1,1,2,'2026-06-01 10:30','2026-06-01 14:00',110000,30000),
(2,2,3,'2026-06-01 07:30','2026-06-01 11:00',90000,28000),
(2,2,4,'2026-06-01 11:30','2026-06-01 15:00',100000,32000),
(3,3,2,'2026-06-02 07:00','2026-06-02 11:00',150000,42000),
(3,3,1,'2026-06-02 11:30','2026-06-02 15:00',130000,36000),
(1,2,4,'2026-06-02 07:00','2026-06-02 10:30',105000,31000),
(1,2,3,'2026-06-02 11:00','2026-06-02 14:00',85000,27000),
(2,1,1,'2026-06-03 07:00','2026-06-03 10:00',130000,33000),
(2,1,2,'2026-06-03 10:30','2026-06-03 14:00',115000,30000),
(3,3,3,'2026-06-03 07:30','2026-06-03 11:30',140000,40000),
(3,3,4,'2026-06-03 12:00','2026-06-03 16:00',135000,39000);
INSERT INTO pannes (tracteur_id, debut, fin, description) VALUES
(2,'2026-06-02 08:00','2026-06-02 18:00','Pneu crevé');
