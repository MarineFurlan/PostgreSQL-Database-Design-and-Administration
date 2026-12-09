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

| Component | Technology |
|---|---|
| Database engine | PostgreSQL 18.6 |
| Operating system | Windows 11 Pro |
| Database administration | DBeaver Community 26.2.4 |
| Command-line tools | PowerShell, `psql`, `pg_dump`, `pg_restore` |
| Version control | Git |

---

## 2. Objectives

| Technical area | Objective |
|---|---|
| Database architecture | Design a relational model based on business requirements |
| Data normalization | Apply 1NF, 2NF and 3NF principles |
| SQL development | Implement database objects and business queries |
| Data integrity | Enforce structural rules using native PostgreSQL constraints |
| Performance | Analyze execution plans and evaluate index requirements |
| Database security | Implement role-based access control and least privilege |
| Database operations | Perform logical backups and validate restoration |
| Documentation | Record architectural decisions, implementation and test results |

---

## 3. Architecture and Data Model

### 3.1 Logical Architecture

The database uses a relational model organized around customer accounts, family trees and genealogical information.

![Logical_design_novera.png](images/Logical_design_novera.png)

### 3.2 Relational Model

The database consists of seven tables:

| Table | Responsibility |
|---|---|
| `customers` | Customer accounts and authentication-related data |
| `family_trees` | Family tree identity and visibility |
| `tree_memberships` | Customer participation and collaboration roles |
| `individuals` | Global individual identities |
| `tree_members` | Genealogical profiles specific to a family tree |
| `tree_relationships` | Parent-child relationships |
| `tree_marriages` | Marriage and divorce information |

### 3.3 Key Design Decisions

**Global identity and tree-specific information**

The `individuals` and `tree_members` tables are separated to distinguish a person's global identity from their genealogical information within a particular tree.

This allows the same individual to appear in multiple family trees with different tree-specific information.

**Membership and collaboration**

The `tree_memberships` table separates customer accounts from genealogical profiles. It defines participation in a family tree through the `admin` and `co-admin` roles.

**Relationship modeling**

Parent-child relationships and marriages are stored separately. Sibling relationships are inferred through shared parents rather than stored as independent records.

**Normalization**

The model was developed using 1NF, 2NF and 3NF principles to reduce unnecessary duplication and maintain consistent data dependencies.

### 3.4 Database Integrity and Business Rules

Native PostgreSQL mechanisms are used to enforce structural integrity:

- Primary keys.
- Foreign keys.
- Composite foreign keys.
- Unique constraints.
- Check constraints.
- Not-null constraints.
- Partial unique indexes.

Composite foreign keys ensure that parent-child relationships and marriage records reference members of the same family tree.

The partial unique index `admin_unicity` prevents more than one administrator from being assigned to the same tree.

#### Database vs Application Responsibilities

Some business rules require cross-row validation, authorization or workflow coordination. They were deliberately left outside the database implementation.

Examples include:

- Guaranteeing exactly one administrator per family tree.
- Enforcing a maximum of ten co-administrators.
- Enforcing parent count and parent sex requirements.
- Enforcing husband and wife sex requirements.
- Managing administrator succession and account deletion.
- Enforcing access rules for public and private family trees.
- Preventing complex genealogical inconsistencies and cycles.

These responsibilities are documented as requirements for a future application rather than presented as implemented database features.

---

## 4. Implementation

### 4.1 Database Construction

The database was implemented locally using PostgreSQL 18.6.

Database objects and SQL statements were developed and managed through DBeaver.

The SQL scripts follow the execution order:

| Script | Purpose |
|---|---|
| `01_tables.sql` | Creates the relational tables and their constraints |
| `02_seed_data.sql` | Inserts the demonstration dataset |
| `03_queries.sql` | Contains the business queries |

The seed script is intended for an empty database. Its generated identifiers and relationship references depend on the insertion order used by the script.

### 4.2 SQL Query Development

Ten business queries were developed and executed to demonstrate common genealogy platform operations:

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

This section presents the security, performance and operational decisions made during the laboratory.

### 5.1 Security Architecture

The database security model follows the principle of least privilege and separates technical administration from application access.

A two-layer role model was implemented:

| Role | LOGIN | Purpose |
|---|---|---|
| `postgres` | Yes | Technical database administration |
| `novera_app_read` | No | Read-only functional permissions |
| `novera_app_write` | No | Read and write functional permissions |
| `novera_test_read` | Yes | Read-only test identity |
| `novera_test_write` | Yes | Read/write test identity |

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

| Property | Value |
|---|---|
| Database | `novera` |
| PostgreSQL version | 18.6 |
| Backup format | Custom |
| Utility | `pg_dump` |
| Archive | `novera_2026-12-09.backup` |
| Archive size | 23,326 bytes |

The archive was inspected using `pg_restore --list` before being restored into a separate database named `novera_restore_test`.

The original database was therefore preserved during restoration testing.

The complete procedures, commands and operational limitations are documented in [`docs/operations.md`](docs/operations.md).

---

## 6. Validation Results

The database implementation was validated through SQL execution, integrity testing, permission testing, performance analysis and backup restoration.

### 6.1 Dataset Verification

The demonstration dataset contained the following records:

| Table | Verified records |
|---|---:|
| `customers` | 6 |
| `family_trees` | 4 |
| `tree_memberships` | 8 |
| `individuals` | 24 |
| `tree_members` | 28 |
| `tree_relationships` | 30 |
| `tree_marriages` | 9 |
| **Total** | **109** |

### 6.2 Functional and Integrity Tests

| Test | Result |
|---|---|
| Execution of the ten business queries | Passed |
| Prevention of a second administrator on the same tree | Passed |
| Transaction rollback after the integrity test | Passed |

The `admin_unicity` test runs inside a transaction and ends with a rollback, preventing test data from remaining in the database.

### 6.3 Permission Tests

Tests were performed using separate PostgreSQL connections.

| Operation | Read-only account | Read/write account |
|---|---|---|
| SELECT | Allowed | Allowed |
| INSERT | Denied | Allowed |
| UPDATE | Denied | Allowed |
| DELETE | Denied | Allowed |
| CREATE TABLE in `public` | Denied | Denied |

All executed permission tests produced the expected results.

The write account successfully inserted a customer, updated the record and deleted it. The read-only account was denied write operations.

### 6.4 Restoration Tests

The backup was restored into `novera_restore_test`.

| Validation | Result |
|---|---|
| Restoration completed without errors | Passed |
| Record counts matched the original database | Passed |
| `admin_unicity` index restored | Passed |
| Eight foreign keys restored | Passed |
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

| Directory | Purpose |
|---|---|
| `sql/` | Database structure, demonstration data and business queries |
| `tests/` | SQL integrity test |
| `docs/` | Detailed data model, security and operations documentation |
| `backups/` | Tested PostgreSQL logical backup |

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