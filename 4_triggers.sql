----------------------------------------------
-- 4_triggers.sql							--
----------------------------------------------

------------------------------------------------------------
-- TRIGGER 1 : Vérification des billets (BILLET)		  --
------------------------------------------------------------

CREATE OR REPLACE FUNCTION verif_billet_bracelet()
RETURNS TRIGGER AS $$
DECLARE
    new_debut DATE;
    new_fin   DATE;
BEGIN

    -- (2) Empêcher attribution d’un billet tant que
    --     un ancien billet du bracelet n'a pas été activé

    IF EXISTS (
        SELECT 1
        FROM BILLET b
        WHERE b.id_bracelet = NEW.id_bracelet
          AND b.id_billet <> NEW.id_billet
          AND b.date_debut IS NULL
    ) THEN
        RAISE EXCEPTION 
            'Ce bracelet a encore un billet non activé (date_debut NULL).';
    END IF;


    -- (1) Empeche 2 billets qui se chevauchent

    IF NEW.date_debut IS NOT NULL THEN
        
        -- Calcul de la période de validité du nouveau billet
        SELECT NEW.date_debut,
               NEW.date_debut + (tb_new.duree_validite || ' days')::interval
        INTO new_debut, new_fin
        FROM TYPE_BILLET tb_new
        WHERE tb_new.id_type_billet = NEW.id_type_billet;

        -- Vérifier 
        IF EXISTS (
            SELECT 1
            FROM BILLET b
            JOIN TYPE_BILLET tb ON tb.id_type_billet = b.id_type_billet
            WHERE b.id_bracelet = NEW.id_bracelet
              AND b.id_billet <> NEW.id_billet
              AND b.date_debut IS NOT NULL
              AND (b.date_debut,
                   b.date_debut + (tb.duree_validite || ' days')::interval)
                     OVERLAPS (new_debut, new_fin)
        ) THEN
            RAISE EXCEPTION 
                'Ce bracelet possède déjà un billet valide sur cette periode.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_verif_billet_bracelet
BEFORE INSERT OR UPDATE ON BILLET
FOR EACH ROW
EXECUTE FUNCTION verif_billet_bracelet();




------------------------------------------------------------
-- TRIGGER 2 : Vérification des passages (PASSAGE)
------------------------------------------------------------

CREATE OR REPLACE FUNCTION verif_passage()
RETURNS TRIGGER AS $$
DECLARE
    nb_valid_billets INTEGER;
    cap_max          INTEGER;
    nb_deja_entres   INTEGER;
    new_scene        INTEGER;
    last_pass_time   TIMESTAMP;
    last_scene       INTEGER;
BEGIN

    -- (3) Vérifier billet valide au moment du passage

    SELECT COUNT(*)
    INTO nb_valid_billets
    FROM BILLET b
    JOIN TYPE_BILLET tb ON tb.id_type_billet = b.id_type_billet
    WHERE b.id_bracelet = NEW.id_bracelet
      AND b.date_debut IS NOT NULL
      AND NEW.heure_passage::date BETWEEN b.date_debut
                                     AND b.date_debut + tb.duree_validite - 1
      AND NEW.heure_passage::time BETWEEN tb.heure_debut AND tb.heure_fin;

    IF nb_valid_billets = 0 THEN
        RAISE EXCEPTION 
            'Pas de billet valide pour ce bracelet au moment du passage.';
    END IF;


    -- (4) Vérifier capacité de la scène

    SELECT c.id_scene, s.capacite
    INTO new_scene, cap_max
    FROM CONCERT c
    JOIN SCENE s ON s.id_scene = c.id_scene
    WHERE c.id_concert = NEW.id_concert;

    SELECT COUNT(*)
    INTO nb_deja_entres
    FROM PASSAGE p
    WHERE p.id_concert = NEW.id_concert;

    IF nb_deja_entres >= cap_max THEN
        RAISE EXCEPTION 
            'Capacité de la scène atteinte pour ce concert.';
    END IF;



    -- (5) Détection de fraude :
    --     2 passages successifs du même bracelet dans la même scène
	
    SELECT p.heure_passage, c.id_scene
    INTO last_pass_time, last_scene
    FROM PASSAGE p
    JOIN CONCERT c ON c.id_concert = p.id_concert
    WHERE p.id_bracelet = NEW.id_bracelet
    ORDER BY p.heure_passage DESC
    LIMIT 1;

    IF last_pass_time IS NOT NULL
       AND last_scene = new_scene
       AND NEW.heure_passage <= last_pass_time THEN
        RAISE EXCEPTION 
            'Deux passages consécutifs dans la même scène (fraude potentielle).';
    END IF;


    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_verif_passage
BEFORE INSERT ON PASSAGE
FOR EACH ROW
EXECUTE FUNCTION verif_passage();



------------------------------------------------------------
-- ACTIONS AUTOMATIQUES 								  --
-- TRIGGER 3 : Initialisation automatique de date_debut   --
------------------------------------------------------------

CREATE OR REPLACE FUNCTION init_date_debut_billet()
RETURNS TRIGGER AS $$
DECLARE
    billet_id INTEGER;
BEGIN

    -- Chercher un billet non activé (date_debut NULL)
    SELECT id_billet
    INTO billet_id
    FROM BILLET
    WHERE id_bracelet = NEW.id_bracelet
      AND date_debut IS NULL
    ORDER BY id_billet
    LIMIT 1;

    -- Si on le trouve, on active le billet
    IF billet_id IS NOT NULL THEN
        UPDATE BILLET
        SET date_debut = NEW.heure_passage::date
        WHERE id_billet = billet_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_init_date_debut_billet
BEFORE INSERT ON PASSAGE
FOR EACH ROW
EXECUTE FUNCTION init_date_debut_billet();



------------------------------------------------------------
-- TESTS DES TRIGGERS
------------------------------------------------------------

------------------------------------------------------------
-- TESTS DES 5 RÈGLES DE GESTION  ( pas demander mais on a tester pour etre sur de nos codes )
-- À lancer APRÈS 1_tables.sql, 2_alimentation.sql et création des triggers
-- et requetes sql pour eviter les confusions (car on ajoute des valeurs a la base de donnees)
------------------------------------------------------------


-- type de billet de test 

INSERT INTO TYPE_BILLET (
    id_type_billet, libelle_type_billet, prix,
    duree_validite, condition_access, heure_debut, heure_fin
) VALUES (
    9000, 'TestTrigger', 10,
    10, NULL, '00:00:00', '23:59:59'
)
ON CONFLICT (id_type_billet) DO NOTHING;




-- test (1) 
------------------------------------------------------------
-- Bracelet de test
INSERT INTO BRACELET(id_bracelet)
VALUES (9100)
ON CONFLICT (id_bracelet) DO NOTHING;

-- Billet 1 : valable à partir du 1er juin
INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9100, 9000, 9100, '2025-06-01');

-- Billet 2 : période qui CHEVAUCHE (par ex. 3 juin)
-- PROVOQUE UNE ERREUR !! -> a tester la ligne mis en commentaire

--INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
--VALUES (9101, 9000, 9100, '2025-06-05');

-- Billet 3 : période qui NE CHEVAUCHE PAS (par ex. 20 juin)
-- OK
INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9102, 9000, 9100, '2025-06-20');
------------------------------------------------------------



-- test (2) 
------------------------------------------------------------

-- Bracelet de test
INSERT INTO BRACELET(id_bracelet)
VALUES (9200)
ON CONFLICT (id_bracelet) DO NOTHING;

-- Billet 1 : non activé (date_debut NULL)
INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9200, 9000, 9200, NULL);

-- Billet 2 : on essaie d'en ajouter un autre
-- PROVOQUE UNE ERREUR

--INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
-- VALUES (9201, 9000, 9200, '2025-06-10');
------------------------------------------------------------



-- test (3) 
------------------------------------------------------------

-- Scène et concert de test
INSERT INTO SCENE(id_scene, nom_scene, capacite)
VALUES (9300, 'SceneBilletValide', 100)
ON CONFLICT (id_scene) DO NOTHING;

INSERT INTO CONCERT(id_concert, id_scene, nom_artiste, genre, date_concert, heure_concert)
VALUES (9300, 9300, 'ArtisteBillet', 'Test', '2025-07-01', '20:00:00')
ON CONFLICT (id_concert) DO NOTHING;

-- Bracelet sans billet valide
INSERT INTO BRACELET(id_bracelet)
VALUES (9300)
ON CONFLICT (id_bracelet) DO NOTHING;

-- Passage sans billet valide
-- PROVOQUE UNE ERREUR

--INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
--VALUES (9300, 9300, '2025-07-01 20:05:00');

--  on lui met un billet valide
INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9300, 9000, 9300, '2025-07-01')
ON CONFLICT (id_billet) DO NOTHING;

-- Passage avec billet valide
-- OK 
INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
VALUES (9300, 9300, '2025-07-01 20:10:00');
------------------------------------------------------------



-- test (4) 
------------------------------------------------------------


INSERT INTO SCENE(id_scene, nom_scene, capacite)
VALUES (9400, 'SceneCapacite1', 1)
ON CONFLICT (id_scene) DO NOTHING;

INSERT INTO CONCERT(id_concert, id_scene, nom_artiste, genre, date_concert, heure_concert)
VALUES (9400, 9400, 'ArtisteCapacite', 'Test', '2025-08-01', '21:00:00')
ON CONFLICT (id_concert) DO NOTHING;

-- Bracelet A avec billet valide
INSERT INTO BRACELET(id_bracelet)
VALUES (9401)
ON CONFLICT (id_bracelet) DO NOTHING;

INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9401, 9000, 9401, '2025-08-01')
ON CONFLICT (id_billet) DO NOTHING;

-- Bracelet B avec billet valide
INSERT INTO BRACELET(id_bracelet)
VALUES (9402)
ON CONFLICT (id_bracelet) DO NOTHING;

INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9402, 9000, 9402, '2025-08-01')
ON CONFLICT (id_billet) DO NOTHING;

-- Premier passage -> OK
INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
VALUES (9401, 9400, '2025-08-01 21:05:00');

-- Deuxième passage -> PROVOQUE UNE ERREUR

-- INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
-- VALUES (9402, 9400, '2025-08-01 21:10:00');
------------------------------------------------------------



-- test (5) 
------------------------------------------------------------


INSERT INTO SCENE(id_scene, nom_scene, capacite)
VALUES (9500, 'SceneFraude', 100)
ON CONFLICT (id_scene) DO NOTHING;

INSERT INTO CONCERT(id_concert, id_scene, nom_artiste, genre, date_concert, heure_concert)
VALUES (9500, 9500, 'ArtisteFraude', 'Test', '2025-09-01', '19:00:00')
ON CONFLICT (id_concert) DO NOTHING;

-- Bracelet avec billet valide 
INSERT INTO BRACELET(id_bracelet)
VALUES (9500)
ON CONFLICT (id_bracelet) DO NOTHING;

INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (9500, 9000, 9500, '2025-09-01')
ON CONFLICT (id_billet) DO NOTHING;

-- Premier passage -> OK
INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
VALUES (9500, 9500, '2025-09-01 19:05:00');

-- Deuxième passage consécutif dans la même scène 
--PROVOQUE UNE ERREUR

-- INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
-- VALUES (9500, 9500, '2025-09-01 19:04:00');
------------------------------------------------------------





------------------------------------------------------------
-- TEST TRIGGER 3 : Initialisation automatique de date_debut
------------------------------------------------------------



--  Type de billet de test 
INSERT INTO TYPE_BILLET (
    id_type_billet, libelle_type_billet, prix,
    duree_validite, condition_access, heure_debut, heure_fin
) VALUES (
    7000, 'TestInitDate', 10,
    10, NULL, '00:00:00', '23:59:59'
);

-- Bracelet de test
INSERT INTO BRACELET(id_bracelet)
VALUES (7000);

-- Billet pour ce bracelet, NON activé (date_debut = NULL)
INSERT INTO BILLET(id_billet, id_type_billet, id_bracelet, date_debut)
VALUES (7000, 7000, 7000, NULL);

-- on verifie que date_debut est NULL
SELECT 'AVANT PASSAGE' AS etape, *
FROM BILLET
WHERE id_billet = 7000;


--  Scène + concert de test
INSERT INTO SCENE(id_scene, nom_scene, capacite)
VALUES (7000, 'SceneInitDate', 100)
ON CONFLICT (id_scene) DO NOTHING;

INSERT INTO CONCERT(id_concert, id_scene, nom_artiste, genre, date_concert, heure_concert)
VALUES (7000, 7000, 'ArtisteInit', 'Test', '2025-10-01', '18:00:00')
ON CONFLICT (id_concert) DO NOTHING;

--  PREMIER passage : le trigger fixe la date_debut = 2025-10-01 
INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
VALUES (7000, 7000, '2025-10-01 17:30:00');

--on verifie apres le 1er passage : date_debut n'est plus NULL
SELECT 'APRES 1er PASSAGE' AS etape, *
FROM BILLET
WHERE id_billet = 7000;


-- deuxieme passage un autre jour : date_debut Ne change APS
INSERT INTO PASSAGE(id_bracelet, id_concert, heure_passage)
VALUES (7000, 7000, '2025-10-03 19:00:00');

-- on verifie bien que date_debut est toujours 2025-10-01 -> OK 
SELECT 'APRES 2e PASSAGE' AS etape, *
FROM BILLET
WHERE id_billet = 7000;


