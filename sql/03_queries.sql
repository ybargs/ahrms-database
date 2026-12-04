-- Group XI AHRMS: problem statements, code, output

-- ############################################################################
-- 5.1 Outer Join / Inner Join
-- ############################################################################

USE ahrms;

-- PROBLEM STATEMENT
-- The Review Board needs a list of every Verified or Closed incident that has no uploaded evidence. 
-- Each row should show the incident number, date, location, offense type, severity, and the staff member 
-- and agency that reported it, so the Board knows who to ask for the missing files. 
-- The most severe offenses should come first.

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

DELIMITER |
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
END |
DELIMITER ;

CALL sp_check_duplicate_offender('Rogelio', 'Mercado', '1978-03-14');

-- ############################################################################
-- 5.5 TRIGGER
-- ############################################################################
-- PROBLEM STATEMENT
-- A case may only be marked VERIFIED when it is backed by evidence. Records are
-- shared with other agencies after verification, so an unsupported record must
-- never reach that state. Create a trigger on incidents that blocks any update
-- changing an incident's status to VERIFIED when no evidence has been uploaded
-- for it, and stops the update with a clear error message. The rule must hold
-- no matter which screen or query makes the change.
-- ----------------------------------------------------------------------------

DELIMITER |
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
END |
DELIMITER ;

-- ===== DEMO STEPS (run one at a time) ======================================
-- Incident INC-2026-0043 was reported and has NO evidence yet.

-- Step 1. Show the incident and its evidence count
SELECT i.incident_no, i.status,
       (SELECT COUNT(*) FROM evidence e WHERE e.incident_id = i.incident_id) AS evidence_count
FROM   incidents i
WHERE  i.incident_no = 'INC-2026-0043';

-- Step 2. Start the investigation 
UPDATE incidents SET status = 'UNDER_INVESTIGATION', updated_at = NOW()
WHERE  incident_no = 'INC-2026-0043';

-- Step 3. Try to verify it with no evidence 
--         Expected: Error Code 1644. Cannot verify incident: no evidence has been uploaded for it.
UPDATE incidents SET status = 'VERIFIED', updated_at = NOW()
WHERE  incident_no = 'INC-2026-0043';

-- Step 4. A police officer uploads evidence for the incident
INSERT INTO evidence (incident_id, uploaded_by, source_link, media_type, caption)
SELECT incident_id, 3, 'private/evidence/INC-2026-0043/photo_scene.jpg', 'image/jpeg', 'Scene photo'
FROM   incidents
WHERE  incident_no = 'INC-2026-0043';

-- Step 5. Verify again 
UPDATE incidents SET status = 'VERIFIED', updated_at = NOW()
WHERE  incident_no = 'INC-2026-0043';

-- OUTPUT: Final state
SELECT i.incident_no, i.status,
       (SELECT COUNT(*) FROM evidence e WHERE e.incident_id = i.incident_id) AS evidence_count
FROM   incidents i
WHERE  i.incident_no = 'INC-2026-0043';










-- 5.6 Views
