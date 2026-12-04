-- Group XI AHRMS: problem statements, code, output
-- 5.1 Outer Join / Inner Join
SELECT  i.incident_no, i.incident_date, i.location,
        ot.name AS offense_type, ot.severity_level, u.full_name AS reported_by,
        u.organization_name, i.status
FROM incidents i
JOIN offense_types ot ON ot.offense_type_id = i.offense_type_id
JOIN users u ON u.user_id = i.reported_by
LEFT JOIN evidence e ON e.incident_id = i.incident_id
WHERE e.evidence_id IS NULL
	AND i.status IN ('VERIFIED', 'CLOSED')
ORDER BY ot.severity_level DESC, i.incident_date;

-- 5.2 Intersect / Union / Except


-- ############################################################################
-- 5.3 SUBQUERY
-- ############################################################################

-- List the offenders who are linked to more incidents than the average number of incidents per
-- offender. Display the offender id, full name, and number of incidents, with the highest count first.
SELECT o.offender_id,
       CONCAT(o.first_name, ' ', o.last_name) AS offender,
       COUNT(io.incident_id) AS total_incidents
FROM offenders o
JOIN incident_offenders io ON io.offender_id = o.offender_id
GROUP BY o.offender_id, o.first_name, o.last_name
HAVING COUNT(io.incident_id) > (SELECT AVG(t.c)
                                  FROM (SELECT COUNT(*) AS c
                                          FROM incident_offenders
                                         GROUP BY offender_id) t)
ORDER BY total_incidents DESC, o.last_name;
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
    SELECT o.offender_id, o.first_name, o.last_name, o.alias, o.birth_date,
           COUNT(io.incident_offender_id) AS linked_incidents
    FROM offenders o
    LEFT JOIN incident_offenders io ON io.offender_id = o.offender_id
    WHERE o.first_name = p_first_name
      AND o.last_name  = p_last_name
      AND o.birth_date = p_birth_date
    GROUP BY o.offender_id;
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
CREATE TRIGGER trg_incidents_require_evidence
BEFORE UPDATE ON incidents
FOR EACH ROW
BEGIN
    IF NEW.status = 'VERIFIED' AND NOT (OLD.status <=> 'VERIFIED') THEN
        IF NOT EXISTS (SELECT 1 FROM evidence WHERE incident_id = NEW.incident_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Cannot verify incident: no evidence has been uploaded for it.';
        END IF;
    END IF;
END$$
DELIMITER ;

-- 5.6 Views
