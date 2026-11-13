/*
====================================================================
 CUSTOMERS
=======================================================================
  Column                  Type	                    Rules
customer_id	             BIGINT	                PK, automatic generation
email	                 VARCHAR	            NOT NULL, UNIQUE
password_hash	         TEXT	                NOT NULL
*/

CREATE TABLE customers
(customer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
email VARCHAR NOT NULL UNIQUE,
password_hash TEXT NOT NULL);





/*====================================================================
 INDIVIDUALS
=======================================================================
  Column                  Type	                    Rules
individual_id	         BIGINT	                PK, automatic generation
*/

CREATE TABLE individuals
(individual_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY);





/*====================================================================
 FAMILY_TREES
=======================================================================
  Column                 Type	                    Rules
family_tree_id	        BIGINT	                PK, automatic generation
name	                VARCHAR	                NOT NULL
visibility	            VARCHAR	                NOT NULL, CHECK (public or private)
*/

CREATE TABLE family_trees
(family_tree_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY key,
name VARCHAR NOT NULL,
visibility VARCHAR NOT null,
CONSTRAINT chk_family_trees_visibility CHECK (visibility IN ('public', 'private')));