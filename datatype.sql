-- =========================================================
-- TP datatype
-- NOM : Abdelkarim bouakkaz
-- =========================================================

-- =========================================================
-- 1. Afficher les tablespaces existants
-- =========================================================
\db;

SELECT spcname FROM pg_tablespace;


-- =========================================================
-- 2. Créer un tablespace TABSPC
-- =========================================================
CREATE TABLESPACE tabspc
LOCATION 'D:/CHALAMA/tabspc';


-- =========================================================
-- 3. Créer la base de données DBTP sur le tablespace TABSPC
-- =========================================================
CREATE DATABASE dbtp
TABLESPACE tabspc;


-- =========================================================
-- 4. Se connecter à la base de données DBTP
-- =========================================================
\c dbtp


-- =========================================================
-- 5. Créer le schéma SCHM
-- =========================================================
CREATE SCHEMA schm;


-- =========================================================
-- 6. Créer la table UTILISATEURS avec des champs JSON
-- =========================================================
CREATE TABLE schm.utilisateurs (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(50),
    prenom VARCHAR(50),
    age INT,
    email VARCHAR(100),
    specialite VARCHAR(50),
    date_inscription DATE,
    moyenne DECIMAL(4,2),
    contact_urgence JSON,
    notes JSON,
    adresse JSON
);


-- =========================================================
-- 7. Afficher toutes les tables de tous les schémas
-- =========================================================
\dt *.*


-- =========================================================
-- 8. Afficher la structure de la table utilisateurs
-- =========================================================
\d schm.utilisateurs


-- =========================================================
-- 9. Lister les tables utilisateur (hors catalogues système)
-- =========================================================
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema', 'pg_catalog');


-- =========================================================
-- 10. Créer une table temporaire JSON_TEMP (conforme au TP)
-- =========================================================
DROP TABLE IF EXISTS json_temp;

CREATE TEMP TABLE json_temp (
    data JSON
);


-- =========================================================
-- 11. Importer le fichier STUDENT.json dans JSON_TEMP (pg_read_file)
--     (conforme au TP: on stocke tout le JSON dans data)
-- =========================================================
INSERT INTO json_temp(data)
SELECT pg_read_file('C:/data/STUDENT.json')::json;


-- =========================================================
-- 12. Afficher le nom et le prénom depuis le JSON (via json_array_elements)
-- =========================================================
SELECT
    e->>'nom' AS nom,
    e->>'prenom' AS prenom
FROM json_temp,
     json_array_elements(data) AS e;


-- =========================================================
-- 13. Extraire la ville, téléphone d’urgence et note informatique
-- =========================================================
SELECT
    e->>'nom' AS nom,
    e->>'prenom' AS prenom,
    e->'adresse'->>'ville' AS ville,
    e->'contactUrgence'->>'telephone' AS telephone_urgence,
    (e->'notes'->>'informatique')::numeric AS note_informatique
FROM json_temp,
     json_array_elements(data) AS e;


-- =========================================================
-- 14. Insérer les données JSON dans la table utilisateurs (conserver JSON)
-- =========================================================
INSERT INTO schm.utilisateurs (
    nom, prenom, age, email, specialite,
    date_inscription, moyenne,
    contact_urgence, notes, adresse
)
SELECT
    e->>'nom',
    e->>'prenom',
    (e->>'age')::int,
    e->>'email',
    e->>'specialite',
    (e->>'dateInscription')::date,
    (e->>'moyenne')::numeric,
    e->'contactUrgence',
    e->'notes',
    e->'adresse'
FROM json_temp,
     json_array_elements(data) AS e;


-- =========================================================
-- (ENUM) Créer et utiliser des types ENUM (conforme au TP)
-- =========================================================
DROP TYPE IF EXISTS relation_enum;

CREATE TYPE relation_enum AS ENUM ('Père','Mère','Frère','Sœur','Dame');

SELECT
    nom, prenom,
    (contact_urgence->>'relation')::relation_enum AS relation_urgence
FROM schm.utilisateurs;


-- =========================================================
-- 15. Extraire ville, rue et code postal depuis l’adresse
-- =========================================================
SELECT
    nom,
    prenom,
    adresse->>'ville' AS ville,
    adresse->>'rue' AS rue,
    adresse->>'codePostal' AS code_postal
FROM schm.utilisateurs;


-- =========================================================
-- 16. Étudiants ayant une note > 16 en informatique
-- =========================================================
SELECT nom, prenom
FROM schm.utilisateurs
WHERE (notes->>'informatique')::numeric > 16;


-- =========================================================
-- 17. Étudiants dont le contact d’urgence est la mère
--     (Correction: valeur dans le JSON = 'Mère')
-- =========================================================
SELECT nom, prenom
FROM schm.utilisateurs
WHERE contact_urgence->>'relation' = 'Mère';


-- =========================================================
-- 18. Étudiants habitant à Paris
-- =========================================================
SELECT nom, prenom
FROM schm.utilisateurs
WHERE adresse->>'ville' = 'Paris';


-- =========================================================
-- 19. Moyenne des notes (math, physique, informatique)
-- =========================================================
SELECT
    nom,
    prenom,
    (
        (notes->>'mathématiques')::numeric +
        (notes->>'physique')::numeric +
        (notes->>'informatique')::numeric
    ) / 3 AS moyenne_modules
FROM schm.utilisateurs;


-- =========================================================
-- 20. Nombre d’étudiants et moyenne d’âge par ville
-- =========================================================
SELECT
    adresse->>'ville' AS ville,
    COUNT(*) AS nombre_etudiants,
    AVG(age) AS moyenne_age
FROM schm.utilisateurs
GROUP BY adresse->>'ville';


-- =========================================================
-- 21. Mettre à jour la note de mathématiques de Dupont Jean
-- =========================================================
UPDATE schm.utilisateurs
SET notes = jsonb_set(notes::jsonb, '{mathématiques}', '18'::jsonb)
WHERE nom = 'Dupont' AND prenom = 'Jean';


-- =========================================================
-- 22. Extraire le code postal avec un opérateur de chemin
--     (Correction: #>> يعمل على jsonb)
-- =========================================================
SELECT
    nom,
    prenom,
    (adresse::jsonb) #>> '{codePostal}' AS code_postal
FROM schm.utilisateurs;


-- =========================================================
-- 23. Étudiants par spécialité sous forme de tableau JSON
-- =========================================================
SELECT
    specialite,
    json_agg(
        json_build_object('nom', nom, 'prenom', prenom)
    ) AS etudiants
FROM schm.utilisateurs
GROUP BY specialite;


-- =========================================================
-- 24. Lister toutes les matières disponibles dans les notes
-- =========================================================
SELECT DISTINCT key AS matiere
FROM schm.utilisateurs,
     jsonb_each_text(notes::jsonb);


-- =========================================================
-- 25. Moyenne générale par ville
-- =========================================================
SELECT
    adresse->>'ville' AS ville,
    AVG(moyenne) AS moyenne_generale
FROM schm.utilisateurs
GROUP BY adresse->>'ville';


-- =========================================================
-- 26. Afficher chaque matière et note sur une ligne (objet JSON)
-- =========================================================
SELECT
    nom,
    prenom,
    key AS matiere,
    value AS note
FROM schm.utilisateurs,
     jsonb_each_text(notes::jsonb)
WHERE id = 1;


-- =========================================================
-- 27. Créer un objet JSON résumé pour chaque étudiant
-- =========================================================
SELECT json_build_object(
    'nom_complet', nom || ' ' || prenom,
    'email', email,
    'ville', adresse->>'ville'
) AS etudiant_resume
FROM schm.utilisateurs;


-- =========================================================
-- 28. Étudiants dont la rue contient le mot "Saint"
-- =========================================================
SELECT nom, prenom
FROM schm.utilisateurs
WHERE adresse->>'rue' ILIKE '%Saint%';