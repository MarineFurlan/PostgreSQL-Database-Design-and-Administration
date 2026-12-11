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

![Logical_db_design.png](images/Logical_db_design.png)

<br/>
<br/>

### 3.1 Key Design Decisions

<br/>

<details>
<summary><strong>Difference between individuals and members</strong></summary>

On genealogy platforms, due to the customer creation of its own tree, a lot of error happens.  
Therefore, the same person may appear in multiple family trees created by different customers.  
Without a clear separation between global identities and tree-specific information, the database could store the same person as several unrelated individuals.

To avoid this, the `individuals` and `tree_members` tables serve two distinct purposes:

- `individuals` represents a person's global identity within Novera.
- `tree_members` stores that person's genealogical profile within a specific family tree.

For instance, Alice Martin appears in both the Martin family tree and the Bernard family tree.  
In the database, both profiles reference the same global identity (`individual_id = 5`), but each has its own `tree_member_id` and its own genealogical relationships.  
Alice can therefore have different parents in the two trees while still being associated with the same global identity.

This separation avoids duplicating global identities while preserving the ability to represent different genealogical information depending on the family tree.
</details>

---

<details>
<summary><strong>Difference between individuals and customers</strong></summary>

Customer accounts and genealogical individuals represent two different concepts.

A customer is someone who uses the Novera platform, whereas an individual is a person referenced in a family tree.  
A customer does not necessarily have to appear in any family tree, and an individual represented in a tree does not necessarily have a Novera account.

Keeping Alice as example, she can be a customer who manages the Martin family tree without being represented as a genealogical member in that tree.  
Conversely, her grandparents can appear in the tree without having any customer account.

The `tree_memberships` table was introduced to keep these concepts separate. It associates customer accounts with family trees and defines their collaboration roles through `admin` and `co-admin`.  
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

Marriage records are stored in a separate `tree_marriages` table because they represent a different type of relationship and contain their own attributes, such as marriage date, marriage place and divorce date.  
For instance, if Alice marries David and later marries Michael, the database can store two separate marriage records for Alice without changing her genealogical profile.

Separating these relationships keeps the model easier to extend and avoids mixing different types of genealogical associations in a single table.
</details>

---

<details>
<summary><strong>Normalization</strong></summary>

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

<details>
<summary><strong>Structural integrity constraints</strong></summary>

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

This is the visual structure of the three family trees containing data :
<details>
<summary>Show the family trees</summary>

![family_trees.jpg](images/3_family_trees.jpg)

</details>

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
| Backup              | Dedicated to database backup operations,                                                          | Only the privileges required by the selected backup strategy                |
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


### 6.3 SQL Query Validation

The [ten queries](sql/03_queries.sql) developed were executed and verified in DBeaver against the seeded database.

The tests covered the main operations expected from the data model:

| Query | Test performed                                            | Result                                                                                                |
|-------|-----------------------------------------------------------|-------------------------------------------------------------------------------------------------------|
| 1     | Retrieve all members belonging to a selected family tree. | <details> <summary>SUCCESS</summary>    ![query_01_result.jpg](images/query_01_result.jpg) </details> |
| 2     | Retrieve family trees' member count.                      | <details> <summary>SUCCESS</summary>    ![query_02_result.jpg](images/query_02_result.jpg) </details> |
| 3     | Retrieve the customers collaborating on a tree.           | <details> <summary>SUCCESS</summary>    ![query_03_result.jpg](images/query_03_result.jpg) </details> |
| 4     | Retrieve the trees associated with a customer.            | <details> <summary>SUCCESS</summary>    ![query_04_result.jpg](images/query_04_result.jpg) </details> |
| 5     | Retrieve the parents of a selected member.                | <details> <summary>SUCCESS</summary>    ![query_05_result.jpg](images/query_05_result.jpg) </details> |
| 6     | Retrieve the children of a selected member.               | <details> <summary>SUCCESS</summary>    ![query_06_result.jpg](images/query_06_result.jpg) </details> |
| 7     | Retrieve the siblings of a selected member.               | <details> <summary>SUCCESS</summary>    ![query_07_result.jpg](images/query_07_result.jpg) </details> |
| 8     | Retrieve marriages for a family tree.                     | <details> <summary>SUCCESS</summary>    ![query_08_result.jpg](images/query_08_result.jpg) </details> |
| 9     | Search for a person by first or last name within a tree.  | <details> <summary>SUCCESS</summary>    ![query_09_result.jpg](images/query_09_result.jpg) </details> |
| 10    | Retrieve statistics for all family trees.                 | <details> <summary>SUCCESS</summary>    ![query_10_result.jpg](images/query_10_result.jpg) </details> |

All ten queries were executed and their results checked in DBeaver. The tests covered filtering, joins, aggregation, common table expressions, derived relationships, and case-insensitive search.

**Evidence to include:**
- *Figure 4 – Query validation examples:* DBeaver screenshots showing representative results for queries 1, 3, 5, 7, 8, and 10.
- The complete `sql/03_queries.sql` file can be referenced as the source of all ten queries. There is no need to include ten separate screenshots if the selected examples demonstrate the different query patterns.

### 6.4 Access Control Validation

The access-control configuration was tested using two separate login accounts assigned to different functional roles.

- `novera_test_read` was assigned to `novera_app_read`.
- `novera_test_write` was assigned to `novera_app_write`.

The tests were performed by connecting to the database with each account and attempting both permitted and prohibited operations.

**Read-only account (`novera_test_read`):**

1. Executed a `SELECT` query on `customers`: access was granted and the customer records were returned.
2. Attempted an `INSERT` into `customers`: PostgreSQL rejected the operation with a permission error.
3. Attempted `UPDATE` and `DELETE` operations: both were rejected.
4. Attempted to create a table in the `public` schema: PostgreSQL rejected the operation.

**Read/write account (`novera_test_write`):**

1. Executed a `SELECT` query: access was granted.
2. Inserted a test customer: the operation succeeded and a new customer record was created.
3. Updated the test customer's email address: the operation succeeded.
4. Deleted the test customer: the operation succeeded.
5. Attempted to create a table in the `public` schema: PostgreSQL rejected the operation because the account did not have schema creation privileges.

The tests confirmed the intended separation: the read-only account could retrieve data but could not modify it, while the read/write account could perform the four granted data operations. Neither account could create database objects in the `public` schema.

The temporary customer used for the write test was deleted afterwards.

**Evidence to include:**
- *Figure 5 – Read-only access:* successful `SELECT` result and a rejected write operation.
- *Figure 6 – Read/write access:* successful `INSERT`, `UPDATE`, and `DELETE` operations.
- *Figure 7 – Schema protection:* rejected `CREATE TABLE` operation.
- If available, include DBeaver connection details showing which test account was used for each test. Do not expose account passwords.

### 6.5 Performance Analysis

Query execution plans were examined using `EXPLAIN` and `EXPLAIN ANALYZE`. The purpose was to understand how PostgreSQL executed representative queries and whether additional indexes would provide a measurable benefit with the current dataset.

The analysis showed that PostgreSQL frequently selected sequential scans. This was expected because the tables contain only a small number of records: for example, `tree_members` contains 28 rows and `tree_relationships` contains 30.

Several representative queries were examined:

- **Query 1 – Members of a tree:** PostgreSQL used a sequential scan on `tree_members`. The execution returned 13 rows, removed 15 rows by the filter, and took approximately **0.034 ms**.
- **Query 7 – Siblings:** the execution plan included sequential scans on `tree_relationships`, a hash join, and index lookups on `tree_members`. The query returned three siblings and took approximately **0.381 ms**.
- **Query 8 – Marriages:** PostgreSQL combined scans and joins across the marriage and member tables. The query returned three records and took approximately **0.185 ms**.
- **Query 10 – Statistics:** PostgreSQL scanned the relevant tables, aggregated the results, and joined the counts to the family trees. It returned four rows and took approximately **0.278 ms**.

Two candidate indexes were also tested temporarily:

- `tree_members(family_tree_id)`, intended to support retrieving members belonging to one tree.
- `tree_relationships(child_tree_member_id)`, intended to support retrieving the parents of a member.

With the current dataset, PostgreSQL continued to favour sequential scans. The measured execution times did not demonstrate a meaningful performance improvement, so both test indexes were dropped. The original index configuration was retained.

The conclusion is that the current dataset is too small to justify adding indexes solely for performance. The analysis nevertheless identified potential indexes to evaluate if the database grows significantly, particularly on frequently filtered columns such as `family_tree_id` and `child_tree_member_id`.

**Evidence to include:**
- *Figure 8 – Query 1 execution plan:* `EXPLAIN ANALYZE` showing the sequential scan and execution time.
- *Figure 9 – Query 7 execution plan:* joins and index lookups used to derive siblings.
- *Figure 10 – Index comparison:* before-and-after execution results for the two temporary indexes, if the original measurements are available.
- The screenshots should show the SQL query and its execution plan or result together where possible.

### 6.6 Backup and Restore Validation

A logical backup of the `novera` database was created using PostgreSQL's `pg_dump` utility in custom format.

The resulting archive was named `novera_2026-12-09.backup` and had a size of **23,326 bytes**. Its contents were inspected with `pg_restore --list` before attempting a restore.

The archive inspection confirmed that it contained the expected database objects and data, including:
- Seven tables and their data.
- Seven identity sequences.
- Fourteen constraints.
- Eight foreign keys.
- The `admin_unicity` index.
- Access-control entries included in the database dump.

The restore procedure was then tested against a separate, empty database named `novera_restore_test`, rather than overwriting the original database.

After restoration, the table counts were checked again:

| Table                | Restored rows |
|----------------------|--------------:|
| `customers`          |             6 |
| `family_trees`       |             4 |
| `tree_memberships`   |             8 |
| `individuals`        |            24 |
| `tree_members`       |            28 |
| `tree_relationships` |            30 |
| `tree_marriages`     |             9 |
| **Total**            |       **109** |

The restored database also contained the `admin_unicity` index and the expected foreign keys. A functional query joining `tree_memberships` and `customers` was executed against the restored database. It returned the expected collaborators for family tree 1: Alice with the `admin` role and Bob with the `co-admin` role.

The restore therefore recovered both the seeded data and the checked structural elements needed for the tested query.

**Evidence to include:**
- *Figure 11 – Backup creation:* PowerShell output showing the successful `pg_dump` command.
- *Figure 12 – Archive inspection:* `pg_restore --list` output showing the archive contents.
- *Figure 13 – Restore operation:* PowerShell output showing the successful restore into `novera_restore_test`.
- *Figure 14 – Restored data verification:* table counts from the restored database.
- *Figure 15 – Functional restore test:* query result showing Alice as administrator and Bob as co-administrator.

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

These results validate the database implementation and the operations tested within this laboratory. They do not demonstrate application-level authorization, large-scale performance, automated backup procedures, point-in-time recovery, or business rules explicitly assigned to an application layer. Those remain outside the implemented scope.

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
│   ├── 3_family_trees.jpg
│   ├── Familytree_Bernard.png
│   ├── Familytree_Extended.png
│   ├── Familytree_Bernard.png
│   └── Logical_design_novera.png
├── sql/
│   ├── 01_tables.sql
│   ├── 02_seed_data.sql
│   └── 03_queries.sql
└── tests/
    └── admin_unicity.sql
```

| Directory  | Purpose                                                     |
|------------|-------------------------------------------------------------|
| `backups/` | Tested PostgreSQL logical backup                            |
| `docs/`    | Detailed data model, security and operations documentation  |
| `images/`  | Screenshots and illustration images                         |
| `sql/`     | Database structure, demonstration data and business queries |
| `tests/`   | SQL integrity test                                          |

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