/*====================================================================
TESTING : NEWLY CREATED DB INTEGRITY
======================================================================*/

/*--------------------------------------------------------------------
       Table 	           Expected_rows
customers 	                    6
family_trees 	                4
tree_memberships 	            8
individuals 	               24
tree_members 	               28
tree_relationships 	           30
tree_marriages               	9
Total 	                      109
--------------------------------------------------------------------*/

with total as (
    SELECT
        'customers' AS table_name,
         COUNT(*) AS total_records
     FROM customers
UNION ALL
    SELECT
        'family_trees',
         COUNT(*)
    FROM family_trees
UNION ALL
    SELECT
        'tree_memberships',
        COUNT(*)
    FROM tree_memberships
UNION ALL
    SELECT
        'individuals',
        COUNT(*)
    FROM individuals
UNION ALL
    SELECT
        'tree_members',
        COUNT(*)
    FROM tree_members
UNION ALL
    SELECT
        'tree_relationships',
        COUNT(*)
    FROM tree_relationships
UNION ALL
    SELECT
        'tree_marriages',
        COUNT(*)
    FROM tree_marriages)
select *
from total
union all
select
    'TOTAL',
    sum(total_records)
from total;