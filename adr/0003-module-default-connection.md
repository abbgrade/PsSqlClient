# Use a module-default connection with explicit overrides

## Context and Problem Statement

The module initially supported only one connection stored in the session and reused by SQL commands. A connection parameter was later added to each command so scripts can use multiple concurrent SQL connections. The current behavior is implemented in [`ConnectInstanceCommand`](../src/PsSqlClient/ConnectInstanceCommand.cs), [`ClientCommand`](../src/PsSqlClient/ClientCommand.cs), and [`DisconnectInstanceCommand`](../src/PsSqlClient/DisconnectInstanceCommand.cs).

## Considered Options

* Require every command to receive its own explicit connection.
* Reuse a module-level default connection while allowing an explicit connection parameter.

## Decision Outcome

Chosen option: "Reuse a module-level default connection while allowing an explicit connection parameter". This preserves the original convenient session connection while allowing callers to supply separate connections for concurrent SQL work.

### Consequences

* Good, because commands can reuse the session connection by default, while scripts can pass distinct connections to support concurrent SQL operations.
* Bad, because the implicit connection remains shared session state; scripts that need isolation must explicitly manage and pass their connections.
