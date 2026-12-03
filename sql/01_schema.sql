-- ============================================================================
-- AHRMS - Animal Harassment Records Management System (Group XI)
-- Schema built from the finalized Data Dictionary in "Group 11 - Project Outline"
-- Target: MySQL 8.0.31+ (CHECK constraints need 8.0.16+; INTERSECT/EXCEPT need 8.0.31+)
--         also runs on MariaDB 10.5+
-- ============================================================================
DROP DATABASE IF EXISTS ahrms;
CREATE DATABASE ahrms CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ahrms;

-- 1. users ------------------------------------------------------------------
CREATE TABLE users (
  user_id           INT           NOT NULL AUTO_INCREMENT,
  role              VARCHAR(30)   NOT NULL,
  organization_name VARCHAR(100)  NULL,
  full_name         VARCHAR(100)  NOT NULL,
  email             VARCHAR(100)  NOT NULL,
  password_hash     VARCHAR(255)  NOT NULL,
  is_active         BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME      NULL,
  last_login_at     DATETIME      NULL,
  CONSTRAINT pk_users PRIMARY KEY (user_id),
  CONSTRAINT uq_users_email UNIQUE (email),
  CONSTRAINT chk_users_role CHECK (role IN ('ADMIN','POLICE_OFFICER','SHELTER_STAFF','REVIEWER'))
) ENGINE=InnoDB;

-- 2. offenders --------------------------------------------------------------
CREATE TABLE offenders (
  offender_id  INT           NOT NULL AUTO_INCREMENT,
  first_name   VARCHAR(100)  NOT NULL,
  middle_name  VARCHAR(100)  NULL,
  last_name    VARCHAR(100)  NOT NULL,
  alias        VARCHAR(100)  NULL,
  birth_date   DATE          NULL,
  sex          CHAR(1)       NULL,
  address      VARCHAR(250)  NULL,
  CONSTRAINT pk_offenders PRIMARY KEY (offender_id),
  CONSTRAINT chk_offenders_sex CHECK (sex IN ('M','F','O'))
) ENGINE=InnoDB;

-- 3. offense_types ----------------------------------------------------------
CREATE TABLE offense_types (
  offense_type_id INT           NOT NULL AUTO_INCREMENT,
  name            VARCHAR(100)  NOT NULL,
  description     TEXT          NULL,
  severity_level  TINYINT       NOT NULL,
  CONSTRAINT pk_offense_types PRIMARY KEY (offense_type_id),
  CONSTRAINT uq_offense_types_name UNIQUE (name),
  CONSTRAINT chk_offense_severity CHECK (severity_level BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- 4. incidents --------------------------------------------------------------
CREATE TABLE incidents (
  incident_id     INT           NOT NULL AUTO_INCREMENT,
  incident_no     VARCHAR(15)   NOT NULL,
  reported_by     INT           NOT NULL,
  offense_type_id INT           NOT NULL,
  incident_date   DATE          NOT NULL,
  location        VARCHAR(100)  NOT NULL,
  description     TEXT          NOT NULL,
  status          VARCHAR(30)   NOT NULL DEFAULT 'REPORTED',
  created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME      NULL,
  CONSTRAINT pk_incidents PRIMARY KEY (incident_id),
  CONSTRAINT uq_incidents_no UNIQUE (incident_no),
  CONSTRAINT fk_incidents_user FOREIGN KEY (reported_by) REFERENCES users (user_id),
  CONSTRAINT fk_incidents_offense FOREIGN KEY (offense_type_id) REFERENCES offense_types (offense_type_id),
  CONSTRAINT chk_incidents_status CHECK (status IN ('REPORTED','UNDER_INVESTIGATION','VERIFIED','DISMISSED','CLOSED'))
) ENGINE=InnoDB;

-- 5. incident_offenders (incidents <-> offenders) ---------------------------
CREATE TABLE incident_offenders (
  incident_offender_id INT          NOT NULL AUTO_INCREMENT,
  incident_id          INT          NOT NULL,
  offender_id          INT          NOT NULL,
  role                 VARCHAR(30)  NOT NULL,
  outcome              VARCHAR(100) NULL,
  CONSTRAINT pk_incident_offenders PRIMARY KEY (incident_offender_id),
  CONSTRAINT uq_incident_offender UNIQUE (incident_id, offender_id),
  CONSTRAINT fk_io_incident FOREIGN KEY (incident_id) REFERENCES incidents (incident_id),
  CONSTRAINT fk_io_offender FOREIGN KEY (offender_id) REFERENCES offenders (offender_id)
) ENGINE=InnoDB;

-- 6. incident_animals (animal data merged in: species + name) ---------------
-- NOTE: the dictionary lists UQ(incident_id, animal_id), but no animal_id column
-- exists after the merge, so that unique key cannot be created.
CREATE TABLE incident_animals (
  incident_animal_id INT          NOT NULL AUTO_INCREMENT,
  incident_id        INT          NOT NULL,
  species            VARCHAR(60)  NOT NULL,
  name               VARCHAR(100) NULL,
  condition_outcome  VARCHAR(100) NULL,
  CONSTRAINT pk_incident_animals PRIMARY KEY (incident_animal_id),
  CONSTRAINT fk_ia_incident FOREIGN KEY (incident_id) REFERENCES incidents (incident_id)
) ENGINE=InnoDB;

-- 7. evidence ---------------------------------------------------------------
CREATE TABLE evidence (
  evidence_id  INT           NOT NULL AUTO_INCREMENT,
  incident_id  INT           NOT NULL,
  uploaded_by  INT           NOT NULL,
  source_link  VARCHAR(500)  NOT NULL,
  media_type   VARCHAR(100)  NOT NULL,
  caption      VARCHAR(500)  NULL,
  uploaded_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_evidence PRIMARY KEY (evidence_id),
  CONSTRAINT fk_evidence_incident FOREIGN KEY (incident_id) REFERENCES incidents (incident_id),
  CONSTRAINT fk_evidence_user FOREIGN KEY (uploaded_by) REFERENCES users (user_id)
) ENGINE=InnoDB;

-- 8. disputes ---------------------------------------------------------------
CREATE TABLE disputes (
  dispute_id           INT          NOT NULL AUTO_INCREMENT,
  incident_offender_id INT          NOT NULL,
  submitted_by         INT          NOT NULL,
  reviewed_by          INT          NULL,
  dispute_status       VARCHAR(30)  NOT NULL,
  reason               TEXT         NOT NULL,
  resolution           TEXT         NULL,
  submitted_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  reviewed_at          DATETIME     NULL,
  CONSTRAINT pk_disputes PRIMARY KEY (dispute_id),
  CONSTRAINT fk_disputes_link FOREIGN KEY (incident_offender_id) REFERENCES incident_offenders (incident_offender_id),
  CONSTRAINT fk_disputes_submitter FOREIGN KEY (submitted_by) REFERENCES users (user_id),
  CONSTRAINT fk_disputes_reviewer FOREIGN KEY (reviewed_by) REFERENCES users (user_id)
) ENGINE=InnoDB;

-- 9. audit_logs -------------------------------------------------------------
CREATE TABLE audit_logs (
  log_id       BIGINT       NOT NULL AUTO_INCREMENT,
  user_id      INT          NULL,
  action       VARCHAR(50)  NOT NULL,
  entity_type  VARCHAR(50)  NOT NULL,
  entity_id    VARCHAR(64)  NULL,
  logged_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  request_id   VARCHAR(64)  NULL,
  details_json JSON         NULL,
  CONSTRAINT pk_audit_logs PRIMARY KEY (log_id),
  CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB;
