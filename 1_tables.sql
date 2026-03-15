----------------------------------------------
-- 1_tables.sql  							--
----------------------------------------------


-- On supprime toutes les tables si elles existent déjà.
DROP TABLE IF EXISTS passage, concert, billet, bracelet, scene, type_billet CASCADE;
-- TABLE TYPE_BILLET 
-- décrit tous les types de billets vendus
CREATE TABLE TYPE_BILLET (
    id_type_billet      INTEGER PRIMARY KEY,
    libelle_type_billet VARCHAR(30) NOT NULL UNIQUE, 
    prix                INTEGER NOT NULL,
    duree_validite      INTEGER NOT NULL,  -- durée en jours
    condition_access           VARCHAR(30),
    heure_debut         TIME NOT NULL,    
    heure_fin           TIME NOT NULL     
);

-- TABLE BRACELET 
-- chaque bracelet est lié à un spectateur et permet l'accès aux scènes.
CREATE TABLE BRACELET (
    id_bracelet INTEGER PRIMARY KEY
);

-- TABLE BILLET 
--Cette table associe un billet acheté à un bracelet.
CREATE TABLE BILLET (
    id_billet       INTEGER PRIMARY KEY,
    id_type_billet  INTEGER ,
    id_bracelet     INTEGER ,
    date_debut      DATE, -- premier jour de validité (peut être NULL au début)

	-- La colonne id_type_billet doit exister dans TYPE_BILLET
    CONSTRAINT fk_type_billet
        FOREIGN KEY (id_type_billet)
        REFERENCES TYPE_BILLET(id_type_billet),
		
	-- La colonne id_bracelet doit exister dans BRACELET
    CONSTRAINT fk_bracelet_billet
        FOREIGN KEY (id_bracelet)
        REFERENCES BRACELET(id_bracelet)
);

-- TABLE SCENE 
-- Liste des scènes du festival, avec leur capacité maximale.
CREATE TABLE SCENE (
    id_scene    INTEGER PRIMARY KEY,
    nom_scene   VARCHAR(30) ,
    capacite    INTEGER 
);

-- TABLE CONCERT 
-- Chaque concert est donné dans une scène, à une date et une heure précises.
CREATE TABLE CONCERT (
    id_concert     INTEGER PRIMARY KEY,
    id_scene       INTEGER NOT NULL REFERENCES scene(id_scene),
    nom_artiste    VARCHAR(30) NOT NULL,
    genre          VARCHAR(30) NOT NULL,
    date_concert   DATE NOT NULL,
    heure_concert  TIME NOT NULL
);

-- TABLE PASSAGE
-- id_passage est généré automatiquement (construction par nous)
CREATE TABLE PASSAGE (
    id_passage     SERIAL PRIMARY KEY,
    id_bracelet    INTEGER NOT NULL,
    id_concert     INTEGER NOT NULL,
    heure_passage  TIMESTAMP NOT NULL,  -- 'aa/mm/jj hh:mm:ss'
	
	 -- La colonne id_bracelet doit exister dans BRACELET
    CONSTRAINT fk_bracelet_passage
        FOREIGN KEY (id_bracelet)
        REFERENCES BRACELET(id_bracelet),
		
	-- La colonne id_concert doit exister dans CONCERT
    CONSTRAINT fk_concert_passage
        FOREIGN KEY (id_concert)
        REFERENCES CONCERT(id_concert)


);
