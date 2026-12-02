/*
==============================================================================
BASE DATA SET CREATION
==============================================================================
Reproductible set used for sql requests.
To be used with an empty database.

------------------------------------------------------------------------------
 6 CUSTOMERS in customers table
------------------------------------------------------------------------------
  customer_id	                  email	                     password_hash
      1                     alice@novera.local           LAB_ONLY_HASH_ALICE_001
      2                     bob@novera.local             LAB_ONLY_HASH_BOB_002
      3                     charlie@novera.local         LAB_ONLY_HASH_CHARLIE_003
      4                     david@novera.local           LAB_ONLY_HASH_DAVID_004
      5                     emma@novera.local            LAB_ONLY_HASH_EMMA_005
      6                     frank@novera.local           LAB_ONLY_HASH_FRANK_006
*/

INSERT INTO customers(email, password_hash)
    VALUES
        ('alice@novera.local',   'LAB_ONLY_HASH_ALICE_001'),
        ('bob@novera.local',     'LAB_ONLY_HASH_BOB_002'),
        ('charlie@novera.local', 'LAB_ONLY_HASH_CHARLIE_003'),
        ('david@novera.local',   'LAB_ONLY_HASH_DAVID_004'),
        ('emma@novera.local',    'LAB_ONLY_HASH_EMMA_005'),
        ('frank@novera.local',   'LAB_ONLY_HASH_FRANK_006')
ON CONFLICT (email) DO NOTHING; -- If an email already exists no new account with it will be created





/*------------------------------------------------------------------------------
 4 TREES in family_trees table
------------------------------------------------------------------------------
  family_tree_id	            name	                     visibility
      1                     Martin Family                     private
      2                     Bernard Family                    public
      3                     Durand Family                     private
      4                     Extended Family                   public

*/

INSERT INTO family_trees(name, visibility)
    VALUES
        ('Martin Family', 'private'),
        ('Bernard Family', 'public'),
        ('Durand Family', 'private'),
        ('Extended Family', 'public');
-- No ON CONFLICT operation : several trees with the same name can exist, only their ID defines them






/*------------------------------------------------------------------------------
Memberships in tree_memberships table
------------------------------------------------------------------------------
  tree_membership_id	     customer_id	        family_tree_id           role
      1                        [Alice]                 [Martin]             admin
      2                        [Bob]                   [Martin]             co-admin
      3                        [Bob]                   [Bernard]            admin
      4                        [Alice]                 [Bernard]            co-admin
      5                        [David]                 [Bernard]            co-admin
      6                        [Charlie]               [Durand]             admin
      7                        [Bob]                   [Extended]           admin
      8                        [Emma]                  [Extended]           co-admin
*/

INSERT INTO tree_memberships(customer_id, family_tree_id, role)
    SELECT
        customers.customer_id,
        family_trees.family_tree_id,
        memberships.role
    FROM (VALUES
        ('alice@novera.local', 'Martin Family', 'admin'),
        ('bob@novera.local', 'Martin Family', 'co-admin'),
        ('bob@novera.local', 'Bernard Family', 'admin'),
        ('alice@novera.local', 'Bernard Family', 'co-admin'),
        ('david@novera.local', 'Bernard Family', 'co-admin'),
        ('charlie@novera.local', 'Durand Family', 'admin'),
        ('bob@novera.local', 'Extended Family', 'admin'),
        ('emma@novera.local', 'Extended Family', 'co-admin')
    ) AS memberships(customer_email, tree_name, role)
    JOIN customers
        ON memberships.customer_email = customers.email
    JOIN family_trees
        ON memberships.tree_name = family_trees.name

ON CONFLICT (customer_id, family_tree_id) DO NOTHING; -- A customer can have only one membership per family tree.





/*------------------------------------------------------------------------------
24 INDIVIDUALS
------------------------------------------------------------------------------*/

INSERT INTO individuals (individual_id)
VALUES
    (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT),
    (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT),
    (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT),
    (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT), (DEFAULT);


/*------------------------------------------------------------------------------
28 MEMBERS
------------------------------------------------------------------------------*/

INSERT INTO tree_members(
    individual_id,
    family_tree_id,
    first_name,
    last_name,
    sex)

-- Martin Family Tree
VALUES  (1, 1, 'Henri', 'Martin', 'male'),    -- tree member id = 1
        (2, 1, 'Jeanne', 'Dupont', 'female'), -- tree member id = 2
        (3, 1, 'Marc', 'Martin', 'male'),
        (4, 1, 'Sophie', 'Martin', 'female'),
        (5, 1, 'Alice', 'Martin', 'female'),
        (6, 1, 'Paul', NULL, 'male'),
        (7, 1, 'Luc', 'Lalanne', 'male'),
        (8, 1, 'Camille', 'Lalanne', 'female'), -- tree member id = 8
        (9, 1, 'Pierre', 'Lalanne', 'male'),
        (10, 1, 'Elise', 'Lalanne', 'female'),
        (21, 1, NULL, NULL, 'female'),
        (22, 1, NULL, 'Lalanne', 'male'),
        (23, 1, NULL, NULL, 'male'),          -- tree member id = 13

-- Bernard Family Tree
        (3, 2, 'Marc', 'Martin', 'male'),     -- tree member id = 14
        (4, 2, 'Sophie', 'Martin', 'female'),
        (5, 2, 'Alice', 'Martin', 'female'),
        (11, 2, 'Jean', 'Bernard', 'male'),   -- tree member id = 17
        (12, 2, 'Marie', 'Bernard', 'female'),
        (13, 2, 'Julien', 'Bernard', 'male'),
        (14, 2, 'Anna', 'Lafargue', 'female'),
        (24, 2, NULL, 'Lafargue', 'male'),          -- tree member id = 21

-- Durand Family Tree is empty

-- Extended Family Tree
       (10, 4, 'Elise', 'Lalanne', 'female'),     -- tree member id = 22
       (15, 4, 'Philippe', 'Laurent', 'male'),
       (16, 4, 'Adele', 'Aubert', 'female'),
       (17, 4, 'Antoine', 'Laurent', 'male'),     -- tree member id = 25
       (18, 4, 'Aude', 'Laurent', 'female'),
       (19, 4, 'Nicolas', 'Garcia', 'male'),
       (20, 4, 'Emma', 'Garcia', 'female');     -- tree member id = 28


/*------------------------------------------------------------------------------
RELATIONSHIPS
------------------------------------------------------------------------------*/

INSERT INTO tree_relationships(
    family_tree_id,
    parent_tree_member_id,
    child_tree_member_id)

-- Parent / child
-- Martin Family Tree
VALUES  (1, 1, 3),    -- Henri / Marc
        (1, 2, 3),    -- Jeanne / Marc
        (1, 1, 4),    -- Henri / Sophie
        (1, 2, 4),    -- Jeanne / Sophie
        (1, 3, 5),    -- Marc / Alice
        (1, 11, 5),   --  21   / Alice
        (1, 4, 6),    -- Sophie / Paul
        (1, 13, 6),    -- 23 / Paul
        (1, 5, 7),    -- Alice / Luc
        (1, 12, 7),   --  22 / Luc
        (1, 5, 8),    -- Alice / Camille
        (1, 12, 8),   --  22 / Camille
        (1, 5, 9),    -- Alice / Pierre
        (1, 12, 9),    --  22 / Pierre
        (1, 5, 10),   -- Alice / Elise
        (1, 12, 10),   --  22 / Elise


-- Bernard Family Tree
        (2, 14, 16),    -- Marc / Alice
        (2, 15, 16),    -- Sophie / Alice
        (2, 16, 18),    -- Alice / Marie
        (2, 17, 18),    -- Jean / Marie
        (2, 16, 19),    -- Alice / Julien
        (2, 17, 19),    -- Jean / Julien
        (2, 18, 20),    -- Marie / Anna
        (2, 21, 20),    -- 24 / Anna


-- Extended Family Tree
        (4, 23, 25),    -- Philippe / Antoine
        (4, 24, 25),    -- Adele / Antoine
        (4, 23, 26),    -- Philippe / Aude
        (4, 24, 26),    -- Adele / Aude
        (4, 26, 28),    -- Aude / Emma
        (4, 27, 28);    -- Nicolas / Emma



/*------------------------------------------------------------------------------
MARRIAGES
------------------------------------------------------------------------------*/

INSERT INTO tree_marriages(
    family_tree_id,
    husband_tree_member_id,
    wife_tree_member_id)

-- Husband / Wife
-- Martin Family Tree
VALUES  (1, 1, 2),    -- Henri / Jeanne
        (1, 3, 11),    -- Marc / Unknown
        (1, 12, 5),   -- Unknown / Alice

-- Bernard Family Tree
        (2, 14, 15),  -- Marc / Sophie
        (2, 17, 16),  -- Jean / Alice
        (2, 21, 18),  -- 24 / Marie

-- Extended Family Tree
        (4, 23, 24),  -- Philippe / Adele
        (4, 25, 22),  -- Antoine / Elise
        (4, 27, 26);  -- Nicolas / Aude


