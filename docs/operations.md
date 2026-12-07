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