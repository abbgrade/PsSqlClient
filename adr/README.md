# Architecture Decision Records

Architecture Decision Records (ADRs) document significant architectural decisions for PsSqlClient, including the context, alternatives considered, rationale, and consequences.

## Writing an ADR

1. Copy the [ADR template](./adr-template.md).
2. Name the file with the next sequential four-digit number and a short kebab-case title, for example `0001-connection-management.md`.
3. Keep the record focused on one decision. Add the decision to the list below in numerical order.
4. Preserve accepted decisions. If a decision changes, add a new ADR that explains the change and links to the superseded record.

## Decisions

1. [Implement PowerShell commands as compiled cmdlets](./0001-compiled-powershell-cmdlets.md)
2. [Use Microsoft.Data.SqlClient for database access](./0002-use-microsoft-data-sqlclient.md)
3. [Use a module-default connection with explicit overrides](./0003-module-default-connection.md)
4. [Emit query results as PowerShell objects](./0004-emit-query-results-as-powershell-objects.md)
5. [Use SqlBulkCopy for table imports](./0005-bulk-copy-table-import.md)
6. [Support SQL credentials and Azure access tokens](./0006-support-sql-and-azure-token-authentication.md)
