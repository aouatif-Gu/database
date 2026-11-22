
--PART 1

--1
SELECT p1.firstName AS employeeFirstName,p1.lastName AS employeeLastName,p2.firstName AS supervisorFirstName,p2.lastName AS supervisorLastName
FROM Employee e1
JOIN Person p1 ON e1.pid=p1.pid
LEFT JOIN Employee e2 ON e1.supervisorPid=e2.pid
LEFT JOIN Person p2 ON e2.pid=p2.pid;
--2
SELECT p.firstName,p.lastName,r.resId
FROM Reservation r 
LEFT JOIN Person p ON p.pid=r.approverPid;
--3
SELECT e1.serialNo,e2.serialNo
FROM EquipmentUnit e1,EquipmentUnit e2
WHERE e1.modelId=e2.modelId AND e1.labId!=e2.labId AND e1.serialNo<e2.serialNo;
--4
SELECT em.modelId,em.commercialName,COUNT(eu.serialNo) AS count
FROM EquipmentModel em
LEFT JOIN EquipmentUnit ON eu.modelId=em.modelId
GROUP BY em.modelId,em.commercialName;
--5
SELECT u1.labId,u1.serialNo,u1.purchaseCost
FROM EquipmentUnit u1
WHERE u1.purchaseCost=(
    SELECT MAX(u2.purchaseCost)
    FROM EquipmentUnit u2
    WHERE u2.labId=u1.labId
)
--6
SELECT Sum(s1.quantityOnHand) AS sum1 ,s1.labId
FROM Stocks s1
GROUP BY s1.labId
HAVING sum1<(SELECT AVG(total)
             FROM (SELECT sum(s2.quantityOnHand) AS total
                   FROM Stocks s2
                   GROUP BY s2.labId) AS s);
--7
SELECT c.consId,c.name
FROM Consumable c 
JOIN Stocks s  ON c.consId=s.consId
GROUP BY c.consId,c.name
HAVING COUNT(DISTINCT s.labId)=(SELECT COUNT(*) FROM Laboratory) ;



