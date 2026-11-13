--====================================================================
-- CUSTOMERS
--=======================================================================
--  Column                  Type	                    Rules
--customer_id	         BIGINT	                PK, automatic genration
--email	                 VARCHAR	            NOT NULL, UNIQUE
--password_hash	         TEXT	                NOT NULL

CREATE TABLE customers
(customer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
email VARCHAR  NOT NULL UNIQUE,
password_hash TEXT NOT NULL);