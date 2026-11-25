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
CHECK SAME SEX PARENTS COUNT
===============================================================================================
Detects if a child has 2 or more parents of the same sex.
Error if it does. */


CREATE OR REPLACE FUNCTION check_same_sex_parents()
RETURNS TRIGGER
AS $$

DECLARE
    target_parent_id BIGINT;
    children_list BIGINT[];
    same_sex_parents_count BIGINT;

BEGIN

    /*-------------------------------------------------
    1. Identify the affected children (IDENTIFICATION)
    -------------------------------------------------*/

    -- If a relationship is inserted, retrieve the new child's ID
    IF TG_OP = 'INSERT'
        THEN target_child_id = NEW.child_tree_member_id;

        -- If a relationship is updated, retrieve both the old and new child's IDs
        ELSIF TG_OP = 'DELETE'
        THEN target_child_id = NEW.child_tree_member_id
             old_target_child_id = OLD.child_tree_member_id;

        -- If a relationship is deleted, skip this validation.
        ELSIF TG_OP = 'UPDATE'
        THEN END;
    END IF;

    /*-------------------------------------------------
    2. Analyze parent relationships (ANALYZE)
    -------------------------------------------------*/
    /*
    - Retrieve all parents associated with the affected child or children.
    - Retrieve each parent's sex.
    - Group the parents by sex.
    - Count the parents in each group.
    */

     IF EXISTS (
        SELECT
            tr.parent_tree_member_id,
            tm.sex,
            COUNT (*) AS same_sex_parents_count
        FROM tree_relationships tr
        JOIN tree_members tm
            ON tm.tree_member_id = tr.parent_tree_member_id
        WHERE tr.child_tree_member_id = target_child_id
        GROUP BY tr.child_tree_member_id, tm.sex
            HAVING COUNT(*) > 1
    )


    /*-------------------------------------------------
    3. Validate the business rule (VALIDATION)
    -------------------------------------------------*/
    /*
    - If any group contains more than one parent, raise an exception.
    - Otherwise, allow the function to complete successfully.
    */

    THEN
        RAISE EXCEPTION 'Same sex parents are not authorized';
    END IF;

    /*-------------------------------------------------
    4. Return (RESPOND)
    -------------------------------------------------*/
    -- Return NULL after successful validation.
    RETURN NULL;

END;
$$;


/*--------------------------------------------------------------------------------------------
CHECK PARENTS COUNT TRIGGER
----------------------------------------------------------------------------------------------
Execute check_same_sex_parents() function when :
- A change is done in the tree_relationships table (add, delete or update)
- A change is done in the tree_members table (update of sex)
*/


CREATE CONSTRAINT TRIGGER parent_change
AFTER INSERT OR UPDATE
ON tree_relationships
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_same_sex_parents();