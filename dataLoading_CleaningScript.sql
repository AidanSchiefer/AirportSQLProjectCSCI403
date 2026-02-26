-- Data found at: https://ourairports.com/data/

--============================================================================
-- Section 1: Creating Tables for the Database: Schema Design
--============================================================================

-- Countries Table
CREATE TABLE countries(
    id INT PRIMARY KEY,
    code VARCHAR(2) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    continent VARCHAR(2),
    wikipedia_link VARCHAR(500),
    keywords VARCHAR(500)
);

-- Regions Table
CREATE TABLE regions(
    id INT PRIMARY KEY,
    code VARCHAR(10) UNIQUE NOT NULL,
    local_code VARCHAR(3) NOT NULL,
    name VARCHAR(255) NOT NULL,
    continent VARCHAR(2),
    iso_country VARCHAR(10),
    wikipedia_link VARCHAR(500),
    keywords VARCHAR(500)
);

-- Airports Table
CREATE TABLE airports (
    id INT PRIMARY KEY,
    ident VARCHAR(10) UNIQUE,
    type VARCHAR(255),
    name VARCHAR(255) NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    elevation_ft INT,
    continent VARCHAR(2),
    iso_country VARCHAR(2),
    iso_region VARCHAR(10),
    municipality VARCHAR(255),
    scheduled_service BOOLEAN,
    icao_code VARCHAR(10),
    iata_code VARCHAR(3),
    gps_code VARCHAR(10),
    local_code VARCHAR(10),
    home_link VARCHAR(500),
    wikipedia_link VARCHAR(500),
    keywords VARCHAR(500)
);

-- Runways Table
CREATE TABLE runways (
    id INT PRIMARY KEY,
    airport_id INT NOT NULL,
    airport_ident VARCHAR(10),
    length_ft INT,
    width_ft INT,
    surface VARCHAR(100),
    lighted INT,
    closed INT,
    le_ident VARCHAR(10),
    le_latitude_degree DECIMAL(10, 8),
    le_longitude_degree DECIMAL(11, 8),
    le_elevation_ft INT,
    le_heading_degreeT NUMERIC(5, 2),
    le_displaced_threshold_ft NUMERIC(6, 2),
    he_ident VARCHAR(10),
    he_latitude_degree DECIMAL(10, 8),
    he_longitude_degree DECIMAL(11, 8),
    he_elevation_ft INT,
    he_heading_degreeT NUMERIC(5, 2),
    he_displaced_threshold_ft NUMERIC(6,2),
    FOREIGN KEY (airport_id) REFERENCES airports(id)
);

-- Airport Frequencies Table
CREATE TABLE airport_frequencies (
    id INT PRIMARY KEY,
    airport_id INT NOT NULL,
    airport_ident VARCHAR(10),
    frequency_type VARCHAR(100),
    description VARCHAR(255),
    frequency_mhz DECIMAL(7, 3),
    FOREIGN KEY (airport_id) REFERENCES airports(id)
);

-- Navaids Table
-- Radio navigation aids (VOR, NDB, etc.)
CREATE TABLE navaids (
    id INT PRIMARY KEY,
    filename VARCHAR(255),
    ident VARCHAR(10),
    name VARCHAR(255) NOT NULL,
    type VARCHAR(50),
    frequency_khz NUMERIC(8, 2),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    elevation_ft INT,
    iso_country VARCHAR(2),
    dme_frequency_khz NUMERIC(8, 2),
    dme_channel VARCHAR(10),
    dme_latitude DECIMAL(10, 8),
    dme_longitude DECIMAL(11, 8),
    dme_elevation_ft INT,
    slaved_variation NUMERIC(4, 1),
    magnetic_variation DECIMAL(5, 2),
    usageType VARCHAR(50),
    power VARCHAR(50),
    associated_airport VARCHAR(10)
);

-- Airport Comments Table
-- User-generated comments and notes about airports
CREATE TABLE airport_comments (
    id INT PRIMARY KEY,
    thread_id INT,
    airport_id INT NOT NULL,
    airport_ident VARCHAR(10),
    comment_time DATE,
    member_name VARCHAR(50),
    comment_subject TEXT,
    comment_body TEXT,
    FOREIGN KEY (airport_id) REFERENCES airports(id)
);

--============================================================================
--Section 2: Data Loading Queries
--============================================================================
\COPY countries FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\countries.csv' WITH (FORMAT CSV, HEADER);

\COPY regions FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\regions.csv' WITH (FORMAT CSV, HEADER);

\COPY airports FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\airports.csv' WITH (FORMAT CSV, HEADER);

\COPY runways FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\runways.csv' WITH (FORMAT CSV, HEADER);

\COPY airport_frequencies FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\airport-frequencies.csv' WITH (FORMAT CSV, HEADER);

\COPY navaids FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\navaids.csv' WITH (FORMAT CSV, HEADER);

\COPY airport_comments FROM 'C:\Users\aidan\OneDrive\Desktop\MinesCSCI\CSCI403\FinalProject\airport-comments.csv' WITH (FORMAT CSV, HEADER);

--============================================================================
--Section 3: Data Cleaning Queries 
--============================================================================

-- Starting Notes: 
--Clean out iata_code and icao_code from airports. Most columns contain NULLS and don't add much to the overall table. Although they are identifiers, they add redundancy since each airport already has an id (Primary Key), ident, and name
--change lighted and closed from runways to booleans (Although they are INTS, they are either 1 or 0, which corresponds to traditional boolean conventions), 'he' labled data has lots of NULL entries, possibly remove?

-- Altering the airports table:
ALTER TABLE airports
DROP COLUMN iata_code,
DROP COLUMN icao_code;

-- Altering the runways table:
ALTER TABLE runways
ALTER COLUMN lighted TYPE BOOLEAN USING lighted::BOOLEAN,
ALTER COLUMN closed TYPE BOOLEAN USING closed::BOOLEAN;

ALTER TABLE runways
DROP COLUMN he_ident,
DROP COLUMN he_latitude_degree,
DROP COLUMN he_longitude_degree,
DROP COLUMN he_elevation_ft,
DROP COLUMN he_heading_degreeT,
DROP COLUMN he_displaced_threshold_ft;

--============================================================================
--Section 4: Complex/Meaningful Queries 
--============================================================================

-- Query 1: Find the airports, its id, and the runway if the runway is closed
SELECT name AS airport_name, id AS airport_id 
FROM airports
WHERE id IN (
    SELECT airport_id FROM runways WHERE closed = True
);

-- Query 2: Query seeing if the size of the airport affects what frequencies it uses
WITH FrequencyDetails AS(
    SELECT 
        a.name AS airport_name,
        a.id AS airport_id,
        a.type AS airport_type,
        f.frequency_type,
        f.frequency_mhz
    FROM
        airports AS a 
    JOIN 
        airport_frequencies AS f ON a.id = f.airport_id
)
SELECT 
    fd.airport_name, 
    fd.airport_id, 
    fd.airport_type, 
    fd.frequency_type, 
    fd.frequency_mhz 
FROM 
    FrequencyDetails AS fd 
WHERE 
    fd.airport_type LIKE '%_airport';

-- Query 3: Identify the navaids used by large airports that use the same frequencies (calculations/conversions will be necessary between KHz and MHz)
-- 1 KHz = 0.001 MHz
SELECT n.name AS navaid, n.id AS navaid_id, (n.frequency_khz * 0.001) AS navaid_frequency_mhz, a.name AS airport_name, a.id AS airport_id, f.frequency_mhz AS airport_frequency_mhz
FROM airports AS a
    JOIN airport_frequencies AS f ON a.id = f.airport_id
    JOIN navaids AS n ON f.frequency_mhz = (n.frequency_khz * 0.001)
WHERE a.type = 'large_airport';

-- Query 4: Identify the airports with the largest amount of comments (Use the COUNT(*) function). Maybe grouping/window functions?
WITH TotalComments AS(
    SELECT
        a.name AS airport_name,
        a.id AS airport_id,
        ac.id AS comment_id
    FROM
        airports AS a
    JOIN
        airport_comments AS ac ON a.id = ac.airport_id
)
SELECT 
    tc.airport_name, 
    COUNT(tc.comment_id) AS total_comments
FROM 
    TotalComments AS tc
GROUP BY
    tc.airport_name
HAVING
    COUNT(tc.comment_id) >= 50
ORDER BY
    total_comments DESC;

-- Query 5: Write a query to determine the average frequencies used by different airport sizes. Can be used to see if there are any noticable patterns
SELECT a.name AS airport_name, a.id AS airport_id, a.type AS airport_type, ROUND(AVG(f.frequency_mhz), 3) AS average_frequency_mhz
FROM airports AS a
    JOIN airport_frequencies AS f 
    ON a.id = f.airport_id 
WHERE a.type LIKE '%_airport'
GROUP BY a.name, a.id
ORDER BY a.type, average_frequency_mhz DESC;

-- Query 6: Find the airports in each region and country, their corresponding airports, and the average frequencies used 
SELECT a.name AS airport_name, a.id AS airport_id, a.type AS airport_type, c.name AS country_name, r.name AS region_name, ROUND(AVG(f.frequency_mhz),3) AS average_frequency_mhz
FROM airports AS a
    JOIN airport_frequencies AS f ON a.id = f.airport_id 
    JOIN regions AS r ON a.iso_region = r.code 
    JOIN countries AS c ON c.code = r.iso_country
GROUP BY a.name, a.id, c.name, r.name
ORDER BY a.type DESC, average_frequency_mhz DESC;

-- Query 7: Write a query to determine total comments of an airport and what country that airport is in
WITH GroupedComments AS(
    SELECT  
        a.name AS airport_name,
        a.id AS airport_id,
        ac.id AS comment_id,
        c.name AS country_name, 
        c.id AS country_id
    FROM 
        airports AS a 
    JOIN
        airport_comments AS ac ON a.id = ac.airport_id 
    JOIN
        countries AS c ON a.iso_country = c.code
)
SELECT
    gc.airport_name,
    gc.airport_id,
    COUNT(gc.comment_id) AS total_comments,
    gc.country_name,
    gc.country_id
FROM
    GroupedComments AS gc
GROUP BY 
    gc.airport_name,
    gc.airport_id,
    gc.country_name,
    gc.country_id
ORDER BY
    total_comments DESC;