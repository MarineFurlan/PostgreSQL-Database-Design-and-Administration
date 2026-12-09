## Performance and Indexing

### Existing Indexes

PostgreSQL automatically creates indexes for primary key and unique constraints. These indexes support record lookups and enforce data integrity.

The database also includes a partial unique index named `admin_unicity` on `tree_memberships(family_tree_id)`, restricted to rows where `role = 'admin'`. It prevents multiple administrators from being assigned to the same family tree.

Composite indexes are used for relationship constraints, including:

- `tree_members(individual_id, family_tree_id)`
- `tree_members(tree_member_id, family_tree_id)`
- `tree_relationships(parent_tree_member_id, child_tree_member_id)`
- `tree_marriages(husband_tree_member_id, wife_tree_member_id)`

The order of columns in a composite index determines which lookup patterns it can efficiently support.

### Indexing Considerations

The current dataset is small, so PostgreSQL generally favors sequential scans over index scans. Additional indexes would introduce storage and maintenance costs without providing a measurable benefit in the current environment.

For example, consider a query retrieving all members belonging to a specific family tree:

```sql
SELECT tree_member_id, first_name, last_name, sex
FROM tree_members
WHERE family_tree_id = 1;
```

With the current dataset of 28 records, PostgreSQL performs a sequential scan. Reading the entire table is inexpensive, so creating an additional index on `family_tree_id` does not provide a meaningful performance improvement.

The situation would be different with 5 million records distributed across 100,000 family trees, with approximately 50 members per tree.

Without an appropriate index, PostgreSQL may need to examine all 5 million records to retrieve the 50 members belonging to a specific tree.

An index on `tree_members(family_tree_id)` would allow PostgreSQL to locate the relevant index entries directly and retrieve the corresponding records, avoiding a full table scan in cases where the planner estimates this approach to be more efficient.

This optimization would introduce additional storage requirements and maintenance overhead for INSERT, UPDATE and DELETE operations.

### Scalability Considerations

Other columns may also benefit from additional indexes as data volume and query requirements evolve.

For example, an index on `tree_relationships(child_tree_member_id)` could improve queries retrieving the parents of a specific individual. The existing composite index starts with `parent_tree_member_id`, making it less suitable for lookups based only on the child identifier.

Additional indexes should therefore be introduced according to actual query patterns, data volume and execution plans, rather than added systematically.

### Limitations

Performance tests were conducted using a small dataset. No large-scale benchmark was performed.

The analysis therefore demonstrates query planning behavior on the current dataset but does not establish performance guarantees for large production workloads.


# Backup and Restore Procedures

## 1. Objectives

This section documents the logical backup and restore procedures implemented and tested for the Novera PostgreSQL database.

The objectives are to:

- Create a reliable logical backup.
- Preserve database structure and data.
- Verify backup archive integrity.
- Restore the database into a separate environment.
- Validate the restored database.
- Identify current operational limitations and future improvements.

## 2. Environment

| Component | Configuration |
|---|---|
| Database engine | PostgreSQL 18.6 |
| Operating system | Windows 11 Pro |
| Database | `novera` |
| Backup utility | `pg_dump` 18.6 |
| Restore utility | `pg_restore` 18.6 |
| Administration tool | DBeaver Community |
| Command-line environment | PowerShell |
| Backup format | Custom (`-Fc`) |

Backup directory:

`D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups`

## 3. Logical Backup

### 3.1 Backup Strategy

Novera uses PostgreSQL logical backups through `pg_dump`.

The Custom format was selected because it supports:

- Structured database exports.
- Selective restoration.
- Inspection of archive contents using `pg_restore`.
- Compression.

The backup is performed using the technical administrator account `postgres`.

### 3.2 Backup Command

The following command was successfully executed:

```powershell
.\pg_dump -h localhost -p 5432 -U postgres -d novera -F c -f "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"
```

Parameters:

| Parameter | Description |
|---|---|
| `-h` | PostgreSQL server hostname |
| `-p` | PostgreSQL server port |
| `-U` | Database user |
| `-d` | Database to export |
| `-F c` | Custom archive format |
| `-f` | Backup output file |

The password is requested interactively and is not stored in the command.

### 3.3 Backup Verification

The generated archive was verified using PowerShell:

```powershell
Get-Item "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup" |
Select-Object Name, Length, LastWriteTime
```

Observed result:

| Property      | Value |
|---------------|---|
| File          | `novera_2026-12-09.backup` |
| Size          | 23,326 bytes |
| Last modified | December 9, 2026 |

The archive was also inspected using:

```powershell
.\pg_restore --list "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"
```

The archive contained the expected database objects, including:

- Seven application tables.
- Seven identity sequences.
- Table data.
- Primary keys and unique constraints.
- Foreign key constraints.
- The `admin_unicity` partial unique index.
- Sequence values.
- Object access control entries (ACLs).

The archive contained 62 table-of-contents entries.

## 4. Database Restoration

### 4.1 Restoration Strategy

The backup was restored into a separate database named:

`novera_restore_test`

This approach protects the original `novera` database from accidental modification during restoration testing.

The destination database was created beforehand using DBeaver, with `postgres` as its owner.

### 4.2 Restore Command

The following command was successfully executed:

```powershell
.\pg_restore -h localhost -p 5432 -U postgres -d novera_restore_test "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"
```

The restoration completed without errors.

## 5. Restoration Validation

The restored database was checked using several independent verification methods.

### 5.1 Data Verification

The number of records in each application table was checked.

| Table | Expected records | Restored records |
|---|---:|---:|
| customers | 6 | 6 |
| family_trees | 4 | 4 |
| tree_memberships | 8 | 8 |
| individuals | 24 | 24 |
| tree_members | 28 | 28 |
| tree_relationships | 30 | 30 |
| tree_marriages | 9 | 9 |
| **Total** | **109** | **109** |

All record counts matched the original dataset.

### 5.2 Index Verification

The `admin_unicity` index was checked through PostgreSQL system catalog views.

The restored definition was:

```sql
CREATE UNIQUE INDEX admin_unicity
ON public.tree_memberships USING btree (family_tree_id)
WHERE ((role)::text = 'admin'::text);
```

The index was successfully restored.

### 5.3 Foreign Key Verification

The restored database contained all eight expected foreign key constraints.

These constraints preserve relationships between:

- Customers and family trees.
- Individuals and tree members.
- Tree members and parent-child relationships.
- Tree members and marriage records.

### 5.4 Functional Verification

An existing business query was executed against `novera_restore_test` to verify that customer memberships remained operational.

The query returned:

| Customer ID | Email | Role |
|---|---|---|
| 1 | alice@novera.local | admin |
| 2 | bob@novera.local | co-admin |

The query produced the expected result.

### 5.5 Validation Conclusion

The restoration was considered successful based on:

- Successful completion of the restore operation.
- Matching record counts across all seven tables.
- Successful verification of the partial unique index.
- Presence of all eight foreign keys.
- Successful execution of an existing business query.

The restored database remained separate from the original database.

## 6. Backup and Restore Limitations

The current implementation has several limitations.

### 6.1 Manual Operations

Backups are currently performed manually.

No scheduled backup task or automated retention mechanism has been configured.

### 6.2 Logical Backup Scope

`pg_dump` exports a single database.

It does not include cluster-wide global objects such as PostgreSQL roles and tablespaces.

The archive contains database object ACL entries, but the corresponding roles must exist on the destination server for permissions and ownership to be restored correctly.

Global roles can be exported separately using `pg_dumpall --globals-only`.

This operation has not yet been implemented in this laboratory.

### 6.3 Point-in-Time Recovery

Continuous WAL archiving has not been configured.

Point-in-Time Recovery (PITR) is therefore not available in the current implementation.

### 6.4 Backup Retention

No automated backup rotation or retention policy has been implemented.

Only the manually created backup has been tested.

## 7. Recommended Operational Practices

The following practices are recommended for a production environment but have not yet been implemented.

### 7.1 Backup Frequency

Define backup frequency according to business Recovery Point Objectives (RPO).

Daily backups may be appropriate for systems accepting up to 24 hours of potential data loss.

More demanding RPO requirements may require additional backups or continuous WAL archiving.

### 7.2 Backup Retention

Maintain multiple backup generations instead of relying on a single backup file.

Store backup copies separately from the database server to reduce the risk of losing both the production database and its backups in the same incident.

### 7.3 Restoration Testing

Perform restoration tests regularly.

A backup should not be considered reliable solely because the backup command completed successfully.

Restoration tests should verify:

- Archive readability.
- Successful database reconstruction.
- Data consistency.
- Constraints and indexes.
- Application-level queries.

### 7.4 Recovery Objectives

Define two operational objectives:

- Recovery Point Objective (RPO): maximum acceptable data loss.
- Recovery Time Objective (RTO): maximum acceptable service downtime.

These objectives should guide the backup frequency, storage strategy and recovery procedures.

## 8. Conclusion

A logical backup and restoration procedure has been implemented and successfully tested for Novera.

The Custom archive was created using `pg_dump`, inspected using `pg_restore`, and restored into a separate PostgreSQL database.

The restored database passed data, index, foreign key and functional query checks.

The current implementation provides a validated manual backup and restoration procedure.

Automated backups, retention policies, global role backups and WAL-based Point-in-Time Recovery remain future improvements.