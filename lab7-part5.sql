-- PART 5:
s
--1. Stored function 
DELIMITER //
CREATE FUNCTION availableUnits(mId INT)
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE n INT;
  SELECT COUNT(*) INTO n
  FROM EquipmentUnit
  WHERE modelId=mId AND status='InService';
  RETURN n;
END //
DELIMITER;

--2. Stored procedure with an OUT parameter :
DELIMITER //
CREATE PROCEDURE RestockLab (IN p_labId INT, IN p_consId INT,
                            IN p_qty DECIMAL (12 ,2) ,
                            OUT newQuantity DECIMAL (12 ,2) )
BEGIN
  IF p_qty IS NULL OR p_qty <= 0 THEN
    SIGNAL SQLSTATE '45000 '
      SET MESSAGE_TEXT = 'RestockLab : the quantity must be strictly
        positive ';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM Stocks
                WHERE labId=p_labId AND consId=p_consId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT='RestockLab:this laboratory has no stock of this
          consumable';
  END IF;
  UPDATE Stocks
  SET quantityOnHand=quantityOnHand + p_qty ,
      lastRestockDate=CURDATE()
  WHERE labId=p_labId AND consId=p_consId ;
  SELECT quantityOnHand INTO newQuantity
  FROM Stocks
  WHERE labId=p_labId AND consId=p_consId ;
END //
DELIMITER ;


-- 7. A schema change
--a) 
ALTER TABLE Consumable RENAME COLUMN name TO designation;
--answered in the latex file 

--b) the SQL used in order to make the program work again 
CREATE VIEW LaboratoryStockSummary AS
SELECT
    l.labId,
    l.name AS labName,
    s.consId,
    c.name AS consumableName,
    c.unitOfmeasure, 
    s.quantityOnHand,
    c.reorderThreshold,
    s.technicalPid,
    s.monitoringSince,
    CASE WHEN s.quantityOnHand <= c.reorderThreshold
    THEN 'LOW' ELSE 'OK' END AS stockLevel
FROM Laboratory l
LEFT JOIN Stocks s ON l.labId = s.labId
LEFT JOIN Consumable c ON s.consId = c.consId;

-- the comparison is done in the latex file

--c) is answered in the latex file 

--d) 
ALTER TABLE Consumable RENAME COLUMN designation TO name ;
CREATE OR REPLACE VIEW LaboratoryStockSummary AS
SELECT s.labId,
      l.name AS labName,
      s.consId,
      c.name AS consumableName,
      c.unitOfMeasure,
      s.quantityOnHand,
      c.reorderThreshold,
      s.technicalPid,
      s.monitoringSince,
CASE WHEN s.quantityOnHand<= c.reorderThreshold
THEN 'LOW' ELSE 'OK' END AS stockLevel
FROM Stocks s
JOIN Laboratory l ON l.labId = s.labId
JOIN Consumable c ON c.consId = s.consId ;




