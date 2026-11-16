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