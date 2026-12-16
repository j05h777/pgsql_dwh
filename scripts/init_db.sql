/*
=============================================================
Create Database and Schemas
=============================================================
Script Purpose:
    This script creates a new database named 'dwh_1' after checking if it already exists.
    If the database exists, it is dropped and recreated. 
    Additionally, the script sets up three schemas
    within the database: 'bronze', 'silver', and 'gold'.

pgAdmin Execution Note:
    PostgreSQL does not allow switching databases mid-script in pgAdmin's Query Tool.
    Run Step 1 while connected to the default 'postgres' database, then open a new
    Query Tool connected to 'dwh_1' to run Step 2.

WARNING:
    Running this script will drop the entire 'dwh_1' database if it exists.
    All data in the database will be permanently deleted. 
    Proceed with caution and ensure you have proper backups before running this script.
*/

-- STEP 1: Run while connected to the 'postgres' database
-- Drop and recreate the 'DataWarehouse' database
DROP DATABASE IF EXISTS dwh_1 WITH (FORCE); 

-- Create the database
CREATE DATABASE dwh_1;

-- STEP 2: Open a new Query Tool connected to 'dwh_1' and run
-- Create Schemas
CREATE SCHEMA bronze;

CREATE SCHEMA silver;

CREATE SCHEMA gold;
