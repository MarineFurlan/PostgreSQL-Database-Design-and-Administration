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
(family_tree_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
name VARCHAR NOT NULL,
visibility VARCHAR NOT NULL,
CONSTRAINT chk_family_trees_visibility CHECK (visibility IN ('public', 'private')));



/*====================================================================
TREE_MEMBERSHIPS
=======================================================================
  Column                     Type	                    Rules
tree_membership_id	        BIGINT	                PK, automatic generation
customer_id	                BIGINT	                FK, NOT NULL
family_tree_id	            BIGINT	                FK, NOT NULL
role	                    VARCHAR	                NOT NULL, CHECK (admin or co-admin)
*/

CREATE TABLE tree_memberships
(tree_membership_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
customer_id BIGINT NOT NULL REFERENCES customers(customer_id),
family_tree_id BIGINT NOT NULL REFERENCES family_trees(family_tree_id),
role VARCHAR NOT NULL,
CONSTRAINT chk_tree_memberships_role CHECK (role IN ('admin', 'co-admin')),
UNIQUE(customer_id, family_tree_id));



/*====================================================================
TREE_MEMBERS
=======================================================================
  Column                     Type	                    Rules
tree_member_id	            BIGINT	                PK, automatic generation
individual_id	            BIGINT	                FK, NOT NULL
family_tree_id	            BIGINT	                FK, NOT NULL
first_name	                VARCHAR
last_name	                VARCHAR
sex	                        VARCHAR	                CHECK (male or female)
date_of_birth	            DATE
place_of_birth	            VARCHAR
date_of_death	            DATE
place_of_death	            VARCHAR
*/

CREATE TABLE tree_members
(tree_member_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
individual_id BIGINT NOT NULL REFERENCES individuals(individual_id),
family_tree_id BIGINT NOT NULL REFERENCES family_trees(family_tree_id),
first_name VARCHAR,
last_name VARCHAR,
sex VARCHAR,
date_of_birth DATE,
place_of_birth VARCHAR,
date_of_death DATE,
place_of_death VARCHAR,
CONSTRAINT chk_tree_members_sex CHECK (sex IN ('male', 'female')),
UNIQUE(individual_id, family_tree_id));