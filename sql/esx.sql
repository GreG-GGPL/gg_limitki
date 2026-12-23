CREATE TABLE IF NOT EXISTS `limitki` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `model` VARCHAR(50) NOT NULL,
  `license` VARCHAR(100) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_vehicle_license` (`model`, `license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;