-- 1. Activité par jour, par tracteur et chauffeur
SELECT date(i.debut) AS jour, t.immatriculation AS tracteur, c.nom AS chauffeur,
       ROUND(SUM(p.surface_ha), 2) AS hectares,
       SUM(i.recette) AS recette, SUM(i.gasoil) AS gasoil,
       SUM(i.recette-i.gasoil) AS benefice
FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id
JOIN chauffeurs c ON c.id=i.chauffeur_id JOIN parcelles p ON p.id=i.parcelle_id
GROUP BY date(i.debut), t.id, c.id ORDER BY jour, tracteur;

-- 2. Bénéfice cumulé par tracteur
SELECT t.immatriculation, SUM(i.recette-i.gasoil) benefice
FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id
GROUP BY t.id ORDER BY benefice DESC;

-- 3. Bénéfice cumulé par jour
SELECT date(debut) jour, SUM(recette-gasoil) benefice
FROM interventions GROUP BY date(debut) ORDER BY jour;

-- 4. Tracteurs sans panne qui chevauche la journée demandée (:jour = YYYY-MM-DD)
SELECT t.* FROM tracteurs t WHERE NOT EXISTS (
 SELECT 1 FROM pannes p WHERE p.tracteur_id=t.id
 AND datetime(p.debut)<datetime(:jour || ' 23:59:59')
 AND datetime(p.fin)>=datetime(:jour || ' 00:00:00')
);

-- 5. Salaire: le taux le plus récent à la date de travail est appliqué.
WITH recettes AS (
 SELECT date(i.debut) jour,i.chauffeur_id,i.tracteur_id,SUM(i.recette) recette
 FROM interventions i GROUP BY date(i.debut),i.chauffeur_id,i.tracteur_id
)
SELECT r.jour,c.nom chauffeur,r.recette,t.recette_minimum,
 ROUND(r.recette * CASE WHEN r.recette>=t.recette_minimum THEN ts.taux_haut ELSE ts.taux_bas END,2) salaire
FROM recettes r JOIN chauffeurs c ON c.id=r.chauffeur_id JOIN tracteurs t ON t.id=r.tracteur_id
JOIN taux_salaire ts ON ts.date_effet=(SELECT MAX(date_effet) FROM taux_salaire WHERE date_effet<=r.jour)
ORDER BY r.jour,c.nom;

-- Bonus: interventions les plus rentables chaque jour (rang, ex aequo inclus)
WITH rentabilite AS (
 SELECT i.id,date(i.debut) jour,t.immatriculation tracteur,c.nom chauffeur,
        i.recette-i.gasoil benefice,
        RANK() OVER(PARTITION BY date(i.debut) ORDER BY i.recette-i.gasoil DESC) rang
 FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id JOIN chauffeurs c ON c.id=i.chauffeur_id
)
SELECT * FROM rentabilite WHERE rang=1 ORDER BY jour;

-- Bonus: jours de panne du mois, chevauchements bornés au mois, sur base 22 jours.
-- Le décompte calendaire convient aux exemples; pour une précision métier, exclure week-ends et fériés.
WITH RECURSIVE mois(mois, debut, fin) AS (
 SELECT strftime('%Y-%m','now'),date(strftime('%Y-%m-01','now')),date('now')
), jours(mois,jour,fin) AS (
 SELECT mois,debut,fin FROM mois UNION ALL SELECT mois,date(jour,'+1 day'),fin FROM jours WHERE jour<fin
)
SELECT t.immatriculation,jours.mois,
 ROUND(100.0*SUM(EXISTS(SELECT 1 FROM pannes p WHERE p.tracteur_id=t.id AND jours.jour>=date(p.debut) AND jours.jour<=date(p.fin)))/22,2) taux_panne_pct
FROM tracteurs t CROSS JOIN jours GROUP BY t.id,jours.mois;
