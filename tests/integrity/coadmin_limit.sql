/*=============================================================================================
ADD 10 CO-ADMIN TO A TREE
===============================================================================================
Should :
- trigger check_coadmin_count() for tree membership change : new rows added
- accept transaction
- register new rows
*/

DO $$
DECLARE
    new_customer_ids BIGINT[]; --Array with every new customer_id
    new_customer_id BIGINT;

BEGIN

/*---------------------------------------
CREATE 10 NEW CUSTOMERS AND RETURN THEIR ID
-----------------------------------------*/
    --Temporary table with every new customer data
    WITH inserted_customers AS (
        INSERT INTO customers(email, password_hash)
        VALUES
        ('coadmin01@email.com', 'coadmin01_hash'),
        ('coadmin02@email.com', 'coadmin02_hash'),
        ('coadmin03@email.com', 'coadmin03_hash'),
        ('coadmin04@email.com', 'coadmin04_hash'),
        ('coadmin05@email.com', 'coadmin05_hash'),
        ('coadmin06@email.com', 'coadmin06_hash'),
        ('coadmin07@email.com', 'coadmin07_hash'),
        ('coadmin08@email.com', 'coadmin08_hash'),
        ('coadmin09@email.com', 'coadmin09_hash'),
        ('coadmin10@email.com', 'coadmin10_hash')
        RETURNING customer_id
    )

    -- Add returned customer_id value to the new_customer_ids array
    SELECT array_agg(customer_id ORDER BY customer_id)
    INTO new_customer_ids
    FROM inserted_customers;


/*---------------------------------------
ADD NEW CUSTOMERS TO TREE
-----------------------------------------*/
    FOREACH new_customer_id IN ARRAY new_customer_ids
    LOOP
        INSERT INTO tree_memberships(customer_id, family_tree_id, role)
        VALUES (new_customer_id,1, 'co-admin');
    END LOOP;

END;
$$;



/*=============================================================================================
ADD 11TH CO-ADMIN TO A TREE
===============================================================================================
Should :
- trigger check_coadmin_count() for tree membership change : new row added
- stop transaction
- not register new row
*/

DO $$
DECLARE
    new_customer_id BIGINT;

BEGIN

-- Create new customer
INSERT INTO customers(email, password_hash)
VALUES('coadmin11@email.com', 'coadmin11_hash')
RETURNING customer_id INTO new_customer_id;

--Add new customer to tree membership
INSERT INTO tree_memberships(customer_id, family_tree_id, role)
VALUES (new_customer_id, 1, 'co-admin');

END;
$$;