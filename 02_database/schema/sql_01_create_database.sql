
-- PROJECT: Beyond the Wait
-- CHUNK: SQL-03A
-- PURPOSE: Initialize new research database
-- STUDY PERIOD: 2021-2025

CREATE DATABASE IF NOT EXISTS kidney_transplant_analytics
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE kidney_transplant_analytics;

-- Verify database and server environment
SELECT 
    DATABASE() AS active_database,
    VERSION() AS mysql_version;

-- Verify existing tables
SHOW TABLES;
