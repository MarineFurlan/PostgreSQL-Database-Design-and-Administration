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
TREE_MEMBERSHIP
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