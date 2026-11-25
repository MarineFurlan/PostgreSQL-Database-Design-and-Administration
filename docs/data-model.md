# Novera — Data Model and Business Rules

## 1. Database Scope

This section describes the business rules and structural integrity constraints included in the database laboratory.

### 1.1 Customer Accounts

- Each customer has a unique identifier.
- Each customer must have a unique email address.
- Email addresses are mandatory.
- Passwords must be stored as password hashes, never as plaintext.
- A customer account can exist without creating a family tree.
- A customer account can exist without being associated with a genealogical individual.

### 1.2 Family Trees

- Each family tree has a unique identifier.
- Each family tree must have a name.
- Each family tree must have a visibility setting: `public` or `private`.
- A family tree can be created without any genealogical members.
- A customer can create and manage multiple family trees.
- A family tree can contain the same global individual only once.

### 1.3 Tree Memberships

- A membership associates one customer account with one family tree.
- A customer can have only one membership per family tree.
- Authorized roles are `admin` and `co-admin`.
- A family tree cannot have more than one administrator simultaneously.
- A family tree can have between zero and ten co-administrators.

### 1.4 Individuals and Tree Members

- Each individual represents a global identity within Novera.
- A global individual can be associated with multiple family trees.
- A global individual can appear only once within the same family tree.
- Genealogical information is stored in the tree-specific profile (`tree_members`).
- The same individual can have different genealogical information in different family trees.
- Sex is mandatory and must be either `male` or `female`.

### 1.5 Parent-Child Relationships

- A parent and their child must belong to the same family tree.
- An individual cannot be their own parent.
- A parent-child relationship cannot be duplicated.
- A parent can have multiple children.
- A child can have at most one male parent and one female parent.
- Father and mother roles are determined by the individual's sex.
- Siblings are inferred through shared parents and are not stored as separate relationships.

### 1.6 Marriages

- A marriage associates two members of the same family tree.
- A person cannot be married to themselves.
- A couple can have only one marriage record within a family tree, regardless of marriage dates.
- Remarriage with another partner is allowed.
- The marriage date is optional.
- The marriage place is optional.
- The divorce date is optional.
- The husband must be male and the wife must be female.

## 2. Application-Level Responsibilities

This laboratory focuses on relational database design and SQL-level integrity constraints.

Complex business rules requiring cross-row validation, workflow coordination, or application-level authorization are outside the scope of this database laboratory.

The following responsibilities are therefore not implemented or enforced by PostgreSQL in this project:

- Guaranteeing that every family tree always has exactly one administrator.
- Enforcing the maximum of ten co-administrators.
- Enforcing parent count and parent sex requirements.
- Enforcing husband and wife sex requirements.
- Managing administrator replacement and account deletion workflows.
- Managing the deletion of global individuals when they are no longer associated with any tree.
- Enforcing public and private family tree access permissions.
- Validating complex genealogical consistency rules.

## 3. Explicitly Out of Scope

The following features are intentionally excluded from this laboratory:

- Automatic detection and merging of duplicate global individuals.
- Genealogical evidence and source management.
- Historical administrator and membership records.
- Advanced genealogical cycle detection.
- Advanced concurrent workflow management.
- Application development and implementation of business workflows.

## 4. Database Integrity Approach

The database uses native PostgreSQL mechanisms to enforce structural integrity:

- Primary keys.
- Foreign keys.
- Composite foreign keys.
- Unique constraints.
- Check constraints.
- Not-null constraints.
- Partial unique indexes.

Complex business rules and multi-step operations are delegated to the application layer.

This separation keeps the database laboratory focused on relational modeling, SQL integrity, query development, performance, security, and administration.