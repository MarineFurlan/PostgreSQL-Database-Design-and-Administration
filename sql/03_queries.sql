/*------------------------------------------------------------------------------
01 - RETRIEVE ALL MEMBERS OF A FAMILY TREE
------------------------------------------------------------------------------*/
SELECT
    tree_member_id,
    first_name,
    last_name,
    sex,
    date_of_birth,
    date_of_death
FROM tree_members
WHERE family_tree_id = 1; -- Parameter supplied by the application



/*------------------------------------------------------------------------------
02 - RETRIEVE MEMBERS COUNT OF EACH TREE
------------------------------------------------------------------------------*/
WITH mc AS (
    SELECT
        family_tree_id,
        COUNT(*) AS member_count
    FROM tree_members
    GROUP BY family_tree_id
)
SELECT
    ft.family_tree_id,
    ft.name,
    ft.visibility,
    COALESCE(mc.member_count, 0) AS member_count
FROM family_trees ft
LEFT JOIN mc
    ON ft.family_tree_id = mc.family_tree_id
ORDER BY ft.family_tree_id;




/*------------------------------------------------------------------------------
03 - RETRIEVE ALL COLLABORATORS OF A FAMILY TREE
------------------------------------------------------------------------------*/
SELECT 	tm.customer_id,
		c.email,
		tm.role
FROM tree_memberships tm
INNER JOIN customers c
	ON tm.customer_id = c.customer_id
WHERE tm.family_tree_id = 1; -- Parameter supplied by the application




/*------------------------------------------------------------------------------
04 - LIST ALL FAMILY TREES OF A CUSTOMER
------------------------------------------------------------------------------*/
SELECT
    tm.family_tree_id,
    ft.name,
    ft.visibility,
    tm.role
FROM tree_memberships tm
INNER JOIN family_trees ft
    ON tm.family_tree_id = ft.family_tree_id
WHERE tm.customer_id = 1; -- Parameter supplied by the application




/*------------------------------------------------------------------------------
05 - RETRIEVE ALL PARENTS OF A MEMBER
------------------------------------------------------------------------------*/
SELECT
    tr.parent_tree_member_id,
    tm.first_name,
    tm.last_name,
    tm.sex,
    tr.child_tree_member_id
FROM tree_relationships tr
INNER JOIN tree_members tm
    ON tr.parent_tree_member_id = tm.tree_member_id
WHERE tr.child_tree_member_id = 1; -- Parameter supplied by the application




/*------------------------------------------------------------------------------
06 - RETRIEVE ALL CHILDREN OF A MEMBER
------------------------------------------------------------------------------*/
SELECT
    tr.child_tree_member_id,
    tm.first_name,
    tm.last_name,
    tm.sex,
    tr.parent_tree_member_id
FROM tree_relationships tr
INNER JOIN tree_members tm
    ON tr.child_tree_member_id = tm.tree_member_id
WHERE tr.parent_tree_member_id = 1; -- Parameter supplied by the application





/*------------------------------------------------------------------------------
07 - RETRIEVE ALL SIBLINGS OF A MEMBER
------------------------------------------------------------------------------*/
WITH parents AS (SELECT
    tr.parent_tree_member_id AS parent_id
FROM tree_relationships tr
WHERE tr.child_tree_member_id = 8), -- Parameter supplied by the application
children AS (SELECT
	parents.parent_id,
	tr2.child_tree_member_id AS children_id
FROM parents
INNER JOIN tree_relationships tr2
    ON parents.parent_id = tr2.parent_tree_member_id),
siblings AS (SELECT DISTINCT
	children_id AS sibling_id,
	tm.first_name,
	tm.last_name,
	tm.sex
FROM children
INNER JOIN tree_members tm
    ON children.children_id = tm.tree_member_id
WHERE children_id <> 8) -- Parameter supplied by the application
SELECT *
FROM siblings;




/*------------------------------------------------------------------------------
08 - RETRIEVE ALL MARRIAGES IN A TREE
------------------------------------------------------------------------------*/
SELECT
    ft.name,
    tmg.husband_tree_member_id AS husband_id,
    husband.first_name AS h_first_name,
    husband.last_name AS h_last_name,
    tmg.wife_tree_member_id AS wife_id,
    wife.first_name AS w_first_name,
    wife.last_name AS w_last_name,
    tmg.marriage_date,
    tmg.marriage_place,
    tmg.divorce_date
FROM tree_marriages tmg
INNER JOIN family_trees ft
    ON tmg.family_tree_id = ft.family_tree_id
INNER JOIN tree_members husband
    ON tmg.husband_tree_member_id = husband.tree_member_id
INNER JOIN tree_members wife
    ON tmg.wife_tree_member_id = wife.tree_member_id
WHERE ft.family_tree_id = 1; -- Parameter supplied by the application




/*------------------------------------------------------------------------------
09 - RETRIEVE A MEMBER BY ITS NAME IN A GIVEN TREE
------------------------------------------------------------------------------*/
SELECT
    tree_member_id,
    first_name,
    last_name,
    sex,
    date_of_birth,
    date_of_death
FROM tree_members
WHERE family_tree_id = 1 -- Parameter supplied by the application
  AND (
      first_name ILIKE '%henri%'
      OR last_name ILIKE '%martin%'
  );




/*------------------------------------------------------------------------------
10 - GENERATE TREE STATISTICS
------------------------------------------------------------------------------*/
WITH members AS (
    SELECT
        family_tree_id,
        COUNT(*) AS member_count
    FROM tree_members
    GROUP BY family_tree_id
),
relationships AS (
    SELECT
        family_tree_id,
        COUNT(*) AS relationship_count
    FROM tree_relationships
    GROUP BY family_tree_id
),
marriages AS (
    SELECT
        family_tree_id,
        COUNT(*) AS marriage_count
    FROM tree_marriages
    GROUP BY family_tree_id
)
SELECT
    ft.family_tree_id,
    ft.name,
    ft.visibility,
    COALESCE(members.member_count, 0) AS member_count,
    COALESCE(relationships.relationship_count, 0) AS relationship_count,
    COALESCE(marriages.marriage_count, 0) AS marriage_count
FROM family_trees ft
LEFT JOIN members
    ON ft.family_tree_id = members.family_tree_id
LEFT JOIN relationships
    ON ft.family_tree_id = relationships.family_tree_id
LEFT JOIN marriages
    ON ft.family_tree_id = marriages.family_tree_id
ORDER BY ft.family_tree_id;