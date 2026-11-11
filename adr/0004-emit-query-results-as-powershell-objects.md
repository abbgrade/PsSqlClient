# Emit query results as PowerShell objects

## Context and Problem Statement

Query results should be convenient to inspect and compose with PowerShell pipelines, while scalar queries have a separate use case. The original design discussion is not available; this record describes the current behavior in [`InvokeCommandCommand`](../src/PsSqlClient/InvokeCommandCommand.cs), [`InvokeProcedureCommand`](../src/PsSqlClient/InvokeProcedureCommand.cs), and [`GetValueCommand`](../src/PsSqlClient/GetValueCommand.cs).

## Considered Options

* Return provider-specific tables or datasets.
* Emit one `PSObject` per result row and use a separate command for scalar results.
* Stream rows directly from a data reader.

## Decision Outcome

Chosen option: "Emit one `PSObject` per result row and use a separate command for scalar results", because emitting each row as an object fits PowerShell's pipeline model: callers can pass results directly to commands that select, filter, sort, or transform objects. The scalar command returns a single value directly.

### Consequences

* Good, because result rows work naturally with PowerShell property access and pipeline commands, including across multiple result sets.
* Bad, because the query commands fill a `DataSet` before emitting rows, so memory use grows with the complete result.
