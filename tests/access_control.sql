/*====================================================================
LIST OF OPERATIONS FOR TESTING ACCESS CONTROL
======================================================================*/

/*--------------------------------------------------------------------
READ
----------------------------------------------------------------------*/
SELECT *
FROM public.customers;



/*--------------------------------------------------------------------
WRITE
----------------------------------------------------------------------*/
INSERT INTO public.customers (
    email,
    password_hash)
VALUES (
    'security-test@novera.local',
    'temporary-hash')
RETURNING
    customer_id,
    email;




/*--------------------------------------------------------------------
UPDATE
----------------------------------------------------------------------*/
    UPDATE public.customers
SET email = 'security-test-updated@novera.local'
WHERE customer_id = 20
RETURNING
    customer_id,
    email;




/*--------------------------------------------------------------------
DELETE
----------------------------------------------------------------------*/
DELETE FROM public.customers
WHERE customer_id = 20
RETURNING
    customer_id,
    email;




/*--------------------------------------------------------------------
CREATE TABLE
----------------------------------------------------------------------*/
CREATE TABLE public.security_test ( id INTEGER);