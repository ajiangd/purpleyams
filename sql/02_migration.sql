USE yamsmazing_cafes;

SET FOREIGN_KEY_CHECKS = 0;
ALTER TABLE Customer MODIFY CustomerID INT NOT NULL AUTO_INCREMENT;
ALTER TABLE Login    MODIFY LoginID    INT NOT NULL AUTO_INCREMENT;
SET FOREIGN_KEY_CHECKS = 1;

DELETE FROM Review WHERE ReviewID = 12;
DELETE w FROM WantToTry w
JOIN Visited v ON v.CustomerID = w.CustomerID AND v.CafeID = w.CafeID;

DROP PROCEDURE IF EXISTS _drop_if_exists;
DELIMITER //
CREATE PROCEDURE _drop_if_exists()
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
             WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_NAME = 'uq_login_email') THEN
    ALTER TABLE Login DROP INDEX uq_login_email;
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
             WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_NAME = 'uq_login_customer') THEN
    ALTER TABLE Login DROP INDEX uq_login_customer;
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
             WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_NAME = 'uq_review_cafe_customer') THEN
    ALTER TABLE Review DROP INDEX uq_review_cafe_customer;
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
             WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_NAME = 'CheckNoSelfFollow') THEN
    ALTER TABLE Follow DROP CHECK CheckNoSelfFollow;
  END IF;
END //
DELIMITER ;
CALL _drop_if_exists();
DROP PROCEDURE _drop_if_exists;

ALTER TABLE Login  ADD CONSTRAINT uq_login_email          UNIQUE (Email);
ALTER TABLE Login  ADD CONSTRAINT uq_login_customer       UNIQUE (CustomerID);
ALTER TABLE Review ADD CONSTRAINT uq_review_cafe_customer UNIQUE (CafeID, CustomerID);
ALTER TABLE Follow ADD CONSTRAINT CheckNoSelfFollow       CHECK (FollowerID <> FollowingID);

DROP TRIGGER IF EXISTS BlockWantToTryIfVisited;
DROP TRIGGER IF EXISTS RequireVisitBeforeFavorite;
DROP TRIGGER IF EXISTS RemoveFavoriteWhenUnvisited;

DELIMITER //
CREATE TRIGGER BlockWantToTryIfVisited
BEFORE INSERT ON WantToTry
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM Visited
             WHERE CustomerID = NEW.CustomerID AND CafeID = NEW.CafeID) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'You already visited this cafe, so it cannot go on your want-to-try list.';
  END IF;
END //

CREATE TRIGGER RequireVisitBeforeFavorite
BEFORE INSERT ON VisitedFavorites
FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM Visited
                 WHERE CustomerID = NEW.CustomerID AND CafeID = NEW.CafeID) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Mark this cafe as visited before adding it to favorites.';
  END IF;
END //

CREATE TRIGGER RemoveFavoriteWhenUnvisited
AFTER DELETE ON Visited
FOR EACH ROW
BEGIN
  DELETE FROM VisitedFavorites
  WHERE CustomerID = OLD.CustomerID AND CafeID = OLD.CafeID;
END //
DELIMITER ;

CREATE OR REPLACE VIEW CafeOverview AS
SELECT c.CafeID,
       c.CampusID,
       cp.Name AS CampusName,
       c.Name,
       c.Rating,
       c.Address,
       c.Wifi,
       c.Outlets,
       c.NumSeats,
       c.OperatingHrs,
       (SELECT MIN(d.Price) FROM Menu m JOIN Drink d ON d.MenuID = m.MenuID
         WHERE m.CafeID = c.CafeID)                                        AS MinDrinkPrice,
       (SELECT COUNT(*) FROM Review r WHERE r.CafeID = c.CafeID)           AS ReviewCount,
       EXISTS (SELECT 1 FROM Menu m JOIN FoodItem f ON f.MenuID = m.MenuID
                WHERE m.CafeID = c.CafeID AND f.Vegan = 1)                 AS HasVegan
FROM Cafes c
LEFT JOIN Campus cp ON cp.CampusID = c.CampusID;

DROP PROCEDURE IF EXISTS DeleteCustomerAccount;
DELIMITER //
CREATE PROCEDURE DeleteCustomerAccount(IN p_customer_id INT)
SQL SECURITY DEFINER
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
    DELETE FROM Follow           WHERE FollowerID = p_customer_id OR FollowingID = p_customer_id;
    DELETE FROM Review           WHERE CustomerID = p_customer_id;
    DELETE FROM VisitedFavorites WHERE CustomerID = p_customer_id;
    DELETE FROM WantToTry        WHERE CustomerID = p_customer_id;
    DELETE FROM Visited          WHERE CustomerID = p_customer_id;
    DELETE FROM Login            WHERE CustomerID = p_customer_id;
    DELETE FROM Customer         WHERE CustomerID = p_customer_id;
  COMMIT;
END //
DELIMITER ;
