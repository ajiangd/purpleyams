-- =====================================================================
-- YAMSmazing Cafes - Milestone 4 migration
-- Run AFTER 01_schema_and_data.sql, as an admin user (e.g. root).
-- Adds the integrity rules, triggers, view and stored procedure the app uses.
-- Safe to re-run.
-- =====================================================================
USE yamsmazing_cafes;

-- 1) Let MySQL generate new IDs for sign-ups (safe under concurrent sign-ups).
SET FOREIGN_KEY_CHECKS = 0;
ALTER TABLE Customer MODIFY CustomerID INT NOT NULL AUTO_INCREMENT;
ALTER TABLE Login    MODIFY LoginID    INT NOT NULL AUTO_INCREMENT;
SET FOREIGN_KEY_CHECKS = 1;

-- 2) Clean up data that breaks the business rules.
--    Review 12 is an exact duplicate of review 11.
DELETE FROM Review WHERE ReviewID = 12;
--    A visited cafe cannot also be on that customer's want-to-try list.
DELETE w FROM WantToTry w
JOIN Visited v ON v.CustomerID = w.CustomerID AND v.CafeID = w.CafeID;

-- 3) Constraints (dropped first so the script can be re-run).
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

ALTER TABLE Login  ADD CONSTRAINT uq_login_email          UNIQUE (Email);        -- one account per email
ALTER TABLE Login  ADD CONSTRAINT uq_login_customer       UNIQUE (CustomerID);   -- one login per customer
ALTER TABLE Review ADD CONSTRAINT uq_review_cafe_customer UNIQUE (CafeID, CustomerID); -- one review per cafe per customer
ALTER TABLE Follow ADD CONSTRAINT CheckNoSelfFollow       CHECK (FollowerID <> FollowingID); -- cannot follow yourself

-- 4) Triggers that enforce the business rules.
--    (RemoveFromWantToTry from Milestone 3 already exists: visiting a cafe removes it from WantToTry.)
DROP TRIGGER IF EXISTS BlockWantToTryIfVisited;
DROP TRIGGER IF EXISTS RequireVisitBeforeFavorite;
DROP TRIGGER IF EXISTS RemoveFavoriteWhenUnvisited;

DELIMITER //
-- A cafe the customer already visited cannot be added to WantToTry.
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

-- A cafe can be saved as a favorite only if the customer visited it.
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

-- Un-marking a visit also removes the cafe from favorites.
CREATE TRIGGER RemoveFavoriteWhenUnvisited
AFTER DELETE ON Visited
FOR EACH ROW
BEGIN
  DELETE FROM VisitedFavorites
  WHERE CustomerID = OLD.CustomerID AND CafeID = OLD.CafeID;
END //
DELIMITER ;

-- 5) View used by the Explore and Home pages.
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

-- 6) Stored procedure: delete an account and all of its data in one transaction.
--    The app's database user may EXECUTE this but has no DELETE privilege on Customer/Login.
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
