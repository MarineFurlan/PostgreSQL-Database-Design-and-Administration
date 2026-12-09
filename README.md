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

The laboratory was implemented and tested locally using PostgreSQL. Application development and application-level business workflows were deliberately excluded from its scope.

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

[`Familytree_Bernard.png`](images/Familytree_Bernard.png)  
[`Familytree_Extended.png`](images/Familytree_Extended.png)  
[`Familytree_Martin.png`](images/Familytree_Martin.png)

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

## 5. Technical Engineering


### 5.1 Security Architecture

The database security model follows the principle of least privilege and separates technical administration from application access.

A two-layer role model was implemented:

| Role                | LOGIN | Purpose                               |
|---------------------|-------|---------------------------------------|
| `postgres`          | Yes   | Technical database administration     |
| `novera_app_read`   | No    | Read-only functional permissions      |
| `novera_app_write`  | No    | Read and write functional permissions |
| `novera_test_read`  | Yes   | Read-only test identity               |
| `novera_test_write` | Yes   | Read/write test identity              |

Functional roles centralize permissions. Login accounts inherit privileges from their assigned role.

**Implemented permissions:**

- `USAGE` on the `public` schema.
- `SELECT` for the read-only role.
- `SELECT`, `INSERT`, `UPDATE` and `DELETE` for the read/write role.
- No `CREATE` privilege on the `public` schema.
- No additional direct privileges on identity sequences.

Role configuration was performed through DBeaver.

Detailed configuration and test results are available in [`docs/security.md`](docs/security.md).

### 5.2 Performance and Index Analysis

PostgreSQL execution plans were examined using `EXPLAIN` and `EXPLAIN ANALYZE`.

The analysis focused on:

- Sequential scans and index scans.
- Estimated and actual row counts.
- Join strategies.
- Existing index structures.
- The relationship between table size and query planning.

Two additional index candidates were evaluated:

- `tree_members(family_tree_id)`
- `tree_relationships(child_tree_member_id)`

Both were temporarily created to compare execution plans and timings. Neither produced a meaningful performance improvement on the current small dataset, so both test indexes were dropped.

The original index configuration was restored.

**Key finding:** additional indexes should be justified by actual query patterns, data volume and execution plans. Adding indexes systematically can introduce storage and write-maintenance overhead without improving performance.

No large-scale benchmark was performed.

### 5.3 Backup and Recovery

A logical backup and restoration procedure was implemented and tested using PostgreSQL command-line utilities.

**Backup configuration:**

| Property           | Value                      |
|--------------------|----------------------------|
| Database           | `novera`                   |
| PostgreSQL version | 18.6                       |
| Backup format      | Custom                     |
| Utility            | `pg_dump`                  |
| Archive            | `novera_2026-12-09.backup` |
| Archive size       | 23,326 bytes               |

The archive was inspected using `pg_restore --list` before being restored into a separate database named `novera_restore_test`.

The original database was therefore preserved during restoration testing.

The complete procedures, commands and operational limitations are documented in [`docs/operations.md`](docs/operations.md).

---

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