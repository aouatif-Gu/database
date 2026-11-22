--PART 4

-- 1. 
DELIMITER //

CREATE TRIGGER participates_trigInsert
BEFORE INSERT ON Participates
FOR EACH ROW
BEGIN
    IF NEW.pid IN (SELECT pid FROM Administrative) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Administrative staff cannot participate in research projects.';
    END IF;

    IF NEW.role IN ('PI', 'Co-PI') AND NEW.pid NOT IN (SELECT pid FROM Academic) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A PI or Co-PI must be an Academic employee.';
    END IF;

    IF NEW.role = 'PI' AND EXISTS (
        SELECT pid FROM Participates
        WHERE projectCode = NEW.projectCode AND role = 'PI' AND pid <> NEW.pid
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'That role is already occupied.';
    END IF;

    IF NEW.role = 'Co-PI' AND EXISTS (
        SELECT pid FROM Participates
        WHERE projectCode = NEW.projectCode AND role = 'Co-PI' AND pid <> NEW.pid
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'That role is already occupied.';
    END IF;
END //

CREATE TRIGGER participates_trigUpdate
BEFORE UPDATE ON Participates
FOR EACH ROW
BEGIN
    IF NEW.pid IN (SELECT pid FROM Administrative) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Administrative staff cannot participate in research projects.';
    END IF;

    IF NEW.role IN ('PI', 'Co-PI') AND NEW.pid NOT IN (SELECT pid FROM Academic) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A PI or Co-PI must be an Academic employee.';
    END IF;

    IF NEW.role = 'PI' AND EXISTS (
        SELECT pid FROM Participates
        WHERE projectCode = NEW.projectCode AND role = 'PI' AND pid <> OLD.pid
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'That role is already occupied.';
    END IF;

    IF NEW.role = 'Co-PI' AND EXISTS (
        SELECT pid FROM Participates
        WHERE projectCode = NEW.projectCode AND role = 'Co-PI' AND pid <> OLD.pid
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'That role is already occupied.';
    END IF;
END //

-- 2-a. No double booking of an equipment unit (EQ7)
CREATE TRIGGER Reserves_trigg
BEFORE INSERT ON Reserves
FOR EACH ROW
BEGIN
    DECLARE startdate TIMESTAMP;
    DECLARE enddate TIMESTAMP;

    SELECT plannedStart, plannedEnd
    INTO startdate, enddate
    FROM Reservation
    WHERE resId = NEW.resId;

    IF NEW.resId IN (SELECT resId FROM Reservation WHERE status = 'Approved') THEN
        IF EXISTS (
            SELECT r.resId
            FROM Reserves r
            INNER JOIN Reservation res ON r.resId = res.resId
            WHERE r.serialNo = NEW.serialNo
              AND res.status = 'Approved'
              AND res.resId <> NEW.resId
              AND startdate < res.plannedEnd
              AND enddate > res.plannedStart
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Equipment Unit is already booked in an overlapping approved reservation.';
        END IF;
    END IF;
END //

-- 2-b.
CREATE TRIGGER Reservation_trigg
BEFORE UPDATE ON Reservation
FOR EACH ROW
BEGIN
    IF NEW.status = 'Approved' THEN
        IF EXISTS (
            SELECT r_one.serialNo
            FROM Reserves r_one
            INNER JOIN Reserves r_two ON r_one.serialNo = r_two.serialNo
            INNER JOIN Reservation res ON r_two.resId = res.resId
            WHERE r_one.resId = NEW.resId
              AND res.status = 'Approved'
              AND res.resId <> NEW.resId
              AND NEW.plannedStart < res.plannedEnd
              AND NEW.plannedEnd > res.plannedStart
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Overlapping approved reservation exists. You must reschedule.';
        END IF;
    END IF;
END //

-- 3. 
CREATE TRIGGER Reserves_Cert_trigg
BEFORE INSERT ON Reserves
FOR EACH ROW
BEGIN
    DECLARE c_pid INT;
    DECLARE startdate TIMESTAMP;
    DECLARE c_modelId VARCHAR(50);

    SELECT madeById, plannedStart
    INTO c_pid, startdate
    FROM Reservation
    WHERE resId = NEW.resId;

    SELECT modelId
    INTO c_modelId
    FROM EquipmentUnit
    WHERE serialNo = NEW.serialNo;

    IF EXISTS (
        SELECT req.certCode
        FROM Requires req
        WHERE req.modelId = c_modelId
          AND NOT EXISTS (
              SELECT h.certCode
              FROM Holds h
              WHERE h.pid = c_pid
                AND h.certCode = req.certCode
                AND h.expirationDate >= DATE(startdate)
          )
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Person does not hold all required valid certifications for this equipment model.';
    END IF;
END //

-- 4-a. 
CREATE TRIGGER consumes_validate_trigg
BEFORE INSERT ON Consumes
FOR EACH ROW
BEGIN
    DECLARE qtyOnHand INT;

    IF NEW.quantityUsed <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'quantityUsed must be positive.';
    END IF;

    SELECT quantityOnHand
    INTO qtyOnHand
    FROM Stocks
    WHERE labId = NEW.labId AND consId = NEW.consId;

    IF qtyOnHand IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No stock found for this consumable in this laboratory.';
    END IF;

    IF NEW.quantityUsed > qtyOnHand THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Not enough stock available in the laboratory.';
    END IF;
END //

-- 4-b. 
CREATE TRIGGER consumes_update_stock_trigg
AFTER INSERT ON Consumes
FOR EACH ROW
BEGIN
    UPDATE Stocks
    SET quantityOnHand = quantityOnHand - NEW.quantityUsed
    WHERE labId = NEW.labId AND consId = NEW.consId;
END //

-- 5-a. 
CREATE TRIGGER maintenance_insert_trigg
AFTER INSERT ON Maintenance
FOR EACH ROW
BEGIN
    UPDATE EquipmentUnit
    SET status = 'UnderMaintenance'
    WHERE serialNo = NEW.serialNo;
END //

-- 5-b. 
CREATE TRIGGER maintenance_update_trigg
AFTER UPDATE ON Maintenance
FOR EACH ROW
BEGIN
    IF (OLD.outcome IS NULL OR OLD.outcome <> 'Resolved') AND NEW.outcome = 'Resolved' THEN
        UPDATE EquipmentUnit
        SET status = 'InService'
        WHERE serialNo = NEW.serialNo;
    END IF;
END //

-- 6-a. 
CREATE TRIGGER reject_employee
BEFORE INSERT ON Student
FOR EACH ROW
BEGIN
    IF NEW.pid IN (SELECT pid FROM Employee) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'This person is already an employee and cannot be inserted as a student.';
    END IF;
END //

-- 6-b. 
CREATE TRIGGER supervise_faculty
BEFORE INSERT ON Faculty
FOR EACH ROW
BEGIN
    DECLARE supervisor_id INT;

    SELECT supervisorPid
    INTO supervisor_id
    FROM Employee
    WHERE pid = NEW.pid;

    IF supervisor_id IS NULL OR supervisor_id NOT IN (SELECT pid FROM Employee WHERE position = 'dean') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Faculty member must report to the dean.';
    END IF;
END //

CREATE TRIGGER supervise_administrative
BEFORE INSERT ON Administrative
FOR EACH ROW
BEGIN
    DECLARE supervisor_id INT;

    SELECT supervisorPid
    INTO supervisor_id
    FROM Employee
    WHERE pid = NEW.pid;

    IF supervisor_id IS NULL OR supervisor_id NOT IN (SELECT pid FROM Employee WHERE position = 'dean') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Administrative member must report to the dean.';
    END IF;
END //

-- 6-a + 6-c 
CREATE TRIGGER employee_before_insert_trigg
BEFORE INSERT ON Employee
FOR EACH ROW
BEGIN
    IF NEW.pid IN (SELECT pid FROM Student) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'This person is already a student and cannot be inserted as an employee.';
    END IF;

    IF NEW.position = 'dean' AND NEW.supervisorPid IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The dean cannot have a supervisor.';
    END IF;
END //

-- 6-b + 6-c 
CREATE TRIGGER employee_before_update_trigg
BEFORE UPDATE ON Employee
FOR EACH ROW
BEGIN
    IF NEW.position = 'dean' AND NEW.supervisorPid IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The dean cannot have a supervisor.';
    END IF;

    IF (NEW.pid IN (SELECT pid FROM Faculty) OR NEW.pid IN (SELECT pid FROM Administrative)) THEN
        IF NEW.supervisorPid IS NULL OR NEW.supervisorPid NOT IN (SELECT pid FROM Employee WHERE position = 'dean') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Faculty and Administrative members must report to the dean.';
        END IF;
    END IF;
END //

DELIMITER ;
