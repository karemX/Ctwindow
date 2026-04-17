-- =====================================================
--  Contraintes Integrites et Triggers 3 TD + TP 
-- =====================================================
-- =====================================================
-- BOUAKKA ABDELKARIM
-- Radja Mechattah 
-- =====================================================
-- EXERCICE 1 :
-- -----------------------------------------------------
-- Question 1
-- -----------------------------------------------------

DROP TABLE IF EXISTS Piece CASCADE;
DROP TABLE IF EXISTS Appartement CASCADE;
DROP TABLE IF EXISTS Immeuble CASCADE;

CREATE TABLE Immeuble (
    id INT,
    adress VARCHAR(7) NOT NULL,
    parkingPrivatif INT NOT NULL,
    
    CONSTRAINT pk_immeuble PRIMARY KEY (id),
    CONSTRAINT ck_immeuble_parking CHECK (parkingPrivatif IN (0,1))
);
-- Explication:
-- On utilise des contraintes avec noms explicites,
-- comme dans le cours.
-- parkingPrivatif vaut 0 ou 1 seulement.

CREATE TABLE Appartement (
    immeuble INT,
    num INT,
    description TEXT,
    superficie NUMERIC(10,2),
    placeParking INT,
    prixParking NUMERIC(10,2),

    CONSTRAINT pk_appartement PRIMARY KEY (immeuble, num),
    CONSTRAINT ck_appartement_place CHECK (placeParking IN (0,1)),
    CONSTRAINT fk_appartement_immeuble
        FOREIGN KEY (immeuble)
        REFERENCES Immeuble(id)
);
-- Explication:
-- La cle primaire est (immeuble, num).
-- Chaque appartement appartient a un immeuble existant.

CREATE TABLE Piece (
    immeuble INT,
    appartement INT,
    num INT,
    superficie NUMERIC(10,2),
    fonction VARCHAR(30),

    CONSTRAINT pk_piece PRIMARY KEY (immeuble, appartement, num),
    CONSTRAINT ck_piece_superficie CHECK (superficie >= 0),
    CONSTRAINT fk_piece_appartement
        FOREIGN KEY (immeuble, appartement)
        REFERENCES Appartement(immeuble, num)
);
-- Explication :
-- Une piece appartient a un appartement precis.
-- La superficie d une piece ne doit pas etre negative.


-- -----------------------------------------------------
-- Question 2
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION verifier_parking_appartement()
RETURNS TRIGGER AS
$$
BEGIN
    IF NEW.placeParking = 0 THEN
        NEW.prixParking := NULL;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication  :
-- Si l appartement n a pas de place de parking,
-- alors son prixParking doit etre NULL.

CREATE TRIGGER trigger_verifier_parking_appartement
BEFORE INSERT OR UPDATE ON Appartement
FOR EACH ROW
EXECUTE FUNCTION verifier_parking_appartement();
-- Explication :
-- Le trigger s execute avant INSERT ou UPDATE
-- pour corriger la valeur avant l enregistrement.


-- -----------------------------------------------------
-- Question 3
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION mettre_a_jour_superficie_insert()
RETURNS TRIGGER AS
$$
BEGIN
    UPDATE Appartement
    SET superficie = (
        SELECT COALESCE(SUM(superficie), 0)
        FROM Piece
        WHERE immeuble = NEW.immeuble
          AND appartement = NEW.appartement
    )
    WHERE immeuble = NEW.immeuble
      AND num = NEW.appartement;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication :
-- Apres insertion d une piece,
-- on recalcule la somme des superficies
-- de toutes les pieces de l appartement.

CREATE TRIGGER trigger_maj_superficie_insert
AFTER INSERT ON Piece
FOR EACH ROW
EXECUTE FUNCTION mettre_a_jour_superficie_insert();
-- Explication :
-- Ce trigger met a jour automatiquement
-- la superficie totale de l appartement.


-- -----------------------------------------------------
-- Question 4
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION verifier_appartement()
RETURNS TRIGGER AS
$$
DECLARE
    v_parking_immeuble INT;
BEGIN
    SELECT parkingPrivatif
    INTO v_parking_immeuble
    FROM Immeuble
    WHERE id = NEW.immeuble;

    IF v_parking_immeuble IS NULL THEN
        RAISE EXCEPTION 'Immeuble inexistant';
    END IF;

    IF NEW.placeParking = 1 AND v_parking_immeuble = 0 THEN
        RAISE EXCEPTION
        'Un appartement ne peut pas avoir une place de parking si l immeuble n a pas de parking privatif';
    END IF;

    IF NEW.placeParking = 0 THEN
        NEW.prixParking := NULL;
    END IF;

    IF TG_OP = 'INSERT' THEN
        NEW.superficie := 0;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NEW.superficie <> OLD.superficie THEN
            RAISE EXCEPTION
            'La superficie ne peut pas etre modifiee manuellement';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication :
-- On utilise DECLARE et SELECT ... INTO,
-- exactement comme dans le cours.
-- On verifie les regles metier avant l insertion
-- ou la modification.

DROP TRIGGER IF EXISTS trigger_verifier_parking_appartement ON Appartement;

CREATE TRIGGER trigger_verifier_appartement
BEFORE INSERT OR UPDATE ON Appartement
FOR EACH ROW
EXECUTE FUNCTION verifier_appartement();
-- Explication :
-- Ce nouveau trigger remplace l ancien
-- et applique toutes les regles de la question 4.


-- -----------------------------------------------------
-- Question 5
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION mettre_a_jour_superficie_update()
RETURNS TRIGGER AS
$$
BEGIN
    UPDATE Appartement
    SET superficie = (
        SELECT COALESCE(SUM(superficie), 0)
        FROM Piece
        WHERE immeuble = NEW.immeuble
          AND appartement = NEW.appartement
    )
    WHERE immeuble = NEW.immeuble
      AND num = NEW.appartement;

    IF OLD.immeuble <> NEW.immeuble OR OLD.appartement <> NEW.appartement THEN
        UPDATE Appartement
        SET superficie = (
            SELECT COALESCE(SUM(superficie), 0)
            FROM Piece
            WHERE immeuble = OLD.immeuble
              AND appartement = OLD.appartement
        )
        WHERE immeuble = OLD.immeuble
          AND num = OLD.appartement;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication :
-- Si on modifie une piece,
-- on recalcule la superficie du nouvel appartement.
-- Si la piece a change d appartement,
-- on recalcule aussi l ancien appartement.

CREATE TRIGGER trigger_maj_superficie_update
AFTER UPDATE ON Piece
FOR EACH ROW
EXECUTE FUNCTION mettre_a_jour_superficie_update();
-- Explication  :
-- Ce trigger est lance apres UPDATE sur Piece.

CREATE OR REPLACE FUNCTION mettre_a_jour_superficie_delete()
RETURNS TRIGGER AS
$$
BEGIN
    UPDATE Appartement
    SET superficie = (
        SELECT COALESCE(SUM(superficie), 0)
        FROM Piece
        WHERE immeuble = OLD.immeuble
          AND appartement = OLD.appartement
    )
    WHERE immeuble = OLD.immeuble
      AND num = OLD.appartement;

    RETURN OLD;
END;
$$ LANGUAGE plpgsql;
-- Explication :
-- Si on supprime une piece,
-- on recalcule la superficie de l appartement restant.

CREATE TRIGGER trigger_maj_superficie_delete
AFTER DELETE ON Piece
FOR EACH ROW
EXECUTE FUNCTION mettre_a_jour_superficie_delete();
-- Explication simple :
-- Ce trigger est lance apres DELETE sur Piece.



-- =====================================================
-- EXERCICE 2 :
-- =====================================================

-- -----------------------------------------------------
-- Question 1
-- -----------------------------------------------------

DROP VIEW IF EXISTS vue_eleves_instruments CASCADE;
DROP TABLE IF EXISTS Eleve CASCADE;
DROP TABLE IF EXISTS Instruments CASCADE;

CREATE TABLE Instruments (
    id SERIAL,
    nom VARCHAR(100) NOT NULL,
    famille VARCHAR(100) NOT NULL,

    CONSTRAINT pk_instruments PRIMARY KEY (id),
    CONSTRAINT uq_instruments_nom UNIQUE (nom)
);
-- Explication :
-- id est la cle primaire.
-- nom est unique : un instrument ne doit pas etre repete.

CREATE TABLE Eleve (
    id SERIAL,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    date_debut DATE NOT NULL,
    instrument_id INT NOT NULL,

    CONSTRAINT pk_eleve PRIMARY KEY (id),
    CONSTRAINT fk_eleve_instrument
        FOREIGN KEY (instrument_id)
        REFERENCES Instruments(id)
);
-- Explication simple :
-- Chaque eleve est relie a un instrument existant.


-- -----------------------------------------------------
-- Question2
-- -----------------------------------------------------

INSERT INTO Instruments (nom, famille) VALUES
('Piano', 'Cordes frappees'),
('Violon', 'Cordes frottees'),
('Guitare', 'Cordes pincees'),
('Flute', 'Bois');
-- Explication :
-- On ajoute les instruments de base.

INSERT INTO Eleve (nom, prenom, instrument_id, date_debut) VALUES
('Ali', 'Bensalem', 1, '2023-09-01'),
('Omar', 'Farhat', 2, '2023-09-15'),
('Moussa', 'Benoumier', 3, '2024-01-10');
-- Explication  :
-- On ajoute les eleves donnes dans le sujet.


-- -----------------------------------------------------
-- Question 3
-- -----------------------------------------------------

CREATE OR REPLACE VIEW vue_eleves_instruments AS
SELECT
    e.id AS id_eleve,
    e.prenom AS prenom_eleve,
    e.nom AS nom_eleve,
    e.date_debut,
    i.id AS id_instrument,
    i.nom AS nom_instrument,
    i.famille AS famille_instrument
FROM Eleve e
JOIN Instruments i
    ON e.instrument_id = i.id;
-- Explication  :
-- La vue rassemble les informations de l eleve
-- et celles de son instrument dans une seule requete.


-- -----------------------------------------------------
-- Question 4
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION inserer_vue_eleves_instruments()
RETURNS TRIGGER AS
$$
DECLARE
    v_instrument_id INT;
BEGIN
    RAISE NOTICE 'TG_NAME = %', TG_NAME;
    RAISE NOTICE 'TG_OP = %', TG_OP;
    RAISE NOTICE 'TG_WHEN = %', TG_WHEN;

    IF NEW.prenom_eleve IS NULL OR TRIM(NEW.prenom_eleve) = '' THEN
        RAISE EXCEPTION 'Le prenom ne doit pas etre vide';
    END IF;

    IF NEW.nom_eleve IS NULL OR TRIM(NEW.nom_eleve) = '' THEN
        RAISE EXCEPTION 'Le nom ne doit pas etre vide';
    END IF;

    IF NEW.date_debut > CURRENT_DATE THEN
        RAISE EXCEPTION 'La date_debut ne doit pas etre dans le futur';
    END IF;

    SELECT id
    INTO v_instrument_id
    FROM Instruments
    WHERE nom = NEW.nom_instrument;

    IF v_instrument_id IS NULL THEN
        INSERT INTO Instruments (nom, famille)
        VALUES (
            NEW.nom_instrument,
            COALESCE(NEW.famille_instrument, 'Famille non precisee')
        )
        RETURNING id INTO v_instrument_id;
    END IF;

    INSERT INTO Eleve (nom, prenom, date_debut, instrument_id)
    VALUES (
        NEW.nom_eleve,
        NEW.prenom_eleve,
        NEW.date_debut,
        v_instrument_id
    );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication :
-- La fonction suit la syntaxe du cours :
-- DECLARE, SELECT INTO, RAISE NOTICE, RAISE EXCEPTION.
-- Elle cree l instrument s il n existe pas,
-- puis insere l eleve.


-- -----------------------------------------------------
-- Question 5
-- -----------------------------------------------------

CREATE TRIGGER trigger_insert_vue_eleves_instruments
INSTEAD OF INSERT ON vue_eleves_instruments
FOR EACH ROW
EXECUTE FUNCTION inserer_vue_eleves_instruments();
-- Explication  :
-- Le trigger intercepte l insertion sur la vue
-- et execute la fonction definie avant.


-- -----------------------------------------------------
-- Question 6
-- -----------------------------------------------------

INSERT INTO vue_eleves_instruments
(id_eleve, prenom_eleve, nom_eleve, date_debut, id_instrument, nom_instrument, famille_instrument)
VALUES
(NULL, 'Karim', 'Bouakkaz', '2026-01-18', NULL, 'Piano', 'Cordes frappees');
-- Explication  :
-- Piano existe deja.
-- On ajoute seulement l eleve.

INSERT INTO vue_eleves_instruments
(id_eleve, prenom_eleve, nom_eleve, date_debut, id_instrument, nom_instrument, famille_instrument)
VALUES
(NULL, 'radja', 'Mechattah', '2024-03-01', NULL, 'Saxophone', 'Vent');
-- Explication  :
-- Saxophone n existe pas.
-- La fonction le cree puis ajoute l eleve.

SELECT * FROM Instruments;
SELECT * FROM Eleve;
SELECT * FROM vue_eleves_instruments;
-- Explication  :
-- Ces requetes servent a verifier le resultat final.


-- -----------------------------------------------------
-- Question 7
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION modifier_vue_eleves_instruments()
RETURNS TRIGGER AS
$$
DECLARE
    v_instrument_id INT;
BEGIN
    IF NEW.prenom_eleve IS NULL OR TRIM(NEW.prenom_eleve) = '' THEN
        RAISE EXCEPTION 'Le prenom ne doit pas etre vide';
    END IF;

    IF NEW.nom_eleve IS NULL OR TRIM(NEW.nom_eleve) = '' THEN
        RAISE EXCEPTION 'Le nom ne doit pas etre vide';
    END IF;

    IF NEW.date_debut > CURRENT_DATE THEN
        RAISE EXCEPTION 'La date_debut ne doit pas etre dans le futur';
    END IF;

    SELECT id
    INTO v_instrument_id
    FROM Instruments
    WHERE nom = NEW.nom_instrument;

    IF v_instrument_id IS NULL THEN
        INSERT INTO Instruments (nom, famille)
        VALUES (
            NEW.nom_instrument,
            COALESCE(NEW.famille_instrument, 'Famille non precisee')
        )
        RETURNING id INTO v_instrument_id;
    END IF;

    UPDATE Eleve
    SET nom = NEW.nom_eleve,
        prenom = NEW.prenom_eleve,
        date_debut = NEW.date_debut,
        instrument_id = v_instrument_id
    WHERE id = OLD.id_eleve;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Explication  :
-- Cette fonction permet de modifier un eleve
-- directement depuis la vue.

CREATE TRIGGER trigger_update_vue_eleves_instruments
INSTEAD OF UPDATE ON vue_eleves_instruments
FOR EACH ROW
EXECUTE FUNCTION modifier_vue_eleves_instruments();
-- Explication  :
-- Ce trigger transforme UPDATE sur la vue
-- en UPDATE reel dans la table Eleve.



-- =====================================================
-- BONUS : 
-- =====================================================

CREATE OR REPLACE FUNCTION modifier_vue_eleves_instruments()
RETURNS TRIGGER AS
$$
DECLARE
    v_instrument_id INT;
BEGIN
    -- Verification du prenom
    IF NEW.prenom_eleve IS NULL OR TRIM(NEW.prenom_eleve) = '' THEN
        RAISE EXCEPTION 'Le prenom ne doit pas etre vide';
    END IF;

    -- Verification du nom
    IF NEW.nom_eleve IS NULL OR TRIM(NEW.nom_eleve) = '' THEN
        RAISE EXCEPTION 'Le nom ne doit pas etre vide';
    END IF;

    -- Verification de la date
    IF NEW.date_debut > CURRENT_DATE THEN
        RAISE EXCEPTION 'La date_debut ne doit pas etre dans le futur';
    END IF;

    -- Recherche de l instrument
    SELECT id
    INTO v_instrument_id
    FROM Instruments
    WHERE nom = NEW.nom_instrument;

    -- Si l instrument n existe pas, on le cree
    IF v_instrument_id IS NULL THEN
        INSERT INTO Instruments (nom, famille)
        VALUES (
            NEW.nom_instrument,
            COALESCE(NEW.famille_instrument, 'Famille non precisee')
        )
        RETURNING id INTO v_instrument_id;
    END IF;

    -- Mise a jour de l eleve
    UPDATE Eleve
    SET nom = NEW.nom_eleve,
        prenom = NEW.prenom_eleve,
        date_debut = NEW.date_debut,
        instrument_id = v_instrument_id
    WHERE id = OLD.id_eleve;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trigger_update_vue_eleves_instruments
INSTEAD OF UPDATE ON vue_eleves_instruments
FOR EACH ROW
EXECUTE FUNCTION modifier_vue_eleves_instruments();
-- Explication :
-- Ce trigger intercepte la commande UPDATE sur la vue
-- et appelle la fonction qui fait la vraie mise a jour.

