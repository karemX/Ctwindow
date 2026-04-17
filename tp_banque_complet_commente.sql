-- =========================================================
-- TP gestion Utilisateur
-- BOUAKKAZ ABDELKARIM 


-- =========================================================
-- =========================================================
-- 
-- =========================================================
-- =========================================================
-- 0) CRÉATION DE LA BASE ET CONNEXION
-- =========================================================

-- Création de la base de données.
-- À exécuter une seule fois depuis une session admin.
CREATE DATABASE banque;

-- Connexion à la base créée.
\c banque


-- =========================================================
-- 1) CRÉATION DU SCHÉMA ET DES TABLES MÉTIER
-- =========================================================

-- Création du schéma logique bank.
CREATE SCHEMA bank;

-- ---------------------------------------------------------
-- Table des agences
-- Chaque agence a un identifiant, un code unique, un nom et une wilaya.
-- ---------------------------------------------------------
CREATE TABLE bank.agences (
    id SERIAL PRIMARY KEY,
    code VARCHAR(10) UNIQUE NOT NULL,
    nom VARCHAR(100),
    wilaya VARCHAR(50)
);

-- ---------------------------------------------------------
-- Table des clients
-- login_pg servira à lier un client à un compte PostgreSQL
-- pour appliquer Row Level Security (RLS).
-- ---------------------------------------------------------
CREATE TABLE bank.clients (
    id SERIAL PRIMARY KEY,
    cni VARCHAR(20) UNIQUE NOT NULL,
    nom VARCHAR(60),
    prenom VARCHAR(60),
    telephone VARCHAR(15),
    agence_id INTEGER REFERENCES bank.agences(id),
    login_pg VARCHAR(50)
);

-- ---------------------------------------------------------
-- Table des comptes
-- type_compte est limité à courant, epargne, professionnel.
-- ---------------------------------------------------------
CREATE TABLE bank.comptes (
    id SERIAL PRIMARY KEY,
    numero VARCHAR(20) UNIQUE NOT NULL,
    client_id INTEGER REFERENCES bank.clients(id),
    agence_id INTEGER REFERENCES bank.agences(id),
    solde NUMERIC(15,2) DEFAULT 0,
    type_compte VARCHAR(20)
        CHECK (type_compte IN ('courant','epargne','professionnel')),
    ouvert BOOLEAN DEFAULT TRUE
);

-- ---------------------------------------------------------
-- Table des transactions
-- type_op limité à depot, retrait, virement.
-- effectuee_par stocke le login qui a fait l’opération.
-- ---------------------------------------------------------
CREATE TABLE bank.transactions (
    id SERIAL PRIMARY KEY,
    compte_id INTEGER REFERENCES bank.comptes(id),
    montant NUMERIC(15,2) NOT NULL,
    type_op VARCHAR(20)
        CHECK (type_op IN ('depot','retrait','virement')),
    effectuee_par VARCHAR(50),
    date_op TIMESTAMPTZ DEFAULT now()
);

-- ---------------------------------------------------------
-- Table d’audit
-- old_data : données avant modification
-- new_data : données après modification

-- ---------------------------------------------------------
CREATE TABLE bank.audit_log (
    id SERIAL PRIMARY KEY,
    ts TIMESTAMPTZ DEFAULT now(),
    table_name VARCHAR(50),
    operation VARCHAR(10),
    session_user_name VARCHAR(50),
    current_user_name VARCHAR(50),
    client_ip INET,
    old_data JSONB,
    new_data JSONB
);

-- Audit append-only :
-- Tout le monde peut insérer (via trigger),
-- mais personne sauf admin ne doit modifier / supprimer.
GRANT INSERT ON bank.audit_log TO PUBLIC;
REVOKE UPDATE, DELETE, TRUNCATE ON bank.audit_log FROM PUBLIC;

-- ---------------------------------------------------------
-- Tables du module crédit
-- ---------------------------------------------------------
CREATE TABLE bank.credit_dossiers (
    id SERIAL PRIMARY KEY,
    client_id INTEGER REFERENCES bank.clients(id),
    montant NUMERIC(15,2),
    statut VARCHAR(20)
        CHECK (statut IN ('en_attente','approuve','rejete','archive')),
    date_depot DATE DEFAULT CURRENT_DATE,
    date_decision DATE
);

CREATE TABLE bank.credit_notifications (
    id SERIAL PRIMARY KEY,
    dossier_id INTEGER,
    ts TIMESTAMPTZ DEFAULT now(),
    ancien_statut VARCHAR(20),
    nouveau_statut VARCHAR(20),
    modifie_par VARCHAR(50)
);


-- =========================================================
-- 2) DONNÉES INITIALES
-- =========================================================

INSERT INTO bank.agences (code, nom, wilaya) VALUES
('AG001','Agence Oran Centre','Oran'),
('AG002','Agence Alger Didouche','Alger'),
('AG003','Agence Constantine','Constantine');

INSERT INTO bank.clients (cni,nom,prenom,telephone,agence_id,login_pg) VALUES
('09123456','Benali','Karim','0550001111',1,'client_karim'),
('09234567','Mansouri','Sara','0550002222',1,'client_sara'),
('09345678','Hadj','Mohamed','0550003333',2,'client_med');

INSERT INTO bank.comptes (numero,client_id,agence_id,solde,type_compte) VALUES
('CCP-001-2024',1,1,150000.00,'courant'),
('CEP-001-2024',1,1,500000.00,'epargne'),
('CCP-002-2024',2,1,75000.00,'courant'),
('CCP-003-2024',3,2,220000.00,'courant');

INSERT INTO bank.transactions (compte_id,montant,type_op,effectuee_par) VALUES
(1, 50000,'depot','guichetier_oran'),
(1,-10000,'retrait','guichetier_oran'),
(3, 20000,'depot','guichetier_alger'),
(2, 30000,'depot','guichetier_oran');


-- =========================================================
-- 3) ARCHITECTURE DES RÔLES
-- =========================================================

-- Roles métier (sans LOGIN)
CREATE ROLE role_dg_siege NOLOGIN;
CREATE ROLE role_directeur_agence NOLOGIN NOINHERIT;
CREATE ROLE role_guichetier NOLOGIN;
CREATE ROLE role_client NOLOGIN;
CREATE ROLE role_analyste_credit NOLOGIN;
CREATE ROLE role_superviseur_credit NOLOGIN;

-- Utilisateurs réels (LOGIN)
CREATE USER bouakkaz_abdelkarim
WITH PASSWORD 'DG@Banque2026!'
CONNECTION LIMIT 2;

CREATE USER daoud_mohammed
WITH PASSWORD 'Dir@Oran2026!'
CONNECTION LIMIT 1
NOINHERIT;

CREATE USER radja_mechatah
WITH PASSWORD 'Dir@Alger2026!'
CONNECTION LIMIT 1
NOINHERIT;

CREATE USER zenikhri_hadj_ali
WITH PASSWORD 'Guich@Oran2026!'
CONNECTION LIMIT 3;

CREATE USER sefrani_yousef
WITH PASSWORD 'Client@Karim2026!';

CREATE USER analyste_credit
WITH PASSWORD 'Analyste@2026!';

CREATE USER superviseur_credit
WITH PASSWORD 'Superviseur@2026!';

-- Association users -> roles métier
GRANT role_dg_siege TO bouakkaz_abdelkarim;
GRANT role_directeur_agence TO daoud_mohammed;
GRANT role_directeur_agence TO radja_mechatah;
GRANT role_guichetier TO zenikhri_hadj_ali;
GRANT role_client TO sefrani_yousef;
GRANT role_analyste_credit TO analyste_credit;
GRANT role_superviseur_credit TO superviseur_credit;

-- Optionnel selon le TP :
-- Les directeurs ont CREATEROLE.
ALTER ROLE daoud_mohammed CREATEROLE;
ALTER ROLE radja_mechatah CREATEROLE;

-- IMPORTANT :
-- Pour reproduire exactement le comportement NOINHERIT attendu
-- dans le test du directeur, on retire l’héritage automatique
-- au niveau de l’adhésion au rôle, tout en gardant SET autorisé.
REVOKE role_directeur_agence FROM daoud_mohammed;
REVOKE role_directeur_agence FROM radja_mechatah;

GRANT role_directeur_agence TO daoud_mohammed
WITH INHERIT FALSE, SET TRUE;

GRANT role_directeur_agence TO radja_mechatah
WITH INHERIT FALSE, SET TRUE;


-- =========================================================
-- 4) TEST DE NOINHERIT POUR LE DIRECTEUR D’AGENCE
-- =========================================================

-- Donner au rôle directeur les droits sur la table comptes.
GRANT USAGE ON SCHEMA bank TO role_directeur_agence;
GRANT SELECT, INSERT, UPDATE, DELETE ON bank.comptes TO role_directeur_agence;

-- ----------------------------------------------
-- Test pédagogique à faire dans psql :
-- ----------------------------------------------
-- SET ROLE daoud_mohammed;
-- SELECT current_user, session_user;
-- SELECT * FROM bank.comptes;  -- doit échouer avant SET ROLE role_directeur_agence
--
-- SET ROLE role_directeur_agence;
-- SELECT current_user, session_user;
-- SELECT * FROM bank.comptes;  -- doit réussir
--
-- RESET ROLE;


-- =========================================================
-- 5) PRIVILÈGES FINS SUR COLONNES (GUICHETIER)
-- =========================================================

-- Le guichetier voit :
-- - clients : nom, prenom, telephone
-- - comptes : numero, type_compte
-- Mais pas le solde.
GRANT USAGE ON SCHEMA bank TO role_guichetier;

GRANT SELECT (nom, prenom, telephone)
ON bank.clients
TO role_guichetier;

GRANT SELECT (numero, type_compte)
ON bank.comptes
TO role_guichetier;

-- Pour faciliter certains tests d’agence, on permet aussi
-- la lecture de agence_id.
GRANT SELECT (agence_id)
ON bank.comptes
TO role_guichetier;

-- ----------------------------------------------
-- Test guichetier à faire dans psql :
-- ----------------------------------------------
-- SET ROLE zenikhri_hadj_ali;
-- SELECT nom, prenom, telephone FROM bank.clients;
-- SELECT numero, type_compte FROM bank.comptes;
-- SELECT * FROM bank.comptes; -- doit échouer
-- RESET ROLE;


-- =========================================================
-- 6) VIEW DU DG AVEC MASQUAGE DU CNI
-- =========================================================

-- Le DG voit les clients, mais le CNI est masqué.
CREATE OR REPLACE VIEW bank.v_clients_dg AS
SELECT
    id,
    substring(cni, 1, 2) ||
    repeat('*', greatest(length(cni) - 4, 0)) ||
    substring(cni, length(cni) - 1, 2) AS cni_masque,
    nom,
    prenom,
    telephone,
    agence_id,
    login_pg
FROM bank.clients;

GRANT USAGE ON SCHEMA bank TO role_dg_siege;
GRANT SELECT ON bank.v_clients_dg TO role_dg_siege;

-- Le DG ne lit pas directement la table clients.
REVOKE ALL ON bank.clients FROM role_dg_siege;

-- ----------------------------------------------
-- Test DG :
-- SET ROLE bouakkaz_abdelkarim;
-- SELECT * FROM bank.v_clients_dg; -- doit réussir
-- SELECT * FROM bank.clients;      -- doit échouer
-- RESET ROLE;
-- ----------------------------------------------


-- =========================================================
-- 7) PRÉPARATION RLS CÔTÉ CLIENT
-- =========================================================

-- On lie le client Karim au vrai user PostgreSQL utilisé dans le TP.
UPDATE bank.clients
SET login_pg = 'sefrani_yousef'
WHERE id = 1;


-- =========================================================
-- 8) FONCTION UTILE : ID DU CLIENT COURANT
-- =========================================================

-- Cette fonction est SECURITY DEFINER pour pouvoir lire bank.clients
-- sans donner SELECT direct aux clients sur cette table.
CREATE OR REPLACE FUNCTION bank.fn_current_client_id()
RETURNS INTEGER
LANGUAGE sql
SECURITY DEFINER
SET search_path = bank, pg_catalog
AS $$
    SELECT id
    FROM bank.clients
    WHERE login_pg = session_user
    LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION bank.fn_current_client_id() TO role_client;


-- =========================================================
-- 9) RLS SUR LES COMPTES : LE CLIENT NE VOIT QUE SES COMPTES
-- =========================================================

GRANT USAGE ON SCHEMA bank TO role_client;
GRANT SELECT ON bank.comptes TO role_client;

ALTER TABLE bank.comptes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS client_ses_comptes ON bank.comptes;

CREATE POLICY client_ses_comptes
ON bank.comptes
FOR SELECT
TO role_client
USING (
    client_id = bank.fn_current_client_id()
);

-- ----------------------------------------------
-- Test réel recommandé :
-- psql -U sefrani_yousef -d banque
-- SELECT current_user, session_user;
-- SELECT * FROM bank.comptes;
-- Doit afficher seulement les comptes du client 1.
-- ----------------------------------------------


-- =========================================================
-- 10) RLS SUR LES COMPTES : LE GUICHETIER VOIT SON AGENCE
-- =========================================================

DROP POLICY IF EXISTS guichetier_son_agence ON bank.comptes;

CREATE POLICY guichetier_son_agence
ON bank.comptes
FOR SELECT
TO role_guichetier
USING (
    agence_id = current_setting('app.agence_id', true)::integer
);

-- ----------------------------------------------
-- Test :
-- SET ROLE zenikhri_hadj_ali;
-- SET app.agence_id = '1';
-- SELECT numero, type_compte FROM bank.comptes;
-- Doit afficher seulement les comptes de l’agence 1.
-- RESET ROLE;
-- ----------------------------------------------


-- =========================================================
-- 11) RLS + WITH CHECK SUR LES TRANSACTIONS
--     Le guichetier ne peut insérer que pour son agence
-- =========================================================

GRANT USAGE ON SCHEMA bank TO role_guichetier;
GRANT INSERT, SELECT ON bank.transactions TO role_guichetier;
GRANT USAGE, SELECT ON SEQUENCE bank.transactions_id_seq TO role_guichetier;

ALTER TABLE bank.transactions ENABLE ROW LEVEL SECURITY;

-- Fonction utilitaire : vérifie qu’un compte appartient à l’agence courante.
CREATE OR REPLACE FUNCTION bank.fn_compte_dans_agence(p_compte_id INTEGER)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = bank, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM bank.comptes c
        WHERE c.id = p_compte_id
          AND c.agence_id = current_setting('app.agence_id', true)::integer
    );
$$;

GRANT EXECUTE ON FUNCTION bank.fn_compte_dans_agence(INTEGER) TO role_guichetier;

DROP POLICY IF EXISTS guichetier_insert_transaction_agence ON bank.transactions;

CREATE POLICY guichetier_insert_transaction_agence
ON bank.transactions
FOR INSERT
TO role_guichetier
WITH CHECK (
    bank.fn_compte_dans_agence(compte_id)
);

-- ----------------------------------------------
-- Test :
-- SET ROLE zenikhri_hadj_ali;
-- SET app.agence_id = '1';
--
-- INSERT INTO bank.transactions (compte_id, montant, type_op, effectuee_par)
-- VALUES (1, 5000, 'depot', 'zenikhri_hadj_ali');  -- doit réussir
--
-- INSERT INTO bank.transactions (compte_id, montant, type_op, effectuee_par)
-- VALUES (4, 7000, 'depot', 'zenikhri_hadj_ali');  -- doit échouer
--
-- RESET ROLE;
-- ----------------------------------------------


-- =========================================================
-- 12) SECURITY DEFINER : VIREMENT ENTRE COMPTES DU CLIENT
-- =========================================================

CREATE OR REPLACE FUNCTION bank.faire_virement(
    p_compte_src INTEGER,
    p_compte_dst INTEGER,
    p_montant NUMERIC
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = bank, pg_catalog
AS $$
DECLARE
    v_client_id INTEGER;
    v_solde_src NUMERIC(15,2);
BEGIN
    IF p_montant IS NULL OR p_montant <= 0 THEN
        RAISE EXCEPTION 'Le montant doit être strictement positif';
    END IF;

    SELECT id
    INTO v_client_id
    FROM bank.clients
    WHERE login_pg = session_user
    LIMIT 1;

    IF v_client_id IS NULL THEN
        RAISE EXCEPTION 'Aucun client lié à l''utilisateur %', session_user;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM bank.comptes
        WHERE id = p_compte_src
          AND client_id = v_client_id
          AND ouvert = TRUE
    ) THEN
        RAISE EXCEPTION 'Le compte source n''appartient pas au client connecté ou est fermé';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM bank.comptes
        WHERE id = p_compte_dst
          AND client_id = v_client_id
          AND ouvert = TRUE
    ) THEN
        RAISE EXCEPTION 'Le compte destination n''appartient pas au client connecté ou est fermé';
    END IF;

    SELECT solde
    INTO v_solde_src
    FROM bank.comptes
    WHERE id = p_compte_src
    FOR UPDATE;

    IF v_solde_src < p_montant THEN
        RAISE EXCEPTION 'Solde insuffisant';
    END IF;

    UPDATE bank.comptes
    SET solde = solde - p_montant
    WHERE id = p_compte_src;

    UPDATE bank.comptes
    SET solde = solde + p_montant
    WHERE id = p_compte_dst;

    INSERT INTO bank.transactions (compte_id, montant, type_op, effectuee_par)
    VALUES
        (p_compte_src, -p_montant, 'virement', session_user),
        (p_compte_dst,  p_montant, 'virement', session_user);

    RETURN TRUE;
END;
$$;

GRANT EXECUTE ON FUNCTION bank.faire_virement(INTEGER, INTEGER, NUMERIC) TO role_client;

-- ----------------------------------------------
-- Test réel recommandé :
-- psql -U sefrani_yousef -d banque
-- SELECT bank.faire_virement(1, 2, 10000); -- doit réussir
-- SELECT bank.faire_virement(1, 3, 5000);  -- doit échouer
-- ----------------------------------------------


-- =========================================================
-- 13) AUDIT COMPLET SUR bank.comptes
-- =========================================================

CREATE OR REPLACE FUNCTION bank.fn_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO bank.audit_log(
            table_name,
            operation,
            session_user_name,
            current_user_name,
            client_ip,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            session_user,
            current_user,
            inet_client_addr(),
            NULL,
            to_jsonb(NEW)
        );
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO bank.audit_log(
            table_name,
            operation,
            session_user_name,
            current_user_name,
            client_ip,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            session_user,
            current_user,
            inet_client_addr(),
            to_jsonb(OLD),
            to_jsonb(NEW)
        );
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO bank.audit_log(
            table_name,
            operation,
            session_user_name,
            current_user_name,
            client_ip,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            session_user,
            current_user,
            inet_client_addr(),
            to_jsonb(OLD),
            NULL
        );
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_comptes ON bank.comptes;

CREATE TRIGGER trg_audit_comptes
AFTER INSERT OR UPDATE OR DELETE
ON bank.comptes
FOR EACH ROW
EXECUTE FUNCTION bank.fn_audit();

-- ----------------------------------------------
-- Test audit :
-- INSERT INTO bank.comptes (numero, client_id, agence_id, solde, type_compte)
-- VALUES ('TEST-001', 1, 1, 1000, 'courant');
--
-- UPDATE bank.comptes
-- SET solde = 2000
-- WHERE numero = 'TEST-001';
--
-- DELETE FROM bank.comptes
-- WHERE numero = 'TEST-001';
--
-- SELECT * FROM bank.audit_log ORDER BY id DESC LIMIT 3;
-- ----------------------------------------------


-- =========================================================
-- 14) GESTION DYNAMIQUE DES ACCÈS
-- =========================================================

-- Suspension du guichetier suspecté.
-- On retire son rôle, on bloque son login et ses connexions.
REVOKE role_guichetier FROM zenikhri_hadj_ali;
ALTER ROLE zenikhri_hadj_ali NOLOGIN;
ALTER ROLE zenikhri_hadj_ali CONNECTION LIMIT 0;

-- Terminer ses sessions actives (à lancer si nécessaire)
-- SELECT pg_terminate_backend(pid)
-- FROM pg_stat_activity
-- WHERE usename = 'zenikhri_hadj_ali'
--   AND pid <> pg_backend_pid();

-- Création d’un auditeur externe temporaire pour 24 heures.
CREATE USER auditeur_externe
WITH PASSWORD 'Audit@2026!'
VALID UNTIL (CURRENT_TIMESTAMP + INTERVAL '24 hours');

GRANT USAGE ON SCHEMA bank TO auditeur_externe;
GRANT SELECT ON bank.transactions TO auditeur_externe;

-- Monitoring des connexions actives :
-- SELECT
--     usename AS utilisateur,
--     datname AS base,
--     client_addr AS ip_client,
--     now() - backend_start AS duree_connexion,
--     state AS etat,
--     query AS requete_en_cours
-- FROM pg_stat_activity
-- WHERE datname = 'banque'
-- ORDER BY backend_start;


-- =========================================================
-- 15) MODULE CRÉDIT : VIEW ANALYSTE
-- =========================================================

CREATE OR REPLACE VIEW bank.v_comptes_analyste AS
SELECT
    c.id,
    c.numero,
    c.client_id,
    c.agence_id,
    c.type_compte,
    CASE
        WHEN c.solde < 50000 THEN 'moins de 50k'
        WHEN c.solde <= 200000 THEN '50k-200k'
        ELSE 'plus de 200k'
    END AS tranche_solde
FROM bank.comptes c;

GRANT USAGE ON SCHEMA bank TO role_analyste_credit;
GRANT SELECT ON bank.v_comptes_analyste TO role_analyste_credit;
GRANT SELECT ON bank.transactions TO role_analyste_credit;

-- ----------------------------------------------
-- Test réel recommandé :
-- psql -U analyste_credit -d banque
-- SELECT * FROM bank.v_comptes_analyste;
-- SELECT * FROM bank.transactions;
-- ----------------------------------------------


-- =========================================================
-- 16) MODULE CRÉDIT : SUPERVISEUR
-- =========================================================

GRANT USAGE ON SCHEMA bank TO role_superviseur_credit;
GRANT SELECT ON bank.credit_dossiers TO role_superviseur_credit;
GRANT UPDATE (statut) ON bank.credit_dossiers TO role_superviseur_credit;
GRANT SELECT ON bank.credit_notifications TO role_superviseur_credit;

-- =========================================================
-- 17) RLS SUR credit_dossiers
-- =========================================================

ALTER TABLE bank.credit_dossiers ENABLE ROW LEVEL SECURITY;
ALTER TABLE bank.credit_dossiers FORCE ROW LEVEL SECURITY;

-- Le client voit seulement ses dossiers.
DROP POLICY IF EXISTS client_ses_dossiers_credit ON bank.credit_dossiers;

CREATE POLICY client_ses_dossiers_credit
ON bank.credit_dossiers
FOR SELECT
TO role_client
USING (
    client_id = bank.fn_current_client_id()
);

-- Le superviseur doit pouvoir consulter tous les dossiers.
DROP POLICY IF EXISTS superviseur_credit_select_dossiers ON bank.credit_dossiers;

CREATE POLICY superviseur_credit_select_dossiers
ON bank.credit_dossiers
FOR SELECT
TO role_superviseur_credit
USING (TRUE);

-- Le superviseur doit pouvoir mettre à jour le statut.
DROP POLICY IF EXISTS superviseur_credit_update_dossiers ON bank.credit_dossiers;

CREATE POLICY superviseur_credit_update_dossiers
ON bank.credit_dossiers
FOR UPDATE
TO role_superviseur_credit
USING (TRUE)
WITH CHECK (TRUE);

-- Aucun rôle ne peut supprimer un dossier de crédit.
DROP POLICY IF EXISTS no_delete_credit_dossiers ON bank.credit_dossiers;

CREATE POLICY no_delete_credit_dossiers
ON bank.credit_dossiers
FOR DELETE
USING (FALSE);


-- =========================================================
-- 18) TRIGGER DE NOTIFICATION SUR CHANGEMENT DE STATUT
-- =========================================================

CREATE OR REPLACE FUNCTION bank.fn_notify_credit_statut()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = bank, pg_catalog
AS $$
BEGIN
    IF NEW.statut IS DISTINCT FROM OLD.statut THEN
        INSERT INTO bank.credit_notifications(
            dossier_id,
            ts,
            ancien_statut,
            nouveau_statut,
            modifie_par
        )
        VALUES (
            OLD.id,
            now(),
            OLD.statut,
            NEW.statut,
            session_user
        );
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_credit_statut_notify ON bank.credit_dossiers;

CREATE TRIGGER trg_credit_statut_notify
AFTER UPDATE OF statut
ON bank.credit_dossiers
FOR EACH ROW
EXECUTE FUNCTION bank.fn_notify_credit_statut();


-- =========================================================
-- 19) DONNÉES DE TEST DU MODULE CRÉDIT
-- =========================================================

-- Réinsérer des dossiers si besoin.
-- Adapter si des lignes ont déjà été supprimées pendant les tests.
INSERT INTO bank.credit_dossiers (client_id, montant, statut)
VALUES
    (1, 300000, 'en_attente'),
    (2, 120000, 'en_attente'),
    (3, 500000, 'en_attente');

-- ----------------------------------------------
-- Tests crédit :
--
-- CLIENT :
-- psql -U sefrani_yousef -d banque
-- SELECT * FROM bank.credit_dossiers;
--
-- SUPERVISEUR :
-- psql -U superviseur_credit -d banque
-- SELECT * FROM bank.credit_dossiers;
-- UPDATE bank.credit_dossiers SET statut = 'approuve' WHERE id = 1;
-- SELECT * FROM bank.credit_notifications ORDER BY id DESC;
-- UPDATE bank.credit_dossiers SET montant = 999999 WHERE id = 1; -- doit échouer
-- DELETE FROM bank.credit_dossiers WHERE id = 1; -- doit échouer
--
-- ANALYSTE :
-- psql -U analyste_credit -d banque
-- SELECT * FROM bank.v_comptes_analyste;
-- SELECT * FROM bank.transactions;
-- ----------------------------------------------


-- =========================================================
-- 20) REQUÊTES FINALES DEMANDÉES DANS LE TP
-- =========================================================

-- A) Membres des rôles
SELECT
    r.rolname AS role_name,
    m.rolname AS member_name
FROM pg_auth_members am
JOIN pg_roles r ON am.roleid = r.oid
JOIN pg_roles m ON am.member = m.oid
WHERE r.rolname LIKE 'role_%'
ORDER BY r.rolname, m.rolname;

-- B) Privilèges sur les tables du schéma bank
SELECT
    grantee,
    table_schema,
    table_name,
    privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'bank'
ORDER BY grantee, table_name, privilege_type;

-- C) Policies RLS
SELECT
    schemaname,
    tablename,
    policyname,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE schemaname = 'bank'
ORDER BY tablename, policyname;


-- =========================================================
-- 21) NOTES FINALES
-- =========================================================

-- 1) Les tests CREATE ROLE / CREATE USER doivent être exécutés
--    avec postgres (ou un rôle admin avec CREATEROLE).
--
-- 2) Les tests RLS sont plus fiables avec une vraie connexion :
--    psql -U nom_user -d banque
--    plutôt qu’avec SET ROLE.
--
-- 3) Si modifie_par apparaît comme "postgres" dans un test,
--    c’est souvent parce que l’essai a été fait avec SET ROLE
--    depuis une session postgres.
--
-- 4) Le superuser postgres contourne RLS. Donc pour prouver
--    qu’un DELETE est interdit, il faut tester avec un user normal
--    (ex: superviseur_credit), pas avec postgres.
--
-- 5) Ce script regroupe tout le TP dans un seul fichier commenté,
--    prêt à être utilisé dans VS Code / Visual Studio / psql.
-- =========================================================
