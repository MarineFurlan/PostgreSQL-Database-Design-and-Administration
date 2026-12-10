# Relational database design and administration

**Status:** 🟢 Completed

---

## Table of Contents

- [1. Introduction](#1-introduction)
- [2. Objectives](#2-objectives)
- [3. Architecture and Data Model](#3-architecture-and-data-model)
- [4. Implementation](#4-implementation)
- [5. Technical Engineering](#5-technical-engineering)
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

### 5.1 Access Control

The security architecture was designed around two principles: separating database administration from application access, and applying the principle of least privilege.

**Current implementation**

The database uses a two-layer role model, separating login identities from functional permission roles.

- **`postgres`** is the technical administrator account. It retains the privileges required for database administration and maintenance. It is not intended for regular application access.
- **`novera_app_read`** is a `NOLOGIN` role providing read-only access through `SELECT` privileges on the seven application tables.
- **`novera_app_write`** is a `NOLOGIN` role providing `SELECT`, `INSERT`, `UPDATE` and `DELETE` privileges on those tables.
- **`novera_test_read`** and **`novera_test_write`** are separate login accounts assigned to their corresponding functional roles.

Both functional roles have `USAGE` on the `public` schema but no `CREATE` privilege. Application accounts can therefore access authorized database objects without being allowed to create new ones or modify the database structure.

This design centralizes permission management. When a new login account is created, it can inherit the appropriate permissions by becoming a member of an existing functional role, rather than receiving individual grants.

The configuration was performed through DBeaver and validated using separate database connections. Read and write operations produced the expected results, while unauthorized operations were rejected.

**Production considerations**

For a production environment, the current two-role model would provide a starting point, but permissions should be refined according to the responsibilities of each service and operational process.

For example, additional roles could be considered:

- **Application runtime role:** Dedicated to the application, with only the table and operation privileges required by its actual features. The current `novera_app_write` role grants write access to every application table; a production implementation could restrict this further.
- **Reporting role:** Provides read-only access to the data required by reporting or analytics services, without granting access to every table.
- **Database migration role:** Used by deployment processes to create or modify database objects during schema updates. These privileges should remain separate from the application's regular runtime permissions.
- **Backup role:** Dedicated to database backup operations, with only the privileges required by the selected backup strategy.
- **Monitoring role:** Provides access to the database statistics and monitoring information needed by operational tools, without granting application write privileges.

These roles would not necessarily correspond to individual human users. They would represent distinct technical responsibilities and could be assigned to dedicated service accounts.

The `postgres` superuser account would remain reserved for exceptional administrative operations. It should not be used by the application or routine automation.

Finally, if private family trees require access restrictions at the individual row level, PostgreSQL Row-Level Security (RLS) could be evaluated. This would provide an additional database-level access control mechanism, complementing application authorization.

These production-oriented roles and mechanisms are design considerations only. They have not been implemented or tested in this laboratory.

### 5.2 Performance

**Current implementation**

The demonstration dataset contains only a small number of records in each table. In this context, sequential scans are generally efficient because PostgreSQL can read the entire table with very little overhead.

Two additional indexes were temporarily tested:

- `tree_members(family_tree_id)`
- `tree_relationships(child_tree_member_id)`

Neither provided a meaningful performance improvement on the current dataset. Both were removed after testing, restoring the original index configuration.

This illustrates why indexes should not be added systematically: they consume storage and introduce additional maintenance work whenever indexed data is modified.

**Theoretical considerations — 5 million records**

Consider a production scenario in which `tree_members` contains five million records distributed across 100,000 family trees, with approximately 50 members per tree.

A query retrieving the members of one specific tree would need to identify only 50 records out of five million.

Without an appropriate index, PostgreSQL may need to examine the entire table to find those records.

An index on `tree_members(family_tree_id)` could allow PostgreSQL to locate the entries associated with the requested tree directly, significantly reducing the number of records examined when the query is selective.

Other access patterns would also deserve attention:

- **Parent retrieval:** An index on `tree_relationships(child_tree_member_id)` could improve queries retrieving the parents of a specific member. The existing unique index starts with `parent_tree_member_id`, so it is not equally suitable for searches using only the child identifier.
- **Marriage retrieval:** An index beginning with `family_tree_id` on `tree_marriages` could be considered if retrieving all marriages belonging to a specific tree becomes a frequent operation.
- **Tree-specific member retrieval:** The `family_tree_id` index could also support other queries filtering members by their tree, depending on their selectivity and execution plans.

Composite indexes may also be appropriate when queries regularly filter or join using several columns. Their column order matters because PostgreSQL can efficiently use an index according to its leading columns.

However, an index does not automatically guarantee better performance. Its usefulness depends on data distribution, query selectivity, the amount of data retrieved and the execution plan selected by PostgreSQL.

For example, a query requesting statistics for every family tree must process data across the entire dataset. A sequential scan may remain more efficient than repeatedly accessing an index.

In a production environment, index decisions should therefore be based on representative workloads, execution plans and measured performance. Additional indexes should only be retained when their benefits justify their storage and maintenance costs.

### 5.3 Backups

**Current implementation**

For the current small database, a manual logical backup using PostgreSQL's `pg_dump` utility was sufficient.

The Custom archive format (`-Fc`) was selected because it supports compression, archive inspection and flexible restoration through `pg_restore`.

The backup was restored into a separate database, `novera_restore_test`, to avoid modifying the original database during recovery testing.

The restored database was validated by comparing record counts, checking constraints and indexes, and executing an existing business query.

This approach was appropriate for the laboratory because the database is small, the backup process is simple and a complete restoration can be performed without complex infrastructure.

**Production considerations — larger databases**

For a database containing millions of records, the backup strategy would need to account for database size, backup duration, recovery objectives and service availability.

Several improvements could be introduced:

- **Automated backups:** Schedule backups according to the business Recovery Point Objective (RPO), rather than relying on manual execution.
- **Backup retention:** Keep multiple backup generations and define a retention policy to recover from accidental deletion or corruption.
- **Off-server storage:** Store backup copies separately from the database server to reduce the risk of losing both the database and its backups in the same incident.
- **Parallel backup and restoration:** Evaluate PostgreSQL's directory or parallel dump options to reduce backup and restoration time where the workload and infrastructure justify them.
- **Physical backups and WAL archiving:** For larger or continuously operating databases, consider physical backup solutions combined with Write-Ahead Log (WAL) archiving. This can support Point-in-Time Recovery (PITR), allowing recovery to a specific moment rather than only to the time of the latest logical backup.
- **Regular recovery tests:** Measure actual restoration time and verify that the recovery process meets the defined Recovery Time Objective (RTO).

The appropriate strategy would depend not only on the number of records, but also on database size, transaction volume, acceptable data loss and acceptable downtime.

The current implementation provides a tested manual logical backup and restoration procedure. Automated backups, retention policies, global role backups and WAL-based recovery have not been implemented.

<!--
**Illustrative evidence:**

![PostgreSQL backup archive](docs/screenshots/backup-archive.png)

*Suggested screenshot: PowerShell showing the generated backup file and its properties.*

![Restored database validation](docs/screenshots/restore-validation.png)

*Suggested screenshot: DBeaver showing the restored database and the verified record counts.*

The complete commands, verification results and operational limitations are documented in [`docs/operations.md`](docs/operations.md).
-->

## 6. Validation Results

The database implementation was validated through SQL execution, integrity testing, permission testing, performance analysis and backup restoration.

### 6.1 Dataset Verification

The demonstration dataset contained the following records:

| Table                | Verified records |
|----------------------|-----------------:|
| `customers`          |                6 |
| `family_trees`       |                4 |
| `tree_memberships`   |                8 |
| `individuals`        |               24 |
| `tree_members`       |               28 |
| `tree_relationships` |               30 |
| `tree_marriages`     |                9 |
| **Total**            |          **109** |

### 6.2 Functional and Integrity Tests

| Test                                                  | Result |
|-------------------------------------------------------|--------|
| Execution of the ten business queries                 | Passed |
| Prevention of a second administrator on the same tree | Passed |
| Transaction rollback after the integrity test         | Passed |

The `admin_unicity` test runs inside a transaction and ends with a rollback, preventing test data from remaining in the database.

### 6.3 Permission Tests

Tests were performed using separate PostgreSQL connections.

| Operation                | Read-only account | Read/write account |
|--------------------------|-------------------|--------------------|
| SELECT                   | Allowed           | Allowed            |
| INSERT                   | Denied            | Allowed            |
| UPDATE                   | Denied            | Allowed            |
| DELETE                   | Denied            | Allowed            |
| CREATE TABLE in `public` | Denied            | Denied             |

All executed permission tests produced the expected results.

The write account successfully inserted a customer, updated the record and deleted it. The read-only account was denied write operations.

### 6.4 Restoration Tests

The backup was restored into `novera_restore_test`.

| Validation                                    | Result |
|-----------------------------------------------|--------|
| Restoration completed without errors          | Passed |
| Record counts matched the original database   | Passed |
| `admin_unicity` index restored                | Passed |
| Eight foreign keys restored                   | Passed |
| Existing business query executed successfully | Passed |

The restored database returned the expected customer memberships for the tested family tree.

### 6.5 Performance Analysis Outcome

The two candidate indexes evaluated during the performance analysis were removed after testing.

The initial index configuration was restored. The results demonstrate query planner behavior on the current dataset but do not establish production performance guarantees.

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
├── sql/
│   ├── 01_tables.sql
│   ├── 02_seed_data.sql
│   └── 03_queries.sql
└── tests/
    └── admin_unicity.sql
```

| Directory  | Purpose                                                     |
|------------|-------------------------------------------------------------|
| `sql/`     | Database structure, demonstration data and business queries |
| `tests/`   | SQL integrity test                                          |
| `docs/`    | Detailed data model, security and operations documentation  |
| `backups/` | Tested PostgreSQL logical backup                            |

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