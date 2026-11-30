-- MySQL dump 10.13  Distrib 8.4.11, for Linux (x86_64)
--
-- Host: 127.0.0.1    Database: mysql
-- ------------------------------------------------------
-- Server version	8.4.11-google

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `yamsmazing_cafes`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `yamsmazing_cafes` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `yamsmazing_cafes`;

--
-- Table structure for table `Cafes`
--

DROP TABLE IF EXISTS `Cafes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Cafes` (
  `CafeID` int NOT NULL,
  `CampusID` int DEFAULT NULL,
  `Name` varchar(255) DEFAULT NULL,
  `Rating` decimal(3,2) DEFAULT NULL,
  `Address` varchar(255) DEFAULT NULL,
  `Wifi` tinyint(1) DEFAULT NULL,
  `NumSeats` int DEFAULT NULL,
  `OperatingHrs` varchar(255) DEFAULT NULL,
  `Outlets` tinyint(1) DEFAULT NULL,
  PRIMARY KEY (`CafeID`),
  KEY `CampusID` (`CampusID`),
  CONSTRAINT `Cafes_ibfk_1` FOREIGN KEY (`CampusID`) REFERENCES `Campus` (`CampusID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Cafes`
--

LOCK TABLES `Cafes` WRITE;
/*!40000 ALTER TABLE `Cafes` DISABLE KEYS */;
INSERT INTO `Cafes` VALUES
(1, 1, 'Peets Coffee', NULL, '60 Washington Square South, New York, NY 10012', 1, 20, '7:00 AM - 8:00 PM', 1),
(2, 1, 'Starbucks', NULL, '45 W 4th Street, New York, NY 10012', 1, 15, '7:00 AM - 9:00 PM', 1),
(3, 1, 'Irving Farm Coffee', 3.00, '78 W 3rd Street, New York, NY 10012', 1, 25, '7:00 AM - 6:00 PM', 1),
(4, 1, 'Colomba Bakery', 4.50, '29 Waverly Place, New York, NY 10003', 1, 18, '8:00 AM - 5:00 PM', 0),
(5, 1, 'Stumptown Coffee Roasters', 4.10, '30 W 8th Street, New York, NY 10011', 1, 30, '7:00 AM - 7:00 PM', 1),
(6, 1, 'Third Rail Coffee', 4.20, '240 Sullivan Street, New York, NY 10012', 1, 12, '7:00 AM - 6:00 PM', 0),
(7, 1, 'Think Coffee', 3.30, '248 Mercer Street, New York, NY 10012', 1, 35, '7:00 AM - 8:00 PM', 1),
(8, 1, 'Madman Espresso', 4.50, '54 University Place, New York, NY 10003', 1, 10, '7:00 AM - 5:00 PM', 1),
(9, 1, 'Whistle and Fizz', 4.80, '254 Greene Street, New York, NY 10003', 1, 15, '8:00 AM - 7:00 PM', 0),
(10, 1, 'Joe Coffee Company', 4.30, '550 LaGuardia Place, New York, NY 10012', 1, 20, '7:00 AM - 6:00 PM', 1),
(11, 2, 'Blank Street Coffee', 4.00, '2 MetroTech Center, Brooklyn, NY 11201', 1, 12, '7:00 AM - 7:00 PM', 1),
(12, 2, 'Starbucks MetroTech', 2.30, '6 MetroTech Center, Brooklyn, NY 11201', 1, 20, '6:00 AM - 8:00 PM', 1),
(13, 2, 'Pret A Manger', 3.30, '2 MetroTech Center, Brooklyn, NY 11201', 1, 10, '7:00 AM - 7:00 PM', 0),
(14, 2, 'Qahwah Time', 4.70, '66 Court Street, Brooklyn, NY 11201', 1, 25, '8:00 AM - 10:00 PM', 1),
(15, 2, 'Devocion', 4.20, '276 Livingston Street, Brooklyn, NY 11201', 1, 30, '8:00 AM - 6:00 PM', 1),
(16, 2, 'Yohevet Coffee Shop', 4.00, '367 Jay Street, Brooklyn, NY 11201', 0, 10, '8:00 AM - 5:00 PM', 0),
(17, 2, 'White Noise Coffee', 4.20, '57 Smith Street, Brooklyn, NY 11201', 1, 15, '7:00 AM - 6:00 PM', 1);
/*!40000 ALTER TABLE `Cafes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Campus`
--

DROP TABLE IF EXISTS `Campus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Campus` (
  `CampusID` int NOT NULL,
  `Name` varchar(255) DEFAULT NULL,
  `Address` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`CampusID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Campus`
--

LOCK TABLES `Campus` WRITE;
/*!40000 ALTER TABLE `Campus` DISABLE KEYS */;
INSERT INTO `Campus` VALUES
(1, 'NYU Washington Square Campus', '70 Washington Square South, New York, NY 10012'),
(2, 'NYU Tandon School of Engineering', '6 MetroTech Center, Brooklyn, NY 11201');
/*!40000 ALTER TABLE `Campus` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Customer`
--

DROP TABLE IF EXISTS `Customer`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Customer` (
  `CustomerID` int NOT NULL,
  `Name` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`CustomerID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Customer`
--

LOCK TABLES `Customer` WRITE;
/*!40000 ALTER TABLE `Customer` DISABLE KEYS */;
INSERT INTO `Customer` VALUES
(1, 'Alex M.'),
(2, 'Jamie Lee'),
(3, 'Taylor Smith'),
(4, 'Jordan Davis'),
(5, 'Casey Brown'),
(6, 'Riley Wilson'),
(7, 'Sam Johnson'),
(8, 'Morgan Chen'),
(9, 'Avery Patel'),
(10, 'Cameron Garcia');
/*!40000 ALTER TABLE `Customer` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Drink`
--

DROP TABLE IF EXISTS `Drink`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Drink` (
  `DrinkID` int NOT NULL,
  `MenuID` int DEFAULT NULL,
  `Temperature` varchar(50) DEFAULT NULL,
  `Flavor` varchar(100) DEFAULT NULL,
  `Price` decimal(8,2) DEFAULT NULL,
  `Type` varchar(100) DEFAULT NULL,
  `Size` varchar(50) DEFAULT NULL,
  PRIMARY KEY (`DrinkID`),
  KEY `MenuID` (`MenuID`),
  CONSTRAINT `Drink_ibfk_1` FOREIGN KEY (`MenuID`) REFERENCES `Menu` (`MenuID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Drink`
--

LOCK TABLES `Drink` WRITE;
/*!40000 ALTER TABLE `Drink` DISABLE KEYS */;
INSERT INTO `Drink` VALUES
(1, 1, 'Hot', 'Vanilla', 4.50, 'Latte', 'Medium'),
(2, 2, 'Cold', 'Caramel', 5.25, 'Iced Coffee', 'Large'),
(3, 3, 'Hot', 'Mocha', 5.00, 'Latte', 'Medium'),
(4, 4, 'Cold', 'Strawberry', 5.50, 'Tea', 'Large'),
(5, 5, 'Hot', 'Original', 3.75, 'Drip Coffee', 'Small'),
(6, 6, 'Cold', 'Vanilla', 5.00, 'Cold Brew', 'Medium'),
(7, 7, 'Hot', 'Hazelnut', 4.75, 'Latte', 'Medium'),
(8, 8, 'Cold', 'Matcha', 5.75, 'Matcha Latte', 'Large'),
(9, 9, 'Hot', 'Original', 3.50, 'Americano', 'Small'),
(10, 10, 'Cold', 'Caramel', 5.25, 'Iced Latte', 'Large'),
(11, 11, 'Hot', 'Vanilla', 4.50, 'Latte', 'Medium'),
(12, 12, 'Cold', 'Original', 4.25, 'Cold Brew', 'Medium'),
(13, 13, 'Hot', 'Mocha', 5.25, 'Mocha Latte', 'Large'),
(14, 14, 'Cold', 'Mango', 5.50, 'Fruit Tea', 'Large'),
(15, 15, 'Hot', 'Original', 4.00, 'Drip Coffee', 'Medium'),
(16, 16, 'Cold', 'Matcha', 5.75, 'Matcha Latte', 'Large'),
(17, 17, 'Hot', 'Caramel', 5.00, 'Latte', 'Medium');
/*!40000 ALTER TABLE `Drink` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Follow`
--

DROP TABLE IF EXISTS `Follow`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Follow` (
  `FollowerID` int NOT NULL,
  `FollowingID` int NOT NULL,
  `FollowDate` date DEFAULT NULL,
  PRIMARY KEY (`FollowerID`,`FollowingID`),
  KEY `FollowingID` (`FollowingID`),
  CONSTRAINT `Follow_ibfk_1` FOREIGN KEY (`FollowerID`) REFERENCES `Customer` (`CustomerID`),
  CONSTRAINT `Follow_ibfk_2` FOREIGN KEY (`FollowingID`) REFERENCES `Customer` (`CustomerID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Follow`
--

LOCK TABLES `Follow` WRITE;
/*!40000 ALTER TABLE `Follow` DISABLE KEYS */;
INSERT INTO `Follow` VALUES
(1, 2, '2026-10-01'),
(2, 3, '2026-10-02'),
(3, 4, '2026-10-03'),
(4, 5, '2026-10-04'),
(5, 6, '2026-10-05'),
(6, 7, '2026-10-06'),
(7, 8, '2026-10-07'),
(8, 9, '2026-10-08'),
(9, 10, '2026-10-09');
/*!40000 ALTER TABLE `Follow` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `FoodItem`
--

DROP TABLE IF EXISTS `FoodItem`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `FoodItem` (
  `FoodID` int NOT NULL,
  `MenuID` int DEFAULT NULL,
  `Name` varchar(255) DEFAULT NULL,
  `Price` decimal(8,2) DEFAULT NULL,
  `Vegetarian` tinyint(1) DEFAULT NULL,
  `Vegan` tinyint(1) DEFAULT NULL,
  PRIMARY KEY (`FoodID`),
  KEY `MenuID` (`MenuID`),
  CONSTRAINT `FoodItem_ibfk_1` FOREIGN KEY (`MenuID`) REFERENCES `Menu` (`MenuID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `FoodItem`
--

LOCK TABLES `FoodItem` WRITE;
/*!40000 ALTER TABLE `FoodItem` DISABLE KEYS */;
INSERT INTO `FoodItem` VALUES
(1, 1, 'Butter Croissant', 3.50, 1, 0),
(2, 2, 'Blueberry Muffin', 3.75, 1, 0),
(3, 3, 'Chocolate Croissant', 4.00, 1, 0),
(4, 4, 'Avocado Toast', 7.50, 1, 1),
(5, 5, 'Banana Bread', 3.50, 1, 0),
(6, 6, 'Chocolate Chip Cookie', 3.00, 1, 0),
(7, 7, 'Bagel with Cream Cheese', 4.50, 1, 0),
(8, 8, 'Vegan Brownie', 4.00, 1, 1),
(9, 9, 'Cinnamon Roll', 4.25, 1, 0),
(10, 10, 'Oatmeal', 4.50, 1, 1),
(11, 11, 'Blueberry Scone', 3.75, 1, 0),
(12, 12, 'Chocolate Muffin', 3.50, 1, 0),
(13, 13, 'Vegan Cookie', 3.25, 1, 1),
(14, 14, 'Fruit Salad', 5.00, 1, 1),
(15, 15, 'Plain Croissant', 3.50, 1, 0),
(16, 16, 'Vegan Banana Bread', 3.75, 1, 1),
(17, 17, 'Cheese Danish', 4.25, 1, 0);
/*!40000 ALTER TABLE `FoodItem` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Login`
--

DROP TABLE IF EXISTS `Login`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Login` (
  `LoginID` int NOT NULL,
  `CustomerID` int DEFAULT NULL,
  `Email` varchar(255) DEFAULT NULL,
  `Password` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`LoginID`),
  KEY `CustomerID` (`CustomerID`),
  CONSTRAINT `Login_ibfk_1` FOREIGN KEY (`CustomerID`) REFERENCES `Customer` (`CustomerID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Login`
--

LOCK TABLES `Login` WRITE;
/*!40000 ALTER TABLE `Login` DISABLE KEYS */;
INSERT INTO `Login` VALUES
(1, 1, 'student1@example.com', 'password123'),
(2, 2, 'student2@example.com', 'password234'),
(3, 3, 'student3@example.com', 'password345'),
(4, 4, 'student4@example.com', 'password456'),
(5, 5, 'student5@example.com', 'password567'),
(6, 6, 'student6@example.com', 'password678'),
(7, 7, 'student7@example.com', 'password789'),
(8, 8, 'student8@example.com', 'password890'),
(9, 9, 'student9@example.com', 'password901'),
(10, 10, 'student10@example.com', 'password012');
/*!40000 ALTER TABLE `Login` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Menu`
--

DROP TABLE IF EXISTS `Menu`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Menu` (
  `MenuID` int NOT NULL,
  `CafeID` int DEFAULT NULL,
  PRIMARY KEY (`MenuID`),
  KEY `CafeID` (`CafeID`),
  CONSTRAINT `Menu_ibfk_1` FOREIGN KEY (`CafeID`) REFERENCES `Cafes` (`CafeID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Menu`
--

LOCK TABLES `Menu` WRITE;
/*!40000 ALTER TABLE `Menu` DISABLE KEYS */;
INSERT INTO `Menu` VALUES
(1, 1),
(2, 2),
(3, 3),
(4, 4),
(5, 5),
(6, 6),
(7, 7),
(8, 8),
(9, 9),
(10, 10),
(11, 11),
(12, 12),
(13, 13),
(14, 14),
(15, 15),
(16, 16),
(17, 17);
/*!40000 ALTER TABLE `Menu` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Review`
--

DROP TABLE IF EXISTS `Review`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Review` (
  `ReviewID` int NOT NULL AUTO_INCREMENT,
  `CafeID` int DEFAULT NULL,
  `CustomerID` int DEFAULT NULL,
  `ReviewDescription` text,
  PRIMARY KEY (`ReviewID`),
  KEY `CafeID` (`CafeID`),
  KEY `CustomerID` (`CustomerID`),
  CONSTRAINT `Review_ibfk_1` FOREIGN KEY (`CafeID`) REFERENCES `Cafes` (`CafeID`),
  CONSTRAINT `Review_ibfk_2` FOREIGN KEY (`CustomerID`) REFERENCES `Customer` (`CustomerID`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Review`
--

LOCK TABLES `Review` WRITE;
/*!40000 ALTER TABLE `Review` DISABLE KEYS */;
INSERT INTO `Review` VALUES
(1, 1, 1, 'Great location near campus.'),
(2, 2, 2, 'Convenient place to grab coffee.'),
(3, 3, 3, 'Nice coffee shop.'),
(4, 4, 4, 'Great place for pastries.'),
(5, 5, 5, 'Good coffee and atmosphere.'),
(6, 6, 6, 'Nice place to stop between classes.'),
(7, 7, 7, 'Good place to study.'),
(8, 8, 8, 'Great espresso.'),
(9, 9, 9, 'Interesting drink selection.'),
(10, 10, 10, 'Convenient neighborhood cafe.'),
(11, 11, 1, 'Quick service and good cold brew.'),
(12, 11, 1, 'Quick service and good cold brew.');
/*!40000 ALTER TABLE `Review` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `Visited`
--

DROP TABLE IF EXISTS `Visited`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `Visited` (
  `CustomerID` int NOT NULL,
  `CafeID` int NOT NULL,
  `DateVisited` date DEFAULT NULL,
  PRIMARY KEY (`CustomerID`,`CafeID`),
  KEY `CafeID` (`CafeID`),
  CONSTRAINT `Visited_ibfk_1` FOREIGN KEY (`CustomerID`) REFERENCES `Customer` (`CustomerID`),
  CONSTRAINT `Visited_ibfk_2` FOREIGN KEY (`CafeID`) REFERENCES `Cafes` (`CafeID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `Visited`
--

LOCK TABLES `Visited` WRITE;
/*!40000 ALTER TABLE `Visited` DISABLE KEYS */;
INSERT INTO `Visited` VALUES
(1, 1, '2026-10-01'),
(1, 11, '2026-11-10'),
(2, 2, '2026-10-02'),
(3, 3, '2026-10-03'),
(4, 4, '2026-10-04'),
(5, 5, '2026-10-05'),
(6, 6, '2026-10-06'),
(7, 7, '2026-10-07'),
(8, 8, '2026-10-08'),
(9, 9, '2026-10-09'),
(10, 10, '2026-10-10');
/*!40000 ALTER TABLE `Visited` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `VisitedFavorites`
--

DROP TABLE IF EXISTS `VisitedFavorites`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `VisitedFavorites` (
  `CustomerID` int NOT NULL,
  `CafeID` int NOT NULL,
  `SavedDate` date DEFAULT NULL,
  PRIMARY KEY (`CustomerID`,`CafeID`),
  KEY `CafeID` (`CafeID`),
  CONSTRAINT `VisitedFavorites_ibfk_1` FOREIGN KEY (`CustomerID`) REFERENCES `Customer` (`CustomerID`),
  CONSTRAINT `VisitedFavorites_ibfk_2` FOREIGN KEY (`CafeID`) REFERENCES `Cafes` (`CafeID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `VisitedFavorites`
--

LOCK TABLES `VisitedFavorites` WRITE;
/*!40000 ALTER TABLE `VisitedFavorites` DISABLE KEYS */;
INSERT INTO `VisitedFavorites` VALUES
(1, 1, '2026-10-02'),
(2, 2, '2026-10-03'),
(3, 3, '2026-10-04'),
(4, 4, '2026-10-05'),
(5, 5, '2026-10-06'),
(6, 6, '2026-10-07'),
(7, 7, '2026-10-08'),
(8, 8, '2026-10-09'),
(9, 9, '2026-10-10'),
(10, 10, '2026-10-11');
/*!40000 ALTER TABLE `VisitedFavorites` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `WantToTry`
--

DROP TABLE IF EXISTS `WantToTry`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `WantToTry` (
  `CustomerID` int NOT NULL,
  `CafeID` int NOT NULL,
  `DateAdded` date DEFAULT NULL,
  PRIMARY KEY (`CustomerID`,`CafeID`),
  KEY `CafeID` (`CafeID`),
  CONSTRAINT `WantToTry_ibfk_1` FOREIGN KEY (`CustomerID`) REFERENCES `Customer` (`CustomerID`),
  CONSTRAINT `WantToTry_ibfk_2` FOREIGN KEY (`CafeID`) REFERENCES `Cafes` (`CafeID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `WantToTry`
--

LOCK TABLES `WantToTry` WRITE;
/*!40000 ALTER TABLE `WantToTry` DISABLE KEYS */;
INSERT INTO `WantToTry` VALUES
(1, 11, '2026-10-11'),
(2, 12, '2026-10-12'),
(3, 13, '2026-10-13'),
(4, 14, '2026-10-14'),
(5, 15, '2026-10-15'),
(6, 16, '2026-10-16'),
(7, 17, '2026-10-17'),
(8, 11, '2026-10-18'),
(9, 12, '2026-10-19'),
(10, 13, '2026-10-20');
/*!40000 ALTER TABLE `WantToTry` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Check constraint for table `Cafes`
--

ALTER TABLE `Cafes`
ADD CONSTRAINT `CheckCafeRating`
CHECK (`Rating` >= 0 AND `Rating` <= 5);

--
-- Trigger for table `Visited`
--

DROP TRIGGER IF EXISTS `RemoveFromWantToTry`;

CREATE TRIGGER `RemoveFromWantToTry`
AFTER INSERT ON `Visited`
FOR EACH ROW
DELETE FROM `WantToTry`
WHERE `CustomerID` = NEW.`CustomerID`
  AND `CafeID` = NEW.`CafeID`;

/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-11  1:19:43