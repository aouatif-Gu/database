

--Part 3:

--1. Domain constraints:

--1)
ALTER TABLE Student ADD CONSTRAINT chk_student_program
CHECK (program IN ('BSc','BEng','MSc','PhD'));
UPDATE Student SET program ='Diploma' WHERE pid =10;

--2)
ALTER TABLE Employee ADD CONSTRAINT chk_employee_position
CHECK (position IN ('dean','faculty','postdoc','secretary','technician','lab manager'));
UPDATE Employee SET position ='intern' WHERE pid =6;

--3)
ALTER TABLE ResearchProject ADD CONSTRAINT chk_project_status
CHECK (status IN ('Proposed','Active','Completed','Cancelled'));
UPDATE ResearchProject SET status ='Paused' WHERE code ='P2';

--4)
ALTER TABLE Participates ADD CONSTRAINT chk_participates_role
CHECK (role IN ('PI','Co-PI','Collaborator'));
INSERT INTO Participates VALUES (8,'P2','Advisor');

--5)
ALTER TABLE EquipmentUnit ADD CONSTRAINT chk_unit_status
CHECK (status IN ('inService','underMaintenance','outOfService','retired')) ;
UPDATE EquipmentUnit SET status ='Broken' WHERE serialNo ='U7';

--6)
ALTER TABLE Reservation ADD CONSTRAINT chk_reservation_status
CHECK (status IN ('pending','approved','rejected','Cancelled','Completed')) ;
UPDATE Reservation SET status ='Accepted' WHERE resId =7;

--7)
ALTER TABLE Maintenance ADD CONSTRAINT chk_maintenance_type
CHECK (type IN('preventive','corrective'));
UPDATE Maintenance SET type='cosmetic' WHERE serialNo='U1';

--8)
ALTER TABLE Maintenance ADD CONSTRAINT chk_maintenance_outcome
CHECK (outcome IN ('Resolved','FollowUpRequired','Unresolved'));
UPDATE Maintenance SET outcome='Maybe' WHERE serialNo='U6';

--9)
ALTER TABLE CalibrationRecord ADD CONSTRAINT chk_calibration_result
CHECK (result IN ('Pass','Adjusted','Fail'));
UPDATE CalibrationRecord SET result='OK' WHERE serialNo='U5';

--sanity constraints

--10)
ALTER TABLE Budget ADD CONSTRAINT chk_budget_amounts
CHECK (amountGranted>= 0 AND amountDisbursed >= 0);
UPDATE Budget SET amountDisbursed=-500 WHERE budgetLine='B2';

--11)
ALTER TABLE Budget ADD CONSTRAINT chk_budget_amounts
CHECK (amountGranted>= 0 AND amountDisbursed >= 0);
UPDATE Budget SET amountDisbursed=-500 WHERE budgetLine='B2';

--12)
ALTER TABLE Maintenance ADD CONSTRAINT chk_maintenance_cost
CHECK (cost >=0);
UPDATE Maintenance SET cost=-150 WHERE serialNo='U1';

--13)
ALTER TABLE Supplies ADD CONSTRAINT chk_supplies_price
CHECK (unitPrice >=0);
UPDATE Supplies SET unitPrice=-45 WHERE suppId=1 AND consId=1 AND
labId=1;

--14)
ALTER TABLE Stocks ADD CONSTRAINT chk_stock_quantity
CHECK (quantityOnHand>= 0) ;
UPDATE Stocks SET quantityOnHand=-3 WHERE labId=2 AND consId=1;

--15)
ALTER TABLE Consumable ADD CONSTRAINT chk_consumable_threshold
CHECK (reorderThreshold >=0) ;
UPDATE Consumable SET reorderThreshold=-1 WHERE consId=3;

--16)
ALTER TABLE Consumes ADD CONSTRAINT chk_consumes_quantity
CHECK (quantityUsed>0) ;
UPDATE Consumes SET quantityUsed=0 WHERE resId=1 AND labId=1 AND
consId=1;


--temporal sanity

--17)
ALTER TABLE Reservation ADD CONSTRAINT chk_reservation_period
CHECK (plannedEnd> plannedStart);
UPDATE Reservation SET plannedEnd=plannedStart WHERE resId=7;

--18)
ALTER TABLE Maintenance ADD CONSTRAINT chk_maintenance_period
CHECK (endTS>= startTS);
UPDATE Maintenance SET endTS='2026-10-01 08:00:00' WHERE serialNo='U6';

-- the conclusion is in the latex file 

