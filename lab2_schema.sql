--1. création une base de donnée "bibliotheque"
CREATE DATABASE IF NOT EXISTS bibliotheque
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE bibliotheque;
--2. création de la table "auteur"
CREATE TABLE IF NOT EXISTS auteur (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    date_naissance DATE NULL,
    CONSTRAINT chk_auteur_nom CHECK (LENGTH(nom) > 0)
) ENGINE=InnoDB;
--3. création de la table "ouvrage"
CREATE TABLE IF NOT EXISTS ouvrage (
    id INT AUTO_INCREMENT PRIMARY KEY,
    titre VARCHAR(200) NOT NULL,
    isbn CHAR(13) NOT NULL UNIQUE,
    disponible BOOLEAN NOT NULL DEFAULT TRUE,
    auteur_id INT NOT NULL,

    CONSTRAINT fk_ouvrage_auteur
        FOREIGN KEY (auteur_id)
        REFERENCES auteur(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_isbn
        CHECK (isbn REGEXP '^[0-9]{13}$')
) ENGINE=InnoDB;
--4. création de la table "Abonne"
CREATE TABLE IF NOT EXISTS abonne (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(100) NOT NULL,
  prenom VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
 date_inscription DATE NOT NULL DEFAULT (CURRENT_DATE),
  CONSTRAINT chk_email_format CHECK (email LIKE '%@%._%')
) ENGINE=InnoDB;

--5. création de la table "emprunt"
CREATE TABLE IF NOT EXISTS emprunt (
    id INT AUTO_INCREMENT PRIMARY KEY,
    abonne_id INT NOT NULL,
    ouvrage_id INT NOT NULL,
    date_debut DATE NOT NULL DEFAULT (CURRENT_DATE),
    date_fin DATE NULL,

    CONSTRAINT fk_emprunt_abonne
        FOREIGN KEY (abonne_id)
        REFERENCES abonne(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_emprunt_ouvrage
        FOREIGN KEY (ouvrage_id)
        REFERENCES ouvrage(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_date_fin CHECK (date_fin IS NULL OR date_fin >= date_debut)
) ENGINE=InnoDB;
--6. insertion des données dans les tables

INSERT INTO auteur (nom, prenom, date_naissance)
VALUES ('Dupont', 'Marie', '1975-04-12');

INSERT INTO ouvrage (titre, isbn, disponible, auteur_id)
VALUES ('Les Misérables', '1234567890123', TRUE, 1);

INSERT INTO abonne (nom, prenom, email)
VALUES ('Martin', 'Luc', 'luc.martin@example.com');

INSERT INTO emprunt (ouvrage_id, abonne_id, date_debut)
VALUES (1, 1, CURRENT_DATE);

--7. création d'un index pour faciliter les recherches sur la disponibilité des ouvrages et les dates de fin d'emprunt
 ALTER TABLE ouvrage
ADD INDEX idx_ouvrage_disponible (disponible);

ALTER TABLE emprunt
ADD INDEX idx_emprunt_date_emprunt (date_debut);
--8. test des contraintes
  
  INSERT INTO abonne (nom, prenom, email)
VALUES ('Dupont', 'Jean', 'luc.martin@example.com');
--il faut des erreurs car l'email est déjà utilisé par un autre abonné, la contrainte d'unicité sur l'email empêche l'insertion de cette ligne.

INSERT INTO emprunt (ouvrage_id, abonne_id, date_debut, date_fin)
VALUES (1, 1, '2024-10-01', '2024-09-30');
--il faut des erreurs car la date de fin est antérieure à la date de début, la contrainte CHECK sur les dates empêche l'insertion de cette ligne.

--9. Triggers et logique métier avancée
--Dans notre cas, lorsqu’un ouvrage est emprunté, le trigger vérifie sa disponibilité et met automatiquement disponible à FALSE. S’il est déjà indisponible, l’emprunt est refusé
-- Trigger pour mettre à jour la disponibilité d'un ouvrage lors d'un emprunt
--->Trigger d'emprunt
DELIMITER $$

CREATE TRIGGER trg_emprunt_insert
BEFORE INSERT ON emprunt
FOR EACH ROW
BEGIN

    IF (
        SELECT disponible
        FROM ouvrage
        WHERE id = NEW.ouvrage_id
    ) = FALSE THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'L''ouvrage n''est pas disponible.';

    END IF;

    UPDATE ouvrage
    SET disponible = FALSE
    WHERE id = NEW.ouvrage_id;

END$$

DELIMITER ;
---> Trigger de retour
DELIMITER $$

CREATE TRIGGER trg_emprunt_update
AFTER UPDATE ON emprunt
FOR EACH ROW
BEGIN

    IF NEW.date_fin IS NOT NULL THEN

        UPDATE ouvrage
        SET disponible = TRUE
        WHERE id = NEW.ouvrage_id;

    END IF;

END$$

DELIMITER ;
