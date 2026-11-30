-- =====================================================================
-- YAMSmazing Cafes - database-level security (Milestone 4, Part 3)
-- Run AFTER 02_migration.sql as an admin user (Cloud SQL "root").
-- Replace every CHANGE_ME password before running.
-- Rename yams_dev_member1..4 to your teammates' names/NetIDs.
-- =====================================================================

-- ---------- Roles ----------
CREATE ROLE IF NOT EXISTS
  'yams_dev_lead',       -- developer: full control, incl. schema changes and grants
  'yams_dev_backend',    -- developer: read/write data, no schema changes, no access to passwords
  'yams_dev_analyst',    -- developer: read-only, no access to Login
  'yams_app_customer',   -- end user (student) through the web app
  'yams_app_admin';      -- end user (cafe/data admin) through the web app

-- ---------- Developers ----------
-- Lead: everything on this database only (not on other databases or the server).
GRANT ALL PRIVILEGES ON yamsmazing_cafes.* TO 'yams_dev_lead' WITH GRANT OPTION;

-- Backend developer: data manipulation on every table, no CREATE/ALTER/DROP.
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.* TO 'yams_dev_backend';
GRANT EXECUTE ON yamsmazing_cafes.* TO 'yams_dev_backend';
GRANT SHOW VIEW, TRIGGER ON yamsmazing_cafes.* TO 'yams_dev_backend';

-- Analyst: read-only on everything except the Login table (emails + password hashes).
GRANT SELECT ON yamsmazing_cafes.Cafes            TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Campus           TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Customer         TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Menu             TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Drink            TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.FoodItem         TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Review           TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Follow           TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.Visited          TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.VisitedFavorites TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.WantToTry        TO 'yams_dev_analyst';
GRANT SELECT ON yamsmazing_cafes.CafeOverview     TO 'yams_dev_analyst';

-- ---------- App: customer (student) ----------
-- Cafe catalog is read-only for customers.
GRANT SELECT ON yamsmazing_cafes.Cafes        TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Campus       TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Menu         TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Drink        TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.FoodItem     TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.CafeOverview TO 'yams_app_customer';
-- Accounts: sign up, log in, edit name, change password. No direct DELETE.
GRANT SELECT, INSERT, UPDATE ON yamsmazing_cafes.Customer TO 'yams_app_customer';
GRANT SELECT, INSERT         ON yamsmazing_cafes.Login    TO 'yams_app_customer';
GRANT UPDATE (Password)      ON yamsmazing_cafes.Login    TO 'yams_app_customer';  -- column-level
-- Personal activity.
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Review           TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.Visited          TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.VisitedFavorites TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.WantToTry        TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.Follow           TO 'yams_app_customer';
-- Account deletion only through the stored procedure.
GRANT EXECUTE ON PROCEDURE yamsmazing_cafes.DeleteCustomerAccount TO 'yams_app_customer';

-- ---------- App: admin ----------
-- Everything a customer can do ...
GRANT 'yams_app_customer' TO 'yams_app_admin';
-- ... plus editing cafe details (column-level, so CafeID/Name/Address/CampusID stay fixed)
GRANT UPDATE (Rating, OperatingHrs, NumSeats, Wifi, Outlets) ON yamsmazing_cafes.Cafes TO 'yams_app_admin';
-- ... and menu prices.
GRANT UPDATE (Price) ON yamsmazing_cafes.Drink    TO 'yams_app_admin';
GRANT UPDATE (Price) ON yamsmazing_cafes.FoodItem TO 'yams_app_admin';

-- ---------- Login accounts ----------
-- The web app connects with one of these two accounts depending on who is signed in.
CREATE USER IF NOT EXISTS 'yams_web'@'%'       IDENTIFIED BY 'CHANGE_ME_web_password';
CREATE USER IF NOT EXISTS 'yams_web_admin'@'%' IDENTIFIED BY 'CHANGE_ME_web_admin_password';
GRANT 'yams_app_customer' TO 'yams_web'@'%';
GRANT 'yams_app_admin'    TO 'yams_web_admin'@'%';
SET DEFAULT ROLE ALL TO 'yams_web'@'%', 'yams_web_admin'@'%';

-- One account per teammate.
CREATE USER IF NOT EXISTS 'yams_dev_member1'@'%' IDENTIFIED BY 'CHANGE_ME_1';
CREATE USER IF NOT EXISTS 'yams_dev_member2'@'%' IDENTIFIED BY 'CHANGE_ME_2';
CREATE USER IF NOT EXISTS 'yams_dev_member3'@'%' IDENTIFIED BY 'CHANGE_ME_3';
CREATE USER IF NOT EXISTS 'yams_dev_member4'@'%' IDENTIFIED BY 'CHANGE_ME_4';
GRANT 'yams_dev_lead'    TO 'yams_dev_member1'@'%';
GRANT 'yams_dev_backend' TO 'yams_dev_member2'@'%';
GRANT 'yams_dev_backend' TO 'yams_dev_member3'@'%';
GRANT 'yams_dev_analyst' TO 'yams_dev_member4'@'%';
SET DEFAULT ROLE ALL TO 'yams_dev_member1'@'%', 'yams_dev_member2'@'%',
                        'yams_dev_member3'@'%', 'yams_dev_member4'@'%';

-- ---------- REVOKE: tighten what was granted above ----------
-- Backend developers must not delete login records or change password hashes directly;
-- account removal goes through DeleteCustomerAccount.
-- (Database-level grants can't be partially revoked per table, so we swap the
--  database-wide DML grant for per-table grants and leave Login read-only.)
REVOKE SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.* FROM 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Cafes            TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Campus           TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Customer         TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Menu             TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Drink            TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.FoodItem         TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Review           TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Follow           TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Visited          TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.VisitedFavorites TO 'yams_dev_backend';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.WantToTry        TO 'yams_dev_backend';
GRANT SELECT                         ON yamsmazing_cafes.CafeOverview     TO 'yams_dev_backend';
GRANT SELECT                         ON yamsmazing_cafes.Login            TO 'yams_dev_backend';

-- Customers can write reviews but should not be able to rewrite which cafe/customer a review belongs to.
REVOKE UPDATE ON yamsmazing_cafes.Review FROM 'yams_app_customer';
GRANT UPDATE (ReviewDescription) ON yamsmazing_cafes.Review TO 'yams_app_customer';

-- ---------- Verify ----------
-- SHOW GRANTS FOR 'yams_web'@'%' USING 'yams_app_customer';
-- SHOW GRANTS FOR 'yams_web_admin'@'%' USING 'yams_app_admin';
-- SHOW GRANTS FOR 'yams_dev_member2'@'%' USING 'yams_dev_backend';
