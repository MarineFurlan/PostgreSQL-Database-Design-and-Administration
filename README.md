# Novera — PostgreSQL Database Architecture Lab

**Domain:** Database Engineering / SQL / DevSecOps  
**Difficulty:** Intermediate  
**Status:** 🟢 Completed  
**Environment:** Local development environment — Windows 11 Pro

---

## Table of Contents

- [1. Introduction](#1-introduction)
- [2. Objectives](#2-objectives)
- [3. Architecture Overview](#3-architecture-overview)
- [4. Data Model and Design Decisions](#4-data-model-and-design-decisions)
- [5. Implemented Features](#5-implemented-features)
- [6. Deployment and Configuration](#6-deployment-and-configuration)
- [7. Validation Results](#7-validation-results)
- [8. Security Architecture](#8-security-architecture)
- [9. Performance Analysis](#9-performance-analysis)
- [10. Backup and Restore](#10-backup-and-restore)
- [11. Repository Structure](#11-repository-structure)
- [12. Limitations and Future Improvements](#12-limitations-and-future-improvements)
- [13. Skills Demonstrated](#13-skills-demonstrated)
- [14. References](#14-references)

---

## 1. Introduction

This project documents the design, implementation and administration of a relational database for **Novera**, a fictional genealogy platform.

The database is designed to manage customer accounts, family trees, genealogical individuals, parent-child relationships, marriages and collaboration between users.

The laboratory focuses on relational database architecture and PostgreSQL administration. It covers data modeling, normalization, SQL development, integrity constraints, query performance, role-based access control, and backup and restoration procedures.

The project was implemented and validated in a local environment using PostgreSQL. No application layer was developed: complex business rules and application-level authorization are documented as responsibilities of a future application.

### Environment

- PostgreSQL 18.6
- Windows 11 Pro
- DBeaver Community 26.2.4
- PowerShell
- PostgreSQL command-line utilities (`psql`, `pg_dump`, `pg_restore`)
- Git

---

## 2. Objectives

| Professional skill | What this lab demonstrates |
|---|---|
| Relational database design | Modeling entities, relationships, keys and constraints |
| Database normalization | Applying 1NF, 2NF and 3NF principles |
| SQL development | Creating tables, inserting data and writing business queries |
| Data integrity | Implementing primary keys, foreign keys, unique constraints and checks |
| PostgreSQL performance | Reading execution plans and evaluating index requirements |
| Database security | Designing functional roles and applying least privilege |
| Database administration | Performing logical backups and restoration tests |
| Technical documentation | Documenting architecture, implementation choices, tests and limitations |

---

## 3. Architecture Overview

Novera uses a relational database architecture implemented with PostgreSQL 18.6.

The database contains seven application tables organized around customer accounts, family trees and tree-specific genealogical information.

PostgreSQL is installed as a native Windows service. DBeaver is used for database administration and SQL development, while PowerShell and PostgreSQL command-line utilities are used for backup and restoration operations.

### Logical Architecture

```text
                    NOVERA
              Genealogy Platform
                       |
                       |
             Future Application Layer
          (Outside the scope of this lab)
                       |
                       |
                PostgreSQL 18.6
                       |
       +---------------+---------------+
       |               |               |
   Customers       Family Trees    Individuals
                       |
                Tree Memberships
                       |
                Tree Members
                  /         \
                 /           \
       Relationships       Marriages
```

### Main Database Components

| Component | Tables | Responsibility |
|---|---|---|
| Customer management | `customers` | Customer accounts and authentication-related data |
| Family tree management | `family_trees` | Tree identity and visibility |
| Collaboration | `tree_memberships` | Customer participation and roles |
| Global identity | `individuals` | Global identity references |
| Genealogical profiles | `tree_members` | Tree-specific information about individuals |
| Parent-child relationships | `tree_relationships` | Genealogical parent-child associations |
| Marriages | `tree_marriages` | Marriage and divorce information |

The model separates global individual identity from genealogical information specific to a family tree. This allows the same individual to appear in multiple trees with different tree-specific information.

---

## 4. Data Model and Design Decisions

### 4.1 Relational Model

The database consists of seven tables:

- `customers`
- `individuals`
- `family_trees`
- `tree_memberships`
- `tree_members`
- `tree_relationships`
- `tree_marriages`

Primary keys identify records. Foreign keys maintain referential integrity, while composite foreign keys ensure that genealogical relationships remain within the same family tree.

### 4.2 Normalization

The data model was developed using the three first normal forms:

- **1NF:** Attributes contain atomic values and records are uniquely identifiable.
- **2NF:** Non-key attributes depend on the complete candidate key.
- **3NF:** Non-key attributes depend on keys rather than on other non-key attributes.

A key design decision was to separate global identities (`individuals`) from tree-specific profiles (`tree_members`).

This prevents genealogical facts from being duplicated in the global identity table and allows the same person to have different information in different family trees.

### 4.3 Integrity Constraints

The database uses native PostgreSQL mechanisms:

- Primary keys.
- Foreign keys.
- Composite foreign keys.
- Unique constraints.
- Check constraints.
- Not-null constraints.
- Partial unique indexes.

For example, the partial unique index `admin_unicity` prevents more than one administrator from being assigned to the same family tree.

### 4.4 Business Rules and Application Responsibilities

Not every business rule can be enforced through the selected database constraints.

The following rules remain application-level responsibilities:

- Guaranteeing exactly one administrator per family tree.
- Enforcing a maximum of ten co-administrators.
- Enforcing parent count and parent sex requirements.
- Enforcing husband and wife sex requirements.
- Managing administrator succession and account deletion.
- Enforcing public and private family tree access.
- Preventing complex genealogical inconsistencies and cycles.

This separation is intentional. The laboratory focuses on relational architecture and native SQL integrity mechanisms rather than implementing application workflows.

---

## 5. Implemented Features

### Database Structure

- Seven relational tables created.
- Primary and foreign keys configured.
- Composite foreign keys used to enforce same-tree relationships.
- Unique and check constraints implemented.
- Partial unique index created to prevent multiple administrators per tree.

### Data Initialization

- Demonstration dataset inserted.
- Six customer accounts.
- Four family trees.
- Eight tree memberships.
- Twenty-four global individuals.
- Twenty-eight tree-specific members.
- Thirty parent-child relationships.
- Nine marriage records.

### SQL Query Development

Ten SQL queries were developed and executed to demonstrate common genealogy platform operations:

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

### PostgreSQL Administration

- Index inventory and execution plan analysis.
- Functional role-based access control.
- Logical backup using `pg_dump`.
- Archive inspection using `pg_restore`.
- Database restoration and validation.

---

## 6. Deployment and Configuration

The database was implemented locally using PostgreSQL 18.6 and DBeaver Community.

### Database Creation

The PostgreSQL database was created and configured through DBeaver.

The SQL scripts are organized in execution order:

1. `sql/01_tables.sql` — Creates the seven tables and their constraints.
2. `sql/02_seed_data.sql` — Inserts the demonstration dataset.
3. `sql/03_queries.sql` — Contains the ten business queries.

The seed script is intended for an empty database. Its generated identifiers and relationship references depend on the insertion order used by the script.

### Security Configuration

Database roles and permissions were configured through the DBeaver interface.

The architecture uses two functional roles:

- `novera_app_read` — Read-only access.
- `novera_app_write` — Read and write access.

Two separate login accounts were used to validate the permissions:

- `novera_test_read`
- `novera_test_write`

The complete security configuration is documented in [`docs/security.md`](docs/security.md).

### Administration Tools

PostgreSQL command-line utilities were used for backup and restoration:

- `pg_dump`
- `pg_restore`

The backup and restoration procedures are documented in [`docs/operations.md`](docs/operations.md).

---

## 7. Validation Results

The database was validated through SQL execution, permission tests, performance analysis and a complete backup restoration test.

### 7.1 Database Integrity

The seven tables were created successfully and the demonstration dataset was inserted.

The following record counts were verified:

| Table | Records |
|---|---:|
| `customers` | 6 |
| `family_trees` | 4 |
| `tree_memberships` | 8 |
| `individuals` | 24 |
| `tree_members` | 28 |
| `tree_relationships` | 30 |
| `tree_marriages` | 9 |
| **Total** | **109** |

### 7.2 SQL Queries

All ten business queries were executed and verified in DBeaver.

They cover data retrieval, joins, aggregation, hierarchical relationships, sibling inference, search and tree statistics.

### 7.3 Integrity Test

The `tests/admin_unicity.sql` script validates the partial unique index `admin_unicity`.

The test attempts to assign a second administrator to the same family tree. The conflicting insertion is ignored, and the final administrator count remains equal to one.

The test runs inside a transaction and ends with a rollback, preventing test data from remaining in the database.

### 7.4 Security Tests

Two separate login accounts were used to validate the permission model.

| Test | Read-only account | Read/write account |
|---|---|---|
| SELECT | Allowed | Allowed |
| INSERT | Denied | Allowed |
| UPDATE | Denied | Allowed |
| DELETE | Denied | Allowed |
| CREATE TABLE in `public` | Denied | Denied |

The tests produced the expected results.

The write account successfully inserted a customer, updated the record and deleted it. The read-only account was denied write operations.

### 7.5 Backup and Restoration

A Custom-format logical backup was created using `pg_dump`.

The archive was inspected and restored into a separate database named `novera_restore_test`.

The restored database passed the following checks:

- All seven application tables were present.
- All 109 records were restored.
- The `admin_unicity` partial unique index was present.
- All eight foreign key constraints were present.
- An existing business query returned the expected customer memberships.

The restoration completed without errors.

---

## 8. Security Architecture

The security model follows the principle of least privilege and separates technical administration from application access.

### Role Separation

| Role | LOGIN | Purpose |
|---|---|---|
| `postgres` | Yes | Technical database administration |
| `novera_app_read` | No | Read-only functional permissions |
| `novera_app_write` | No | Read and write functional permissions |
| `novera_test_read` | Yes | Read-only test identity |
| `novera_test_write` | Yes | Read/write test identity |

Functional roles centralize permissions. Login accounts inherit the permissions of their assigned functional role.

### Implemented Security Measures

- Separate technical administration and application access.
- Centralized permissions through functional roles.
- Read-only and read/write permission separation.
- `USAGE` granted on the `public` schema.
- No `CREATE` privilege granted to application roles.
- No unnecessary direct sequence privileges granted.
- Test account passwords excluded from the repository.

### Security Scope and Limitations

The database permission model does not implement application-level authorization.

In particular, public and private tree visibility, collaborator-specific access and administrator workflows remain responsibilities of the future application.

No row-level security policies have been configured.

---

## 9. Performance Analysis

PostgreSQL execution plans were examined using `EXPLAIN` and `EXPLAIN ANALYZE`.

The analysis focused on understanding:

- Sequential scans and index scans.
- Estimated versus actual row counts.
- Join strategies.
- Index usage.
- The impact of table size on query planning.

### Index Evaluation

The existing primary key, unique constraint and partial unique index structures were inventoried.

Two additional index candidates were evaluated:

- `tree_members(family_tree_id)`
- `tree_relationships(child_tree_member_id)`

Both were temporarily created to compare execution plans and timings. Neither produced a meaningful performance improvement on the current small dataset, so both test indexes were dropped.

The original index configuration was restored.

### Performance Findings

The current dataset is intentionally small. PostgreSQL often favors sequential scans because reading the complete table is inexpensive.

Additional indexes may become relevant as data volume and query patterns evolve. Their introduction should be justified through execution plans and measurable workload requirements rather than applied systematically.

No large-scale benchmark was performed, and no production performance guarantees are claimed.

---

## 10. Backup and Restore

A logical backup and restoration procedure was implemented and tested.

### Backup Configuration

| Property | Value |
|---|---|
| Database | `novera` |
| PostgreSQL version | 18.6 |
| Backup format | Custom |
| Backup utility | `pg_dump` |
| Restore utility | `pg_restore` |
| Archive | `novera_2026-12-09.backup` |
| Archive size | 23,326 bytes |

The backup was created using the technical administrator account.

The archive was inspected using `pg_restore --list` before restoration.

### Restoration Validation

The backup was restored into `novera_restore_test`, preserving the original database.

Data counts, foreign keys, the partial unique index and a functional business query were checked after restoration.

### Operational Limitations

The current implementation provides a validated manual logical backup and restoration procedure.

The following capabilities have not been implemented:

- Scheduled backups.
- Automated backup retention and rotation.
- Global PostgreSQL role and tablespace backup.
- Continuous WAL archiving.
- Point-in-Time Recovery (PITR).

These remain potential improvements for a more advanced operational environment.

---

## 11. Repository Structure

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

### Directory Overview

| Path | Purpose |
|---|---|
| `sql/` | Database structure, demonstration data and business queries |
| `tests/` | SQL integrity test |
| `docs/` | Detailed data model, security and operations documentation |
| `backups/` | Tested PostgreSQL logical backup |
| `README.md` | Project overview and portfolio presentation |

---

## 12. Limitations and Future Improvements

### Current Limitations

- No application layer has been developed.
- Complex business rules remain application-level responsibilities.
- The seed script depends on an empty database and insertion order.
- Performance tests use a small demonstration dataset.
- No large-scale performance benchmark has been performed.
- Backup operations remain manual.
- No automated retention or WAL archiving is configured.
- The role and permission configuration was performed through DBeaver rather than maintained as a reproducible SQL deployment script.

### Potential Improvements

- Develop an application layer with explicit authorization workflows.
- Implement application-level genealogy validation.
- Introduce reproducible SQL scripts for role and permission configuration.
- Evaluate additional indexes using representative production-scale workloads.
- Automate backup scheduling and retention.
- Configure and test WAL archiving and Point-in-Time Recovery.
- Add automated database integrity and regression tests.

These improvements are not part of the current implementation.

---

## 13. Skills Demonstrated

| Skill | Evidence |
|---|---|
| Relational database architecture | Seven-table relational model |
| Database normalization | 1NF, 2NF and 3NF analysis |
| SQL development | Ten executed business queries |
| Data integrity | Primary keys, foreign keys, checks and unique constraints |
| PostgreSQL indexing | Index inventory and execution plan analysis |
| Query performance analysis | `EXPLAIN` and `EXPLAIN ANALYZE` |
| Role-based access control | Functional roles and separate login identities |
| Least privilege | Read-only and read/write permission tests |
| Database backup and recovery | Custom-format backup and tested restoration |
| Technical documentation | Data model, security and operations documentation |

---

## 14. References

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