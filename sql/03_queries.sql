-- Group XI AHRMS: problem statements, code, output
-- 5.1 Outer Join / Inner Join

-- 5.2 Intersect / Union / Except

-- 5.3 Subquery

-- ############################################################################
-- 5.4 STORED PROCEDURE
-- ############################################################################

USE ahrms;

-- PROBLEM STATEMENT
-- Before a new offender profile is saved, the system must check whether the
-- person already exists, using name and birth date, so that one person does not
-- end up with two records and their incident history stays in one place.
-- Create a stored procedure that takes a first name, last name and birth date,
-- and returns every matching offender profile with the number of incidents
-- already linked to it.
-- ----------------------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_check_duplicate_offender;

DELIMITER $$
CREATE PROCEDURE sp_check_duplicate_offender (
    IN p_first_name VARCHAR(100),
    IN p_last_name  VARCHAR(100),
    IN p_birth_date DATE
)
BEGIN
    SELECT  o.offender_id,
            CONCAT_WS(' ', o.first_name, o.middle_name, o.last_name) AS full_name,
            o.alias,
            o.birth_date,
            CASE
                WHEN o.birth_date = p_birth_date
                    THEN 'Name + birth date match'
                ELSE 'Name match (birth date missing)'
            END AS match_type,
            COUNT(io.incident_offender_id) AS linked_incidents
    FROM    offenders o
            LEFT JOIN incident_offenders io ON io.offender_id = o.offender_id
    WHERE   o.first_name = p_first_name
      AND   o.last_name  = p_last_name
      AND  (o.birth_date = p_birth_date
            OR o.birth_date IS NULL
            OR p_birth_date IS NULL)
    GROUP BY o.offender_id
    ORDER BY linked_incidents DESC, o.offender_id;
END$$
DELIMITER ;
-- OUTPUT: run the procedure (Rogelio Mercado exists twice in the data)
CALL sp_check_duplicate_offender('Rogelio', 'Mercado', '1978-03-14');

-- ############################################################################
-- 5.5 TRIGGER
-- ############################################################################

-- PROBLEM STATEMENT
-- The system must keep an audit trail of every edit. Whenever an incident moves
-- through the workflow (Reported > Under Investigation > Verified or Dismissed
-- > Closed), the change must be recorded automatically in audit_logs: who made
-- it, the old status, and the new status. Verification and dismissal must be
-- logged with their own action codes (VERIFY / DISMISS).
-- Create a trigger on incidents that does this without relying on the
-- application to remember to write the log.
-- ----------------------------------------------------------------------------

DROP TRIGGER IF EXISTS trg_incidents_status_audit;

DELIMITER $$
CREATE TRIGGER trg_incidents_status_audit
AFTER UPDATE ON incidents
FOR EACH ROW
BEGIN
    IF NOT (OLD.status <=> NEW.status) THEN
        INSERT INTO audit_logs (user_id, action, entity_type, entity_id, details_json)
        VALUES (
            @app_user_id,                       -- set by the application at login
            CASE NEW.status
                WHEN 'VERIFIED'  THEN 'VERIFY'
                WHEN 'DISMISSED' THEN 'DISMISS'
                ELSE 'UPDATE'
            END,
            'incidents',
            CAST(NEW.incident_id AS CHAR),
            JSON_OBJECT('incident_no', NEW.incident_no,
                        'status_from', OLD.status,
                        'status_to',   NEW.status)
        );
    END IF;
END$$
DELIMITER ;

-- 5.5 Trigger

-- 5.6 Views

