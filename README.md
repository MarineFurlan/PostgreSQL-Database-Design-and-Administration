# Relational database design and administration

**Status:** 🟢 Completed

---

## Table of Contents

- [1. Introduction](#1-introduction)
- [2. Objectives](#2-objectives)
- [3. Architecture and Data Model](#3-architecture-and-data-model)
- [4. Implementation](#4-implementation)
- [5. Access Control, Performance and Backups](#5-access-control-performance-and-backups)
- [6. Validation Results](#6-validation-results)
- [7. Repository Structure](#7-repository-structure)
- [8. Limitations and Future Improvements](#8-limitations-and-future-improvements)
- [9. References](#9-references)

---

## 1. Introduction

Novera is a fictional genealogy platform used as the foundation for this PostgreSQL database architecture laboratory.

The project focuses on designing and implementing a relational database capable of managing customer accounts, family trees, genealogical profiles, parent-child relationships, marriages and user collaboration.

The objective was to build a consistent and maintainable database architecture while exploring key database engineering practices: relational modeling, normalization, SQL development, integrity constraints, performance analysis, access control, and database recovery.

### Technology Stack

- PostgreSQL 18.6  
- Windows 11 Pro  
- DBeaver Community 26.2.4  
- PowerShell


---

## 2. Objectives

| Technical area        | Objective                                                       |
|-----------------------|-----------------------------------------------------------------|
| Database architecture | Design a relational model based on business requirements        |
| Data normalization    | Apply 1NF, 2NF and 3NF principles                               |
| SQL development       | Implement database objects and business queries                 |
| Data integrity        | Enforce structural rules using native PostgreSQL constraints    |
| Performance           | Analyze execution plans and evaluate index requirements         |
| Database security     | Implement role-based access control and least privilege         |
| Database operations   | Perform logical backups and validate restoration                |
| Documentation         | Record architectural decisions, implementation and test results |

---

## 3. Architecture and Data Model


The database uses a relational model organized around customer accounts, family trees and genealogical information
and consists of seven tables.

| Table                | Responsibility                                    |
|----------------------|---------------------------------------------------|
| `customers`          | Customer accounts and authentication-related data |
| `family_trees`       | Family tree identity and visibility               |
| `tree_memberships`   | Customer participation and collaboration roles    |
| `individuals`        | Global individual identities                      |
| `tree_members`       | Genealogical profiles specific to a family tree   |
| `tree_relationships` | Parent-child relationships                        |
| `tree_marriages`     | Marriage and divorce information                  |

<br/>

![Logical_db_design.png](images/Logical_db_design.png)

<br/>

Below are the 3 family trees modeled in this project, actually containing data (the one with id=3 is empty)
<details>
<summary>Show the family trees</summary>

![family_trees.jpg](images/3_family_trees.jpg)
</details>

<br/>
<br/>

### 3.1 Key Design Decisions


This section presents the key design decisions behind the Novera data model.  
It clarifies concepts that must not be confused, such as global individual identities and tree-specific member profiles, and explains how considerations regarding normalization principles and relationships between database keys shaped the design of a consistent, logical, and maintainable relational model.

<details>
<summary><strong>Difference between individuals and members</strong></summary>

On a genealogy platform, different customers can create their own family trees and include the same person in multiple trees, potentially with different information. Without a clear separation between global identities and tree-specific profiles, the database could treat the same person as several unrelated individuals.

To address this, the individuals and tree_members tables serve two distinct purposes:

- `individuals` represents a person's global identity within Novera.
- `tree_members` stores that person's genealogical profile within a specific family tree.

For example, Alice Martin appears in both the Martin and Bernard family trees. Both profiles reference the same global identity (`individual_id` = 5), but have separate `tree_member_id` values and genealogical relationships. Alice can therefore have different parents in each tree while remaining associated with the same global identity.

**Theoretical application benefit:**  
This global identity could also help Novera identify profiles that may represent the same person, even when they contain different information.  
The application could then suggest possible corrections or matches to customers, while leaving the final decision entirely to them. Customers would remain free to maintain their own family tree without having to prove that their information is correct.

<details>
<summary>See the theoretical visual example</summary>

![individuals_vs_treemembers.jpg](images/individuals_vs_treemembers.jpg)

</details>

</details>


---

<details>
<summary><strong>Difference between individuals and customers</strong></summary>


Customer accounts and genealogical individuals represent two different concepts.

A `customer` is someone who uses the Novera platform, whereas an `individual` is a person referenced in a family tree.  
A `customer` does not necessarily have to appear in any family tree, and an `individual` represented in a tree does not necessarily have a Novera account.

Keeping Alice as example, she can be a `customer` who manages the Martin family tree without being represented as a genealogical `member` in that tree.  
Conversely, her grandparents can appear in the tree without having any `customer` account.

The `tree_memberships` table was introduced to keep these concepts separate. It associates `customer` accounts with family trees and defines their collaboration roles through `admin` and `co-admin`.  
This design also allows one customer to collaborate on multiple trees without duplicating customer account information.
</details>

---

<details>
<summary><strong>Relationship Modeling</strong></summary>

Parent-child relationships are stored in a dedicated `tree_relationships` table rather than directly in the `tree_members` table.

One reason is that genealogical relationships are not simple attributes of an individual: a person can have multiple children, while a child can have up to two parents under the Novera business rules.

For instance, if John and Mary are the parents of Alice and Bob, the database stores four parent-child associations:

- John → Alice
- Mary → Alice
- John → Bob
- Mary → Bob

This representation allows a parent to be associated with multiple children without adding a separate column for every possible child or parent.  
It also makes it possible to retrieve siblings by finding other children who share at least one parent. Sibling relationships do not need to be stored separately because they can be derived from the parent-child associations.

<details>
<summary>See visual model comparison</summary>

![example_tree_relationships_tables.jpg](images/example_tree_relationships_tables.jpg)

</details>

Marriage records are stored in a separate `tree_marriages` table because they represent a different type of relationship and contain their own attributes, such as marriage date, marriage place and divorce date.  
For instance, if Alice marries David and later marries Michael, the database can store two separate marriage records for Alice without changing her genealogical profile.

Separating these relationships keeps the model easier to extend and avoids mixing different types of genealogical associations in a single table.
</details>

---

<details>
<summary><strong>Normalization</strong></summary>

<br/>

The model was developed using the principles of First, Second and Third Normal Forms (1NF, 2NF and 3NF). The objective was to reduce unnecessary duplication and ensure that each piece of information is stored in the appropriate place.

For instance, customer email addresses are stored in `customers`, not repeated in every family tree membership.  
If a customer changes their email address, it only needs to be updated in one place.

Similarly, family tree names are stored in `family_trees`, while `tree_memberships` only references the corresponding `family_tree_id`.  
This avoids repeating tree information for every collaborator.

The separation between `individuals` and `tree_members` follows the same principle: global identity is stored once, while tree-specific genealogical information is stored in the corresponding profile.

Finally, parent-child relationships and marriages are represented in dedicated tables instead of being stored as multiple parent names or marriage details directly inside a member's profile.

These decisions help prevent update anomalies, reduce redundant data and make relationships easier to maintain through primary keys and foreign keys.
</details>

<br>
<br>
<br>

### 3.2 Data Integrity and Business Rules

<br/>

<details>
<summary><strong>Structural integrity constraints</strong></summary>

<br/>

To prevent invalid or inconsistent data from being stored in the database, the following mechanisms were used :


| Mechanism              | Purpose                                                            | Example                                                                                                                                                                                 |
|------------------------|--------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Primary keys           | Give each record a unique identifier                               | `tree_member_id` uniquely identifies each genealogical profile.                                                                                                                         |
| Foreign keys           | Ensure that a referenced record exists.                            | A membership cannot reference a customer who does not exist in `customers`.                                                                                                             |
| Composite foreign keys | Check multiple columns together when validating a relationship.    | In Novera, `family_tree_id` is checked alongside `tree_member_id`. This ensures that both members involved in a parent-child relationship or a marriage belong to the same family tree. |
| Unique constraints     | Prevent duplicate values or combinations of values.                | The same global individual cannot be associated with the same family tree more than once.                                                                                               |
| Check constraints      | Restrict the values a column can contain.                          | `visibility` can only be `public` or `private`.                                                                                                                                         |
| Not-null constraints   | Require a value to be provided.                                    | Every tree member must have a defined sex.                                                                                                                                              |
| Partial unique indexes | Enforce uniqueness only for records matching a specific condition. | The `admin_unicity` index applies only to memberships where `role = 'admin'`. PostgreSQL therefore rejects a second administrator assignment for the same family tree.                  |


These mechanisms are evaluated by PostgreSQL when data is inserted or updated. If an operation violates a constraint, the database rejects it.
</details>

---

<details>
<summary><strong>Application-level responsibilities</strong></summary>

<br/>

Some business rules require more than checking the values or references involved in a single database operation. They may depend on several records, the current state of a family tree, or a sequence of actions.

These rules are not implemented through PostgreSQL constraints in this laboratory. They must be handled by the future application layer.

For example:

- **Administrator management:** The partial unique index prevents multiple administrators, but it does not guarantee that a tree always has one. Administrator succession and account deletion also require application logic.
- **Collaboration limits:** Enforcing a maximum number of co-administrators requires checking the existing memberships before accepting a new one.
- **Genealogical consistency:** Validating parent counts, parent sex, and husband/wife sex requires checking the profiles involved in each relationship.
- **Access control:** Determining whether a customer can view or modify a public or private tree requires authorization logic based on the user's identity and membership.
- **Genealogical consistency across relationships:** Detecting complex inconsistencies and cycles requires examining multiple relationships rather than validating a single record.

This distinction is intentional: PostgreSQL enforces the structural rules defined in the database, while the future application is responsible for coordinating business rules and user actions.
</details>

---
<br>
<br>


## 4. Implementation

### 4.1 Database Construction

The SQL scripts follow the execution order:

| Script             | Purpose                                             |
|--------------------|-----------------------------------------------------|
| `01_tables.sql`    | Creates the relational tables and their constraints |
| `02_seed_data.sql` | Inserts the demonstration dataset                   |
| `03_queries.sql`   | Contains the business queries                       |

The seed script is intended for an empty database.  
Its generated identifiers and relationship references depend on the insertion order used by the script.  



### 4.2 SQL Query Development

 [Ten business queries](sql/03_queries.sql) were developed and executed to demonstrate common genealogy platform operations:

1. Retrieve all members of a family tree.
2. Count members in each family tree.
3. Retrieve all collaborators of a family tree.
4. List all family trees associated with a customer.
5. Retrieve the parents of a member.
6. Retrieve the children of a member.
7. Retrieve siblings through shared parents.
8. Retrieve marriages in a family tree.
9. Search for a member by name within a tree.
10. Generate statistics for each family tree.

The queries use joins, common table expressions, aggregation, filtering, `ILIKE`, `DISTINCT`, and `COALESCE`.

---

## 5. Access Control, Performance and Backups

The following sections examine three important aspects of database administration from two perspectives: the current Novera laboratory environment, which uses a small dataset, and a hypothetical production environment where some tables could contain up to five million records.

The objective is to explain why the current implementation is appropriate for its scope and how the architecture and operational practices would need to evolve as the database grows.

### 5.1 Role Based Access Control

The security architecture was designed around two principles: 
- Separating database administration from application access
- Applying the principle of least privilege.

<details>
<summary><strong>Current implementation</strong></summary>

The database uses a two-layer role model, separating `LOGIN` identities from `NOLOGIN`functional permission roles.

| Identity          | Function                                   | Layer     | Privileges                          |
|-------------------|--------------------------------------------|-----------|-------------------------------------|
| postgres          | Database administration account            | `LOGIN`   | `SUPERUSER`                         |
| novera_app_read   | Role with read-only access privileges      | `NOLOGIN` | `SELECT`                            |
| novera_app_write  | Role with read and write access privileges | `NOLOGIN` | `SELECT` `INSERT` `UPDATE` `DELETE` |
| novera_test_read  | Test account with `novera_app_read` role   | `LOGIN`   | Inherited from `novera_app_read`    |
| novera_test_write | Test account with `novera_app_write` role  | `LOGIN`   | Inherited from `novera_app_write`   |

Except for `postgres`, both functional roles have `USAGE` on the `public` schema but no `CREATE` privilege.  
Application accounts can therefore access authorized database objects without being allowed to create new ones or modify the database structure.

This design centralizes permission management. When a new login account is created, it can inherit the appropriate permissions by becoming a member of an existing functional role, rather than receiving individual grants.
</details>

<details>
<summary><strong>Production considerations : additional roles</strong></summary>

For a production environment, the current two-role model would provide a starting point, but permissions should be refined according to the responsibilities of each service and operational process.

For example, additional roles could be considered:

| Role                | Function                                                                                          | Privileges                                                                  |
|---------------------|---------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------|
| Application runtime | Role dedicated to the application                                                                 | Only the table and operation privileges required by the application feature |
| Reporting           | Accessing data for reporting or analytics services                                                | `SELECT` on relevant tables                                                 |
| Database migration  | Role used by deployment processes to create or modify database objects during schema updates      | `SELECT` `INSERT` `UPDATE` `DELETE` `CREATE` on database objects            |
| Backup              | Dedicated to database backup operations                                                           | Only the privileges required by the selected backup strategy                |
| Monitoring          | Provides access to the database statistics and monitoring information needed by operational tools |                                                                             |
These roles would not necessarily correspond to individual human users. They would represent distinct technical responsibilities and could be assigned to dedicated service accounts.


Finally, if private family trees require access restrictions at the individual row level, PostgreSQL Row-Level Security (RLS) could be evaluated. This would provide an additional database-level access control mechanism, complementing application authorization.

</details>

### 5.2 Performance

The demonstration dataset contains only a small number of records in each table.  
In this context, sequential scans are generally efficient because PostgreSQL can read the entire table with very little overhead.
For this reason, no additional index was implemented.

<details>
<summary><strong>Production considerations : 5 million records</strong></summary>

Consider a production scenario in which `tree_members` contains five million records distributed across 100,000 family trees, with approximately 50 members per tree.

A query retrieving the members of one specific tree would need to identify only 50 records out of five million.  
Without an appropriate index, PostgreSQL may need to examine the entire table to find those records.

An index on `tree_members(family_tree_id)` could allow PostgreSQL to locate the entries associated with the requested tree directly, significantly reducing the number of records examined when the query is selective.

Other access patterns would also deserve attention:

- **Parent retrieval**  
An index on `tree_relationships(child_tree_member_id)` could improve queries retrieving the parents of a specific member. The existing unique index starts with `parent_tree_member_id`, so it is not equally suitable for searches using only the child identifier.


- **Marriage retrieval**  
An index beginning with `family_tree_id` on `tree_marriages` could be considered if retrieving all marriages belonging to a specific tree becomes a frequent operation.
 

- **Tree-specific member retrieval**  
The `family_tree_id` index could also support other queries filtering members by their tree, depending on their selectivity and execution plans.




In a production environment, index decisions should therefore be based on representative workloads, execution plans and measured performance. Additional indexes should only be retained when their benefits justify their storage and maintenance costs.
</details>

### 5.3 Backups

For the sake of the demonstration, a manual logical backup using PostgreSQL's `pg_dump` utility was used to then test recovery.  
The Custom archive format (`-Fc`) was selected because it supports compression, archive inspection and flexible restoration through `pg_restore`.

The backup was restored into a separate database, `novera_restore_test`, to avoid modifying the original database during recovery testing.
Go to the testing section


<details>
<summary><strong>Production considerations : larger databases</strong></summary>

For a database containing millions of records, the backup strategy would need to account for database size, backup duration, recovery objectives and service availability.

Several improvements could be introduced:

- **Automated backups**      
Schedule backups according to the business Recovery Point Objective (RPO), rather than relying on manual execution.


- **Backup retention**   
Keep multiple backup generations and define a retention policy to recover from accidental deletion or corruption.


- **Off-server storage**  
Store backup copies separately from the database server to reduce the risk of losing both the database and its backups in the same incident.


- **Parallel backup and restoration**  
Evaluate PostgreSQL's directory or parallel dump options to reduce backup and restoration time where the workload and infrastructure justify them.


- **Physical backups and WAL archiving**  
For larger or continuously operating databases, consider physical backup solutions combined with Write-Ahead Log (WAL) archiving. This can support Point-in-Time Recovery (PITR), allowing recovery to a specific moment rather than only to the time of the latest logical backup.


- **Regular recovery tests** 
Measure actual restoration time and verify that the recovery process meets the defined Recovery Time Objective (RTO).

The appropriate strategy would depend not only on the number of records, but also on database size, transaction volume, acceptable data loss and acceptable downtime.
</details>

<!--
**Illustrative evidence:**

![PostgreSQL backup archive](docs/screenshots/backup-archive.png)

*Suggested screenshot: PowerShell showing the generated backup file and its properties.*

![Restored database validation](docs/screenshots/restore-validation.png)

*Suggested screenshot: DBeaver showing the restored database and the verified record counts.*

The complete commands, verification results and operational limitations are documented in [`docs/operations.md`](docs/operations.md).
-->

---

## 6. Validation Results

The Novera database was validated through SQL execution, integrity checks, access-control tests, query analysis, and a complete backup and restore procedure. The tests were performed against the PostgreSQL database using DBeaver and PowerShell.

<br/>

### 6.1 Database Structure and Seed Data

The database schema was created and populated using the SQL scripts. 
The resulting structure was checked against the expected data model, including the seven tables, their different keys, constraints and the partial unique index.

The seed script was then executed against the empty database.
The resulting row counts were checked to confirm that the expected dataset had been loaded.

| Table                | Expected rows | Result  |
|----------------------|--------------:|---------|
| `customers`          |             6 | 6       |
| `family_trees`       |             4 | 4       |
| `tree_memberships`   |             8 | 8       |
| `individuals`        |            24 | 24      |
| `tree_members`       |            28 | 28      |
| `tree_relationships` |            30 | 30      |
| `tree_marriages`     |             9 | 9       |
| **Total**            |       **109** | **109** |

<details>
<summary>See test query</summary>

```sql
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
```
</details>

<details>
<summary>See test results screenshot</summary>

![total_dataset.jpg](images/total_dataset.jpg)
</details>

The resulting counts matched the expected dataset. The four family trees were present, including one tree without genealogical members, as intended by the data model.

<br/>
<br/>

### 6.2 Data Integrity Test: Administrator Uniqueness

A dedicated SQL test was created in `tests/admin_unicity.sql` to verify the partial unique index `admin_unicity`.

The test runs inside a transaction and follows this sequence:

1. Creates temporary test data: two customers and one family tree.
2. Assigns the first customer the `admin` role for that tree.
3. Attempts to assign the second customer the same role for the same tree.
4. Uses `ON CONFLICT ... DO NOTHING` to prevent the conflicting row from being inserted.
5. Counts the administrator memberships for the test tree.
6. Rolls back the transaction to avoid retaining test data.

[Go to admin_unicity code](tests/admin_unicity.sql)

<details>
<summary>The first admin is well created.</summary>

![admin_unicity_1stadmin.jpg](images/admin_unicity_1stadmin.jpg)
</details>

<details>
<summary>The second administrator membership was not inserted because it conflicted with the partial unique index.</summary>

![admin_unicity_2ndadmin.jpg](images/admin_unicity_2ndadmin.jpg)
</details>

<details>
<summary>The final count was <strong>one administrator</strong>.</summary>

![admin_unicity_count.jpg](images/admin_unicity_count.jpg)
</details>

<br/>
<br/>

### 6.3 SQL Query Validation

The [ten queries](sql/03_queries.sql) developed were executed and verified in DBeaver against the seeded database.

The tests covered the main operations expected from the data model:

| Query | Test performed                                            | Result                                |
|-------|-----------------------------------------------------------|---------------------------------------|
| 1     | Retrieve all members belonging to a selected family tree. | [SUCCESS](images/query_01_result.jpg) |
| 2     | Retrieve family trees' member count.                      | [SUCCESS](images/query_02_result.jpg) |
| 3     | Retrieve the customers collaborating on a tree.           | [SUCCESS](images/query_03_result.jpg) |
| 4     | Retrieve the trees associated with a customer.            | [SUCCESS](images/query_04_result.jpg) |
| 5     | Retrieve the parents of a selected member.                | [SUCCESS](images/query_05_result.jpg) |
| 6     | Retrieve the children of a selected member.               | [SUCCESS](images/query_06_result.jpg) |
| 7     | Retrieve the siblings of a selected member.               | [SUCCESS](images/query_07_result.jpg) |
| 8     | Retrieve marriages for a family tree.                     | [SUCCESS](images/query_08_result.jpg) |
| 9     | Search for a person by first or last name within a tree.  | [SUCCESS](images/query_09_result.jpg) |
| 10    | Retrieve statistics for all family trees.                 | [SUCCESS](images/query_10_result.jpg) |

<br/>
<br/>

### 6.4 Access Control Validation

The access-control configuration was tested using two separate login accounts assigned to different functional roles.

- `novera_test_read` was assigned to `novera_app_read`.
- `novera_test_write` was assigned to `novera_app_write`.

The tests were performed by connecting to the database with each account and attempting both permitted and prohibited operations listed in [tests/access_control.sql](tests/access_control.sql).

Results were in line with expectations for both read and write accounts.  


| Test performed | `novera_test_read`                                 | `novera_test_write`                                  |
|----------------|----------------------------------------------------|------------------------------------------------------|
| Read           | [ALLOWED](images/rbac_readaccount_readresult.jpg)  | [ALLOWED](images/rbac_writeaccount_readresult.jpg)   |
| Write          | [DENIED](images/rbac_readaccount_writeresult.jpg)  | [ALLOWED](images/rbac_writeaccount_writeresult.jpg)  |
| Update         | [DENIED](images/rbac_readaccount_updateresult.jpg) | [ALLOWED](images/rbac_writeaccount_updateresult.jpg) |
| Delete         | [DENIED](images/rbac_readaccount_deleteresult.jpg) | [ALLOWED](images/rbac_writeaccount_deleteresult.jpg) |
| Create table   | [DENIED](images/rbac_readaccount_createresult.jpg) | [DENIED](images/rbac_writeaccount_createresult.jpg)  |

<br/>
<br/>

### 6.5 Performance Analysis

As explained in Section 5.2, no additional performance optimization was considered necessary for this laboratory, given the small size of the demonstration dataset. PostgreSQL primarily relies on sequential scans, which are efficient for tables containing only a limited number of records.

A performance optimization strategy, such as introducing additional indexes, would be more relevant with a significantly larger dataset or when query performance becomes a concern.

In such a scenario, the process would begin by establishing a performance baseline. Representative queries would be analysed using `EXPLAIN` and `EXPLAIN ANALYZE` to examine their execution plans and measure their execution times. After implementing the proposed optimization, the same queries would be analysed again under comparable conditions. The results would then be compared to assess whether the changes provide a measurable performance improvement.

<br/>
<br/>

### 6.6 Backup and Restore Validation

A backup and restore procedure was performed to verify that the `novera` database could be exported, restored, and used independently of the original database.
It follows 4 steps detailed below using command referenced in [tests/backup.ps1](tests/backup.ps1).

<details>
<summary><strong>Backup Creation</strong></summary>

A logical backup was created using PostgreSQL's `pg_dump` utility in custom format (`-F c`), with the technical administrator account.

The custom format was selected because it provides:
- Compression to reduce archive size.
- Selective restoration of database objects.
- Archive inspection using `pg_restore --list`.

The generated file was then checked using PowerShell :
```pwsh
Name                     Length LastWriteTime      
----                     ------ -------------      
novera_2026-12-09.backup  23326 09/12/2026 11:47:19
```
</details>

<details>
<summary><strong>Archive Inspection</strong></summary>

Before restoring the database, the archive contents were inspected with `pg_restore`.  
It confirmed the presence of the expected database objects, including:
- Seven tables and their data.
- Seven identity sequences.
- Fourteen constraints.
- Eight foreign keys.
- The `admin_unicity` index.
- Access-control entries (ACLs).

<details>
<summary>See command result</summary>

```pwsh
5093; 0 0 ACL - SCHEMA public pg_database_owner
220; 1259 16841 TABLE public customers postgres
5094; 0 0 ACL public TABLE customers postgres
219; 1259 16840 SEQUENCE public customers_customer_id_seq postgres
224; 1259 16861 TABLE public family_trees postgres
5095; 0 0 ACL public TABLE family_trees postgres
223; 1259 16860 SEQUENCE public family_trees_family_tree_id_seq postgres
222; 1259 16854 TABLE public individuals postgres
5096; 0 0 ACL public TABLE individuals postgres
221; 1259 16853 SEQUENCE public individuals_individual_id_seq postgres
232; 1259 16949 TABLE public tree_marriages postgres
5097; 0 0 ACL public TABLE tree_marriages postgres
231; 1259 16948 SEQUENCE public tree_marriages_tree_marriage_id_seq postgres
228; 1259 16899 TABLE public tree_members postgres
5098; 0 0 ACL public TABLE tree_members postgres
227; 1259 16898 SEQUENCE public tree_members_tree_member_id_seq postgres
226; 1259 16873 TABLE public tree_memberships postgres
5099; 0 0 ACL public TABLE tree_memberships postgres
225; 1259 16872 SEQUENCE public tree_memberships_tree_membership_id_seq postgres
230; 1259 16926 TABLE public tree_relationships postgres
5100; 0 0 ACL public TABLE tree_relationships postgres
229; 1259 16925 SEQUENCE public tree_relationships_tree_relationship_id_seq postgres
5074; 0 16841 TABLE DATA public customers postgres
5078; 0 16861 TABLE DATA public family_trees postgres
5076; 0 16854 TABLE DATA public individuals postgres
5086; 0 16949 TABLE DATA public tree_marriages postgres
5082; 0 16899 TABLE DATA public tree_members postgres
5080; 0 16873 TABLE DATA public tree_memberships postgres
5084; 0 16926 TABLE DATA public tree_relationships postgres
5101; 0 0 SEQUENCE SET public customers_customer_id_seq postgres
5102; 0 0 SEQUENCE SET public family_trees_family_tree_id_seq postgres
5103; 0 0 SEQUENCE SET public individuals_individual_id_seq postgres
5104; 0 0 SEQUENCE SET public tree_marriages_tree_marriage_id_seq postgres
5105; 0 0 SEQUENCE SET public tree_members_tree_member_id_seq postgres
5106; 0 0 SEQUENCE SET public tree_memberships_tree_membership_id_seq postgres
5107; 0 0 SEQUENCE SET public tree_relationships_tree_relationship_id_seq postgres
4892; 2606 16852 CONSTRAINT public customers customers_email_key postgres
4894; 2606 16850 CONSTRAINT public customers customers_pkey postgres
4898; 2606 16871 CONSTRAINT public family_trees family_trees_pkey postgres
4896; 2606 16859 CONSTRAINT public individuals individuals_pkey postgres
4915; 2606 16962 CONSTRAINT public tree_marriages tree_marriages_husband_tree_member_id_wife_tree_member_id_key postgres
4917; 2606 16960 CONSTRAINT public tree_marriages tree_marriages_pkey postgres
4905; 2606 16914 CONSTRAINT public tree_members tree_members_individual_id_family_tree_id_key postgres
4907; 2606 16910 CONSTRAINT public tree_members tree_members_pkey postgres
4901; 2606 16886 CONSTRAINT public tree_memberships tree_memberships_customer_id_family_tree_id_key postgres
4903; 2606 16884 CONSTRAINT public tree_memberships tree_memberships_pkey postgres
4911; 2606 16937 CONSTRAINT public tree_relationships tree_relationships_parent_tree_member_id_child_tree_member__key postgres
4913; 2606 16935 CONSTRAINT public tree_relationships tree_relationships_pkey postgres
4909; 2606 16912 CONSTRAINT public tree_members uq_tree_members_member_tree postgres
4899; 1259 16897 INDEX public admin_unicity postgres
4922; 2606 16943 FK CONSTRAINT public tree_relationships fk_tree_members_same_tree_id_child postgres
4924; 2606 16963 FK CONSTRAINT public tree_marriages fk_tree_members_same_tree_id_husband postgres
4923; 2606 16938 FK CONSTRAINT public tree_relationships fk_tree_members_same_tree_id_parent postgres
4925; 2606 16968 FK CONSTRAINT public tree_marriages fk_tree_members_same_tree_id_wife postgres
4920; 2606 16920 FK CONSTRAINT public tree_members tree_members_family_tree_id_fkey postgres
4921; 2606 16915 FK CONSTRAINT public tree_members tree_members_individual_id_fkey postgres
4918; 2606 16887 FK CONSTRAINT public tree_memberships tree_memberships_customer_id_fkey postgres
4919; 2606 16892 FK CONSTRAINT public tree_memberships tree_memberships_family_tree_id_fkey postgres
```
</details>

</details>

<details>
<summary><strong>Restore Procedure</strong></summary>

To avoid overwriting the original database, the restore operation was tested against a separate, empty database named `novera_restore_test`.

The restore operation completed without errors.
</details>

<details>
<summary><strong>Post-Restore Validation</strong></summary>

After restoration, the number of records in each table was checked and compared with the original database.

<details>
<summary>See count result</summary>

![backup_restore_count.jpg](images/backup_restore_count.jpg)
</details>

All table counts matched the original dataset.  
The structural elements were also checked: the restored database contained the `admin_unicity` index and the expected foreign keys.

Finally, a functional query joining `tree_memberships` and `customers` was executed against `novera_restore_test`. It returned the expected collaborators for family tree 1:

```sql
SELECT
    c.customer_id,
    c.email,
    tm.role
FROM tree_memberships tm
JOIN customers c
    ON tm.customer_id = c.customer_id
WHERE tm.family_tree_id = 1
ORDER BY tm.role;
```


<details>
<summary>See result</summary>

![backup_restore_admin.jpg](images/backup_restore_admin.jpg)
</details>

This final check confirmed that the restored data could also be queried through the expected relationships.

</details>

<br/>
<br/>

### 6.7 Overall Validation Summary

The tests confirmed the following results:

| Area               | Validation performed                                                               | Result                                                      |
|--------------------|------------------------------------------------------------------------------------|-------------------------------------------------------------|
| Database structure | Seven tables and their constraints checked.                                        | Expected structure present.                                 |
| Seed data          | Row counts checked across all tables.                                              | 109 records loaded as expected.                             |
| Data integrity     | Partial unique index tested with a conflicting administrator assignment.           | Second administrator assignment prevented.                  |
| SQL queries        | Ten queries executed and their results checked.                                    | All ten queries verified.                                   |
| Access control     | Read-only and read/write accounts tested with permitted and prohibited operations. | Configured permissions behaved as expected.                 |
| Performance        | Execution plans analysed and two candidate indexes tested temporarily.             | No additional index retained for the small dataset.         |
| Backup and restore | Custom-format backup inspected, restored to a separate database, and checked.      | Data and tested structural elements recovered successfully. |

---

## 7. Repository Structure

```text
.
├── README.md
├── backups/
│   └── novera_2026-12-09.backup
├── docs/
│   ├── data-model.md
│   ├── operations.md
│   └── security.md
├── images/
│   └── [...]
├── sql/
│   ├── 01_tables.sql
│   ├── 02_seed_data.sql
│   └── 03_queries.sql
└── tests/
    ├── access_control.sql
    ├── admin_unicity.sql
    └── backup.ps1
```

| Directory  | Purpose                                                     |
|------------|-------------------------------------------------------------|
| `backups/` | Tested PostgreSQL logical backup                            |
| `docs/`    | Detailed data model, security and operations documentation  |
| `images/`  | Screenshots and illustration images                         |
| `sql/`     | Database structure, demonstration data and business queries |
| `tests/`   | Validation tests                                            |

---

## 8. Limitations and Future Improvements

### Current Limitations

- No application layer or application-level authorization workflow has been implemented.
- Complex genealogy validation remains outside the database scope.
- The seed script depends on an empty database and insertion order.
- Performance tests use a small demonstration dataset.
- No large-scale performance benchmark has been performed.
- Backup operations remain manual.
- No automated backup retention or WAL archiving is configured.
- Role and permission configuration was performed through DBeaver rather than maintained as a reproducible SQL deployment script.

### Potential Improvements

- Develop an application layer with explicit authorization workflows.
- Implement application-level genealogy validation.
- Introduce reproducible SQL scripts for role and permission configuration.
- Evaluate additional indexes using representative production-scale workloads.
- Automate backup scheduling and retention.
- Configure and test WAL archiving and Point-in-Time Recovery.
- Expand automated database integrity and regression testing.

These improvements are not part of the current implementation.

---

## 9. References

- [PostgreSQL Documentation — Version 18](https://www.postgresql.org/docs/18/)
- [PostgreSQL — Constraints](https://www.postgresql.org/docs/18/ddl-constraints.html)
- [PostgreSQL — Indexes](https://www.postgresql.org/docs/18/indexes.html)
- [PostgreSQL — EXPLAIN](https://www.postgresql.org/docs/18/using-explain.html)
- [PostgreSQL — Database Roles](https://www.postgresql.org/docs/18/user-manag.html)
- [PostgreSQL — pg_dump](https://www.postgresql.org/docs/18/app-pgdump.html)
- [PostgreSQL — pg_restore](https://www.postgresql.org/docs/18/app-pgrestore.html)
- [DBeaver Documentation](https://dbeaver.com/docs/dbeaver/)

---

## Author

**[Your Name]**  
[Professional title]

- LinkedIn: [Your LinkedIn profile]
- GitHub: [Your GitHub profile]

---

*Last updated: December 2026*  
*This project was developed in an isolated local laboratory environment for educational and portfolio purposes.*