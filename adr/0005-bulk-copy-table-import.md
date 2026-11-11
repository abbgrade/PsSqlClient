# Use SqlBulkCopy for table imports

## Context and Problem Statement

`Export-Table` accepts objects from the PowerShell pipeline and writes them to a SQL table. Inserting each object separately would be inefficient, so the module uses `SqlBulkCopy`. The current implementation in [`ExportTableCommand`](../src/PsSqlClient/ExportTableCommand.cs) stages input in a `DataTable` before writing; streaming objects directly to the bulk-copy API may be an improvement in the future.

## Considered Options

* Insert each pipeline object with an individual SQL command.
* Buffer objects and write them using `SqlBulkCopy` (current implementation).
* Stream objects directly to a bulk-copy API (potential future improvement).

## Decision Outcome

Chosen option: "Use `SqlBulkCopy` rather than inserting each object individually", to avoid the inefficiency of one insert per object. The current implementation buffers objects in a `DataTable`; direct streaming remains a possible future improvement, not a decision implemented by this ADR.

### Consequences

* Good, because the command uses SQL Server's bulk import mechanism and exposes options for controlling the operation.
* Bad, because all input rows are held in a `DataTable` until pipeline completion, so memory use grows with input size and the write begins only after input has been collected.
