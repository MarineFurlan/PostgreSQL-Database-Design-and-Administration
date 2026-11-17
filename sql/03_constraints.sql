/*=============================================================================================
CHECK ADMIN COUNT
===============================================================================================
For a given tree, list every memberships and counts the rows with an admin role.
Error if there is less or more than one. */


CREATE OR REPLACE FUNCTION check_admin_count()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    target_tree_id BIGINT;
    admin_count BIGINT;

BEGIN

    IF TG_OP = 'INSERT'
    THEN target_tree_id = NEW.family_tree_id;

    ELSIF TG_OP = 'DELETE'
    THEN target_tree_id = OLD.family_tree_id;

    ELSIF TG_OP = 'UPDATE'
    THEN target_tree_id = OLD.family_tree_id;

    END IF;

     IF NOT EXISTS (
        SELECT 1
        FROM family_trees
        WHERE family_tree_id = target_tree_id
        ) THEN
        RETURN NULL;
    END IF;

    SELECT COUNT(*)
    INTO admin_count
    FROM tree_memberships
    WHERE (family_tree_id = target_tree_id AND role = 'admin');

    IF admin_count = 0 THEN
        RAISE EXCEPTION 'An administrator is required for this family tree';

    ELSIF admin_count <> 1 THEN
      RAISE EXCEPTION 'Only one administrator is required for this family tree';
    END IF;

    RETURN NULL;
END;
$$;

/*--------------------------------------------------------------------------------------------
CHECK ADMIN COUNT TRIGGER
----------------------------------------------------------------------------------------------
Execute check_admin_count() function when :
- A change is done in the tree_memberships table (add, delete or update)
- A tree is added in the family_trees table */

CREATE CONSTRAINT TRIGGER membership_change_01
AFTER INSERT OR UPDATE OR DELETE
ON tree_memberships
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_admin_count();

CREATE CONSTRAINT TRIGGER tree_creation
AFTER INSERT
ON family_trees
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_admin_count();






/*=============================================================================================
CHECK CO-ADMIN COUNT
===============================================================================================
For a given tree, list every memberships and counts the rows with a co-admin role.
Error if there is more than 10. */


CREATE OR REPLACE FUNCTION check_coadmin_count()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    target_tree_id BIGINT;
    coadmin_count BIGINT;

BEGIN

    IF TG_OP = 'INSERT'
    THEN target_tree_id = NEW.family_tree_id;

    ELSIF TG_OP = 'DELETE'
    THEN target_tree_id = OLD.family_tree_id;

    ELSIF TG_OP = 'UPDATE'
    THEN target_tree_id = OLD.family_tree_id;

    END IF;

     IF NOT EXISTS (
        SELECT 1
        FROM family_trees
        WHERE family_tree_id = target_tree_id
        ) THEN
        RETURN NULL;
    END IF;

    SELECT COUNT(*)
    INTO coadmin_count
    FROM tree_memberships
    WHERE (family_tree_id = target_tree_id AND role = 'co-admin');

    IF coadmin_count > 10 THEN
      RAISE EXCEPTION 'A maximum of 10 co-administrators is authorized for this family tree';
    END IF;

    RETURN NULL;
END;
$$;

/*--------------------------------------------------------------------------------------------
CHECK CO-ADMIN COUNT TRIGGER
----------------------------------------------------------------------------------------------
Execute check_coadmin_count() function when :
- A change is done in the tree_memberships table (add, delete or update)*/

CREATE CONSTRAINT TRIGGER membership_change_02
AFTER INSERT OR UPDATE OR DELETE
ON tree_memberships
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_coadmin_count();





/*=============================================================================================
CHECK PARENTS COUNT
===============================================================================================
For a given parent-child relationship list every members of it and counts the the number of parents.
Error if there is more than 2. */

-- Check fathers count
SELECT COUNT (*)
FROM tree_members
INNER JOIN tree_relationships
ON tree_members.tree_member_id = tree_relationships.parent_tree_member_id
WHERE (sex = 'male' and child_tree_member_id = child_id);

/*--------------------------------------------------------------------------------------------
CHECK PARENTS COUNT TRIGGER
----------------------------------------------------------------------------------------------
Execute check_parents_count() function when :
- A change is done in the tree_relationships table (add, delete or update)
- A change is done in the tree_members table (update of sex)
*/

