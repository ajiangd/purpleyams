CREATE ROLE IF NOT EXISTS
  'yams_dev_lead',
  'yams_dev_backend',
  'yams_dev_analyst',
  'yams_app_customer',
  'yams_app_admin';

GRANT ALL PRIVILEGES ON yamsmazing_cafes.* TO 'yams_dev_lead' WITH GRANT OPTION;

GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.* TO 'yams_dev_backend';
GRANT EXECUTE ON yamsmazing_cafes.* TO 'yams_dev_backend';
GRANT SHOW VIEW, TRIGGER ON yamsmazing_cafes.* TO 'yams_dev_backend';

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

GRANT SELECT ON yamsmazing_cafes.Cafes        TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Campus       TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Menu         TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.Drink        TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.FoodItem     TO 'yams_app_customer';
GRANT SELECT ON yamsmazing_cafes.CafeOverview TO 'yams_app_customer';
GRANT SELECT, INSERT, UPDATE ON yamsmazing_cafes.Customer TO 'yams_app_customer';
GRANT SELECT, INSERT         ON yamsmazing_cafes.Login    TO 'yams_app_customer';
GRANT UPDATE (Password)      ON yamsmazing_cafes.Login    TO 'yams_app_customer';
GRANT SELECT, INSERT, UPDATE, DELETE ON yamsmazing_cafes.Review           TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.Visited          TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.VisitedFavorites TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.WantToTry        TO 'yams_app_customer';
GRANT SELECT, INSERT, DELETE         ON yamsmazing_cafes.Follow           TO 'yams_app_customer';
GRANT EXECUTE ON PROCEDURE yamsmazing_cafes.DeleteCustomerAccount TO 'yams_app_customer';

GRANT 'yams_app_customer' TO 'yams_app_admin';
GRANT UPDATE (Rating, OperatingHrs, NumSeats, Wifi, Outlets) ON yamsmazing_cafes.Cafes TO 'yams_app_admin';
GRANT UPDATE (Price) ON yamsmazing_cafes.Drink    TO 'yams_app_admin';
GRANT UPDATE (Price) ON yamsmazing_cafes.FoodItem TO 'yams_app_admin';

CREATE USER IF NOT EXISTS 'yams_web'@'%'       IDENTIFIED BY 'CHANGE_ME_web_password';
CREATE USER IF NOT EXISTS 'yams_web_admin'@'%' IDENTIFIED BY 'CHANGE_ME_web_admin_password';
GRANT 'yams_app_customer' TO 'yams_web'@'%';
GRANT 'yams_app_admin'    TO 'yams_web_admin'@'%';
SET DEFAULT ROLE ALL TO 'yams_web'@'%', 'yams_web_admin'@'%';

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

REVOKE UPDATE ON yamsmazing_cafes.Review FROM 'yams_app_customer';
GRANT UPDATE (ReviewDescription) ON yamsmazing_cafes.Review TO 'yams_app_customer';

