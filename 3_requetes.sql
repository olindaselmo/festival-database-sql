----------------------------------------------
-- 3_requetes.sql  							--
----------------------------------------------

-- 1. Quel est le dernier billet valide correspondant à un bracelet donné ?
SELECT id_billet, date_debut
FROM BILLET
WHERE id_bracelet = 53144
ORDER BY date_debut DESC
LIMIT 1;

-- 2. Quels sont les concerts programmés sur une scène donnée ?
SELECT id_concert, nom_artiste, date_concert, heure_concert
FROM CONCERT
WHERE id_scene = 20
ORDER BY date_concert, heure_concert;

-- 3. Quels concerts a vus un spectateur donné ?
SELECT DISTINCT
    c.id_concert,
    c.nom_artiste,
    c.date_concert,
    c.heure_concert
FROM PASSAGE p
JOIN CONCERT c ON c.id_concert = p.id_concert
WHERE p.id_bracelet = 50345
ORDER BY c.date_concert, c.heure_concert;

-- 4. Quels concerts n’ont pas encore été vus par un spectateur ?
SELECT
    c.id_concert,
    c.nom_artiste,
    c.date_concert,
    c.heure_concert
FROM CONCERT c
WHERE c.id_concert NOT IN (
    SELECT p.id_concert
    FROM PASSAGE p
    WHERE p.id_bracelet = 50400
)
ORDER BY c.date_concert, c.heure_concert;

-- 5. Pour chaque type de billet, combien ont été vendus ?

SELECT
    tb.id_type_billet,
    tb.libelle_type_billet,
    COUNT(*) AS nb_billets
FROM BILLET b
JOIN TYPE_BILLET tb ON tb.id_type_billet = b.id_type_billet
GROUP BY tb.id_type_billet, tb.libelle_type_billet
ORDER BY nb_billets DESC;

-- 6. Combien de spectateurs sont entrés dans toutes les scènes du festival ?
SELECT COUNT(*) AS nb_spectateurs_toutes_scenes
FROM (
    SELECT p.id_bracelet
    FROM PASSAGE p
    JOIN CONCERT c ON c.id_concert = p.id_concert
    GROUP BY p.id_bracelet
    HAVING COUNT(DISTINCT c.id_scene) = (SELECT COUNT(*) FROM SCENE)
) AS sous;




-- 7. Quels bracelets ont été les plus réutilisés ?

SELECT
    id_bracelet,
    COUNT(*) AS nb_passages
FROM PASSAGE
GROUP BY id_bracelet
LIMIT 10;

--8. Quel est le nombre de passages enregistrés pour chaque scène ?
SELECT
    s.nom_scene,
    COUNT(p.id_passage) AS nb_passages
FROM SCENE s
LEFT JOIN CONCERT c ON c.id_scene = s.id_scene
LEFT JOIN PASSAGE p ON p.id_concert = c.id_concert
GROUP BY  s.nom_scene
ORDER BY nb_passages DESC;

-- 9. Quel est, chaque jour, le nombre de passages par scène ?
SELECT
    DATE(p.heure_passage) AS jour,
    s.nom_scene,
    COUNT(*) AS nb_passages
FROM PASSAGE p
JOIN CONCERT c ON c.id_concert = p.id_concert
JOIN SCENE s ON s.id_scene = c.id_scene
GROUP BY 
	DATE(p.heure_passage),
	s.nom_scene
ORDER BY jour;


-- 10. Quel est le concert le plus fréquenté ?
SELECT
    c.nom_artiste,
    COUNT( p.id_bracelet) AS nb_spectateurs
FROM CONCERT c
JOIN PASSAGE p ON p.id_concert = c.id_concert
GROUP BY  c.nom_artiste
ORDER BY nb_spectateurs DESC
limit 1;

-- 11. Quelle est la scène la moins fréquentée ?
SELECT
    s.nom_scene,
    COUNT(p.id_passage) AS nb_passages
FROM SCENE s
LEFT JOIN CONCERT c ON c.id_scene = s.id_scene
LEFT JOIN PASSAGE p ON p.id_concert = c.id_concert
GROUP BY s.id_scene, s.nom_scene
ORDER BY nb_passages ASC
LIMIT 1;

-- 12. Quel billet a servi le plus de fois en une journée ?

SELECT
    b.id_billet,
    DATE(p.heure_passage) AS jour,
    COUNT(*) AS nb_passages
FROM PASSAGE p
JOIN BILLET b ON b.id_bracelet = p.id_bracelet
GROUP BY b.id_billet, jour
ORDER BY nb_passages DESC
LIMIT 1;

-- 13. Quel est le chiffre d’affaires total du festival ?
SELECT SUM(tb.prix) AS chiffre_affaires_total
FROM BILLET b
JOIN TYPE_BILLET tb ON tb.id_type_billet = b.id_type_billet;

--14. Quel est le chiffre d’affaires ventilé par mois (selon la date de début des billets) ?
SELECT
    DATE_TRUNC('month', b.date_debut) AS mois,
    SUM(tb.prix) AS chiffre_affaires
FROM BILLET b
JOIN TYPE_BILLET tb ON tb.id_type_billet = b.id_type_billet
WHERE b.date_debut IS NOT NULL
GROUP BY mois
ORDER BY mois;



