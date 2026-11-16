/*====================================================================
ADD FIRST CUSTOMER
=======================================================================
customer_id              email                    password_hash
DEFAULT               test1@novera.local         fake_hash_test_1
*/

INSERT INTO customers(email, password_hash)
VALUES ('test1@novera.local', 'fake_hash_test_1')
RETURNING customer_id;




/*====================================================================
ADD SECOND CUSTOMER
=======================================================================
customer_id              email                    password_hash
1                   test1@novera.local           fake_hash_test_1
DEFAULT             test2@novera.local           fake_hash_test_2
*/

INSERT INTO customers(email, password_hash)
VALUES ('test2@novera.local', 'fake_hash_test_2')
RETURNING customer_id;




/*====================================================================
ADD FIRST FAMILY_TREE
=======================================================================
family_tree_id              name                    visibility
DEFAULT                   TestTree                    private
*/

INSERT INTO family_trees(name, visibility)
VALUES ('TestTree', 'private')
RETURNING family_tree_id;




/*=============================================================================================
ADD FIRST TREE_MEMBERSHIP
===============================================================================================
tree_membership_id            customer_id              family_tree_id            role
DEFAULT                            1                          1                  admin
*/

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
VALUES (1, 1, 'admin')
RETURNING tree_membership_id;





/*=============================================================================================
ADD SECOND ADMIN TREE_MEMBERSHIP
===============================================================================================
tree_membership_id            customer_id              family_tree_id            role
1                                 1                          1                  admin
2̶                                 2̶                          1̶                  a̶d̶m̶i̶n̶
Should create an error
*/

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
VALUES (2, 1, 'admin')
RETURNING tree_membership_id;






/*=============================================================================================
ADD SECOND TREE WITHOUT ANY MEMBERSHIP
===============================================================================================
Should :
- trigger check_admin_count() for tree creation
- stop tree creation
- raise error "An administrator is required for this family tree"
*/

BEGIN;

INSERT INTO family_trees(name, visibility)
VALUES ('TestTrigger', 'private')
RETURNING family_tree_id;

COMMIT;






/*=============================================================================================
ADD THIRD TREE WITH AN ADMIN
===============================================================================================
Should :
- trigger check_admin_count() for tree creation
- accept transaction
- register new tree and tree_membership
*/

BEGIN;

INSERT INTO family_trees(name, visibility)
VALUES ('TestTriggerValid', 'private')
RETURNING family_tree_id;

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
VALUES (2, 3, 'admin')
RETURNING tree_membership_id;

COMMIT;






/*=============================================================================================
DELETE LAST ADMIN OF A TREE
===============================================================================================
Should :
- trigger check_admin_count() for tree creation
- stop tree creation
- raise error "An administrator is required for this family tree"
*/

BEGIN;

DELETE FROM tree_memberships
WHERE (family_tree_id = 3 AND tree_membership_id = 3);

COMMIT;






/*=============================================================================================
REPLACE ADMINISTRATOR WITH CO-ADMIN WITHIN ONE TRANSACTION
===============================================================================================
Should :
- trigger check_admin_count() for tree membership changes : co-admin to admin
- trigger check_admin_count() for tree membership changes : ex-admin leaves
- accept transaction
- update data
*/

BEGIN;

/*Add customer 1 as co-admin
FROM
tree_membership_id      customer_id       family_tree_id         role
1                             1                  1              admin
3                             2                  3              admin

TO
tree_membership_id      customer_id       family_tree_id         role
1                             1                  1               admin
3                             2                  3               admin
4                             1                  3              co-admin
*/

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
VALUES (1, 3, 'co-admin');

/* Delete customer 3 membership in tree 3
tree_membership_id      customer_id       family_tree_id         role
1                             1                  1               admin
4                             1                  3              co-admin
*/

DELETE FROM tree_memberships
WHERE customer_id = 2 AND family_tree_id = 3;

/* Promote co-admin to admin
tree_membership_id      customer_id       family_tree_id         role
1                             1                  1               admin
4                             1                  3               admin
*/

UPDATE tree_memberships
SET role = 'admin'
WHERE customer_id = 1 AND family_tree_id = 3;

COMMIT;





/*=============================================================================================
ADMIN BECOME CO-ADMIN WITHOUT PROMOTING ANY MEMBER AS ADMIN
===============================================================================================
Should :
- trigger check_admin_count() for tree membership change : admin to co-admin
- stop transaction
- raise error "An administrator is required for this family tree"
*/

BEGIN;

/*
FROM
tree_membership_id      customer_id       family_tree_id         role
1                             1                  1               admin
4                             1                  3               admin

TOtree_membership_id      customer_id       family_tree_id         role
1                             1                  1               admin
4                             1                  3               co-admin
*/

UPDATE tree_memberships
SET role = 'co-admin'
WHERE customer_id = 1 AND family_tree_id = 3;

COMMIT;

