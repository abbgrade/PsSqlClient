# Use Microsoft.Data.SqlClient for database access

## Context and Problem Statement

The commands need SQL Server connections, commands, results, and bulk-copy operations. The first versions of the module used `System.Data.SqlClient`. When Microsoft replaced it with `Microsoft.Data.SqlClient` as the maintained SQL client provider, the module migrated to the newer provider to stay on maintained dependencies.

## Considered Options

* Continue using `System.Data.SqlClient`.
* Migrate to `Microsoft.Data.SqlClient`.

## Decision Outcome

Chosen option: "Migrate to `Microsoft.Data.SqlClient`", to keep the module on the maintained SQL client dependency. The implementation uses its SQL Server APIs, including `SqlConnection`, `SqlCommand`, and `SqlBulkCopy`.

### Consequences

* Good, because SQL Server-specific connection, authentication, and bulk-copy capabilities are available to the commands.
* Bad, because the module is coupled to this provider and must package its managed and platform-specific dependencies.
