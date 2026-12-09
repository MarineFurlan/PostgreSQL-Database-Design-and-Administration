/*====================================================================
TESTING RULE : A FAMILY TREE CANNOT HAVE MORE THAN ONE ADMINISTRATOR
======================================================================*/

BEGIN;

/*--------------------------------------------------------------------
CREATE TEMPORARY TABLE TO STORE RETURN DATA
----------------------------------------------------------------------
customer01_id            customer02_id                       tree01_id
     -                        -                                  -
*/

CREATE TEMP TABLE temp
(customer01_id BIGINT,
customer02_id BIGINT,
tree01_id BIGINT);



/*--------------------------------------------------------------------
ADD FIRST CUSTOMER
----------------------------------------------------------------------
customers :
customer_id              email                    password_hash
     x              test01@novera.local         fake_hash_test_1

temp :
customer01_id         customer02_id                 tree01_id
     x                     -                            -
*/

WITH customer01 AS (
    INSERT INTO customers(email, password_hash)
    VALUES ('test01@novera.local', 'fake_hash_test_1')
    RETURNING customer_id
)
INSERT INTO temp(customer01_id)
SELECT customer_id
FROM customer01;




/*--------------------------------------------------------------------
ADD SECOND CUSTOMER
----------------------------------------------------------------------
customers :
customer_id              email                    password_hash
     x              test01@novera.local         fake_hash_test_1
     y              test02@novera.local         fake_hash_test_2

temp :
customer01_id         customer02_id                 tree01_id
     x                     y                            -

*/

WITH customer02 AS (
    INSERT INTO customers(email, password_hash)
    VALUES ('test02@novera.local', 'fake_hash_test_2')
    RETURNING customer_id
)
UPDATE temp
    SET customer02_id = (
        SELECT customer_id
        FROM customer02
    );



/*--------------------------------------------------------------------
ADD FIRST FAMILY_TREE
----------------------------------------------------------------------
family_trees :
family_tree_id              name                    visibility
     z                    TestTree                   private

temp :
customer01_id         customer02_id                 tree01_id
     x                     y                            z

*/

WITH tree01 AS (
    INSERT INTO family_trees(name, visibility)
    VALUES ('TestTree', 'private')
    RETURNING family_tree_id
)
UPDATE temp
    SET tree01_id = (
        SELECT family_tree_id
        FROM tree01
    );




/*--------------------------------------------------------------------
ADD FIRST TREE_MEMBERSHIP
----------------------------------------------------------------------
temp :
customer01_id            customer02_id               tree01_id
     x                        y                          z

tree_memberships:
tree_membership_id       customer_id              family_tree_id            role
        n                     x                          z                  admin
*/

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
SELECT
    customer01_id,
    tree01_id,
    'admin'
FROM temp
RETURNING tree_membership_id;





/*--------------------------------------------------------------------
ADD SECOND ADMIN TREE_MEMBERSHIP
----------------------------------------------------------------------
temp :
customer01_id                customer02_id              tree01_id
     x                            y                          z

tree_memberships:
tree_membership_id            customer_id              family_tree_id            role
       a                          x                         z                   admin
       b̶                          y̶̶                         z̶̶                   a̶d̶m̶i̶n̶
Should be ignored
*/



INSERT INTO tree_memberships(customer_id, family_tree_id, role)
SELECT
    customer02_id,
    tree01_id,
    'admin'
FROM temp

ON CONFLICT (family_tree_id)
WHERE role = 'admin'
DO NOTHING

RETURNING tree_membership_id;

/*--------------------------------------------------------------------
COUNT ADMIN LINES
---------------------------------------------------------------------
Count lines in tree_memberships table
where :
- role = admin
- family_tree_id = n

Result must be 1.
*/

SELECT COUNT (*)
FROM tree_memberships
JOIN temp
    ON tree_memberships.family_tree_id = temp.tree01_id
WHERE tree_memberships.role = 'admin';

ROLLBACK;