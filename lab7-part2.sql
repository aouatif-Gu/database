                  



--PART 2

--1
DROP VIEW IF EXISTS UpcomingApprovedReservationsByLab;
CREATE VIEW UpcomingApprovedReservationsByLab AS
SELECT 
      l.name AS labName,
      l.labId,
      DATE(res.plannedStart) AS startingdate,
      COUNT(DISTINCT r.resId) AS numberofapprovedreservations
FROM Laboratory l
JOIN EquipmentUnit eu ON l.labId=eu.labId
JOIN Reserves r ON eu.serialNo=r.serialNo
JOIN Reservation res ON r.resId=res.resId
WHERE res.status='Approved' AND res.plannedStart>=CURRENT_TIMESTAMP AND res.plannedStart<CURRENT_TIMESTAMP+INTERVAL 14 DAY 
GROUP BY l.name,l.labId,DATE(res.plannedStart);
--2
DROP VIEW IF EXISTS EquipmentInventoryByLab;
CREATE VIEW EquipmentInventoryByLab AS
SELECT 
      l.labId,
      l.name AS labName,
      em.modelId,
      em.commercialName,
      em.category,
      COUNT(DISTINCT eu2.serialNo) AS totalnumberofequipment,
      (     
        SELECT COUNT(*)
        FROM EquipmentUnit eu
        WHERE eu.labId=l.labId
        AND eu.modelId=em.modelId
         AND eu.status='InService'
      )  AS inServiceUnits,
      (
       SELECT COUNT(*)
       FROM EquipmentUnit eu1
       WHERE eu1.labId=l.labId
       AND eu1.modelId=em.modelId
       AND eu.status='UnderMaintenance'
      )   AS underMaintenanceUnits
FROM Laboratory l
JOIN EquipmentUnit eu2 ON l.labId=eu2.labId
JOIN EquipmentModel em ON em.modelId=eu2.modelId
GROUP BY  l.labId,  l.name , em.modelId,
      em.commercialName,
      em.category;
--3
DROP VIEW IF EXISTS PersonReservationSummary;
CREATE VIEW  PersonReservationSummary AS
SELECT    p.firstName,p.lastName,p.pid,COUNT(r.resId) AS total,
          (  
            SELECT COUNT(*)
            FROM Reservation r1
            WHERE r1.madeByPid=p.pid AND r1.status='Approved'
          )  AS approvedReservations,
          (  
            SELECT COUNT(*)
            FROM Reservation r2
            WHERE r2.madeByPid=p.pid AND r2.status='Pending'
          )  AS pendingReservations,
          (  
            SELECT COUNT(*)
            FROM Reservation r3
            WHERE r3.madeByPid=p.pid AND r3.status='cancelled'
          )  AS cancelledReservations,
FROM Person p
LEFT JOIN Reservation r ON r.madeByPid=p.pid
GROUP BY p.firstName,p.lastName,p.pid;
--4
DROP VIEW IF EXISTS ProjectReservationSummary;
CREATE VIEW   ProjectReservationSummary AS 
SELECT r.code,r.title,r.status,COUNT(re.resId) AS total,
      (
          SELECT COUNT(*)
          FROM Rservation r1
          WHERE r1.projectCode=r.code AND r1.status='Approved'
      )  AS sum1,
      (
          SELECT MIN(res.plannedStart)
          FROM Reservation res
          WHERE res.projectCode=r.code
          AND res.plannedStart> CURRENT_TIMESTAMP
          AND res.status='Approved'

      )   AS nextApprovedReservation
      FROM ResearchProject r 
      LEFT JOIN Reservation re ON r.code=re.projectCode
      GROUP BY r.code,r.title,r.status;
--5
DROP VIEW IF EXISTS LaboratoryStockSummary; 
CREATE VIEW  LaboratoryStockSummary AS 
SELECT 
     l.labId,
     l.name AS labName,
     s.consId,
     c.name AS consumableName,
     c.unitOfmeasure,
     s.quantityOnHand,
     c.reorderThreshold,
     s.technicalPid,
     s.monitoringSince
     IF(s.quantityOnHand<=c.reorderThreshold,'LOW','OK') AS stockLevel
FROM Stocks s
JOIN  Laboratory l ON l.labId=s.labId
JOIN Consummable c ON s.consId=c.consId;
--1
SELECT * FROM UpcomingApprovedReservationsByLab;
--2 
SELECT 
     labId,
     labName,
     modelId,
     commercialName,
     category,
     totalnumberofequipment,
     inServiceUnits,
     underMaintenanceUnits
FROM EquipmentInventoryByLab
ORDER BY labId,modelId;
--3
SELECT 
    pid,
    firstName,
    lastName,
    total,
    approvedReservations,
    pendingReservations,
    cancelledReservations
FROM PersonReservationSummary
ORDER BY pid;
--4
SELECT code,
       title,
       status,
       total,
       sum1,
       nextApprovedReservation
FROM ProjectReservationSummary
ORDER BY code;
--5
SELECT labId,
       labName,
       consId,
       consumableName,
       unitOfmeasure,
       quantityOnHand,
       reorderThreshold,
       technicalPid,
       monitoringSince
FROM LaboratoryStockSummary
ORDER BY labId,consId; 



