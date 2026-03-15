----------------------------------------------
-- 2_alimentation.sql  						--
-- Remplissage des tables normalisées		--
----------------------------------------------
--L’ordre d’insertion est très important : on respecte d'abord
--les dépendances (Type → Bracelet → Scène → Concert → Billet → Passage).



-- 1) TYPE_BILLET
-- On utilise DISTINCT pour éviter les doublons.
-- ON CONFLICT DO NOTHING évite les erreurs si la ligne existe déjà.

INSERT INTO TYPE_BILLET (
    id_type_billet,
    libelle_type_billet,
    prix,
    duree_validite,
    condition_access,
    heure_debut,
    heure_fin
)
SELECT DISTINCT
    id_type_billet,
    libelle_type_billet,
    prix,
    duree_validite,
    condition_access,
    heure_debut,
    heure_fin
FROM bd_festival
WHERE id_type_billet IS NOT NULL
ON CONFLICT DO NOTHING;



-- 2) BRACELET
--On récupère tous les bracelets uniques vus dans les données.

INSERT INTO BRACELET (id_bracelet)
SELECT DISTINCT id_bracelet
FROM bd_festival
WHERE id_bracelet IS NOT NULL
ON CONFLICT DO NOTHING;



-- 3) SCENE
--Chaque scène possède un nom et une capacité

INSERT INTO SCENE (
    id_scene,
    nom_scene,
    capacite
)
SELECT DISTINCT
    id_scene,
    nom_scene,
    capacite
FROM bd_festival
WHERE id_scene IS NOT NULL
ON CONFLICT DO NOTHING;



-- 4) CONCERT
-- On insère les concerts : ils nécessitent que les scènes existent déjà.
-- Chaque concert est identifié par un id_concert unique

INSERT INTO CONCERT (
    id_concert,
    id_scene,
    nom_artiste,
    genre,
    date_concert,
    heure_concert
)
SELECT DISTINCT
    id_concert,
    id_scene,
    nom_artiste,
    genre,
    date_concert,
    heure_concert
FROM bd_festival
WHERE id_concert IS NOT NULL
ON CONFLICT DO NOTHING;



-- 5) BILLET
--On insère les billets, associés à un type et un bracelet.
-- date_debut peut être NULL 
-- On ne met PAS ON CONFLICT ici, car les id_billet doivent être uniques
INSERT INTO BILLET (
    id_billet,
    id_type_billet,
    id_bracelet,
    date_debut
)
SELECT DISTINCT
    id_billet,
    id_type_billet,
    id_bracelet,
    date_debut
FROM bd_festival
WHERE id_billet IS NOT NULL
;



-- 6) PASSAGE
-- id_passage est SERIAL -> ne pas l'insérer -> postgreqsl génère automatiquement.
-- On insère les passages des spectateurs dans les scènes.
-- On n’insère que si toutes les infos sont présentes.

INSERT INTO PASSAGE (
    id_bracelet,
    id_concert,
    heure_passage
)
SELECT
    id_bracelet,
    id_concert,
    heure_passage
FROM bd_festival
WHERE id_bracelet IS NOT NULL
  AND id_concert IS NOT NULL
  AND heure_passage IS NOT NULL
;


