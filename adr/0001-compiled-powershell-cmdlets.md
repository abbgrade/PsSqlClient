# Implement PowerShell commands as compiled cmdlets

## Context and Problem Statement

PsSqlClient exposes SQL operations as PowerShell commands that participate in PowerShell parameter binding and pipelines. The earlier [`PsSqlLegacy`](https://github.com/abbgrade/PsSqlLegacy) module used script commands backed by SQLCMD or a SQL client library, but had limitations in output management and error handling. This record describes the move to compiled cmdlets, based on that experience and the current implementation.

## Considered Options

* Continue the PsSqlLegacy approach: implement commands as PowerShell script functions that invoke SQLCMD or load and call a SQL client DLL.
* Implement commands as compiled .NET cmdlets.

## Decision Outcome

Chosen option: "Implement commands as compiled .NET cmdlets", to provide more control over PowerShell output and error handling than the earlier PsSqlLegacy approach. The current commands derive from `PSCmdlet`, emit PowerShell objects, and translate SQL informational messages and errors into PowerShell streams while using `Microsoft.Data.SqlClient` directly.

### Consequences

* Good, because .NET types and PowerShell's cmdlet lifecycle and parameter binding are available directly.
* Bad, because building and packaging the module requires a compatible .NET and PowerShell runtime and its assemblies.
