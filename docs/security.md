# Security Architecture

## 1. Objectives

The security architecture of Novera aims to:

- Separate database administration from application access.
- Apply the principle of least privilege.
- Centralize permissions through functional roles.
- Restrict application accounts according to their responsibilities.
- Prevent application accounts from modifying database structures or managing database roles.

## 2. Role Architecture

Novera uses a two-layer role model based on the separation between login identities and permission roles.

### 2.1 Administrative Role

| Role | LOGIN | SUPERUSER | Purpose |
|---|---|---|---|
| `postgres` | Yes | Yes | Technical database administration |

The `postgres` account is reserved for database administration and maintenance.

It must not be used as the application's regular database account.

### 2.2 Functional Roles

Two functional roles define the permissions available to application users.

| Role | LOGIN | INHERIT | Purpose |
|---|---|---|---|
| `novera_app_read` | No | Yes | Read-only access |
| `novera_app_write` | No | Yes | Read and write access |

These roles cannot connect directly to PostgreSQL.

They centralize permissions and are assigned to individual login accounts.

### 2.3 Test Login Accounts

Two persistent login accounts are used to validate the security configuration.

| Login account | Assigned functional role | Purpose |
|---|---|---|
| `novera_test_read` | `novera_app_read` | Read-only access testing |
| `novera_test_write` | `novera_app_write` | Read and write access testing |

Both accounts have the `LOGIN` and `INHERIT` attributes enabled.

Neither account has administrative privileges such as `SUPERUSER`, `CREATEDB` or `CREATEROLE`.

Their passwords are configured independently and are not documented in this repository.

## 3. Permission Matrix

### 3.1 Schema Permissions

Both functional roles receive `USAGE` on the `public` schema.

| Schema | `novera_app_read` | `novera_app_write` |
|---|---|---|
| `public` | USAGE | USAGE |

Neither role receives the `CREATE` privilege.

`USAGE` allows access to objects in the schema when the required object-level privileges are also granted.

### 3.2 Table Permissions

The permissions below apply to all seven application tables:

- `customers`
- `individuals`
- `family_trees`
- `tree_memberships`
- `tree_members`
- `tree_relationships`
- `tree_marriages`

| Privilege | `novera_app_read` | `novera_app_write` |
|---|---|---|
| SELECT | Yes | Yes |
| INSERT | No | Yes |
| UPDATE | No | Yes |
| DELETE | No | Yes |
| TRUNCATE | No | No |
| REFERENCES | No | No |
| TRIGGER | No | No |

### 3.3 Sequence Permissions

No additional privileges were granted directly on identity sequences.

The insertion test confirmed that `novera_test_write` can insert a customer and obtain an automatically generated identity value without additional sequence grants.

This behavior was verified in the current PostgreSQL configuration.

## 4. Security Tests

Tests were performed using separate PostgreSQL connections for each login account.

### 4.1 Read-Only Account

Account: `novera_test_read`

| Operation | Expected result | Actual result |
|---|---|---|
| SELECT from `customers` | Allowed | Passed |
| INSERT into `customers` | Denied | Passed |
| UPDATE on `customers` | Denied | Passed |
| DELETE from `customers` | Denied | Passed |
| CREATE TABLE in `public` | Denied | Passed |

The account successfully retrieved all six existing customer records.

All write and schema modification attempts were rejected by PostgreSQL with permission errors.

### 4.2 Read/Write Account

Account: `novera_test_write`

| Operation | Expected result | Actual result |
|---|---|---|
| SELECT from `customers` | Allowed | Passed |
| INSERT into `customers` | Allowed | Passed |
| Automatic identity generation | Allowed | Passed |
| UPDATE on `customers` | Allowed | Passed |
| DELETE from `customers` | Allowed | Passed |
| CREATE TABLE in `public` | Denied | Passed |

The insertion test generated customer ID `9`.

The test customer was subsequently updated and deleted successfully.

The account was unable to create a table in the `public` schema.

### 4.3 Test Results Summary

All executed permission tests produced the expected results.

The tests confirm that:

- Functional role membership works as intended.
- Login accounts inherit their functional role privileges.
- Read-only access is effectively enforced.
- Write access is granted only to the write role.
- Application accounts cannot create database objects in the `public` schema.
- Identity columns work without additional direct sequence privileges in the tested scenario.

## 5. Security Principles Applied

### Least Privilege

Each functional role receives only the permissions required for its purpose.

### Separation of Responsibilities

Administrative access is separated from application access.

### Centralized Permission Management

Permissions are assigned to functional roles rather than individually to each login account.

New application accounts can inherit permissions by becoming members of the appropriate functional role.

### Restricted Schema Modification

Application roles cannot create tables or modify the database structure through the tested permissions.

## 6. Application-Level Security Responsibilities

Some business rules are not enforced by the current database permission configuration.

They must be implemented and validated by the Novera application.

These include:

- Exactly one administrator per family tree.
- A maximum of ten co-administrators per family tree.
- Administrator succession when an administrator account is deleted.
- Access restrictions for private family trees.
- Read-only access to public family trees for unauthorized collaborators.
- Parent and child sex consistency.
- Husband and wife sex consistency.
- Complex genealogy consistency and cycle prevention.

Database permissions alone do not implement these business rules.

The application must enforce them consistently.

## 7. Known Limitations

- The security tests were performed on a small development dataset.
- The two test accounts are persistent development accounts and are not intended for production use.
- No production authentication or password management mechanism has been implemented.
- No row-level security policy has been configured.
- No application-level authorization workflow has been implemented or tested.
- No protection against privileged database administrators has been attempted.

## 8. Conclusion

The Novera database now has a functional role-based access control model.

Administrative, read-only and read/write responsibilities are separated.

The implemented permissions have been tested using distinct login accounts, and all executed tests produced the expected results.

The database provides a foundation for application security, while business-level authorization remains the responsibility of the future Novera application.