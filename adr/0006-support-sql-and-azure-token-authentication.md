# Support SQL credentials and Azure access tokens

## Context and Problem Statement

`Connect-Instance` must connect to both SQL Server and Azure SQL using common authentication inputs. Individual parameters for connection properties are easier to use because callers do not have to learn connection-string syntax; connection strings remain supported. This record describes the current authentication handling in [`ConnectInstanceCommand`](../src/PsSqlClient/ConnectInstanceCommand.cs) and its connection tests in [`Connect-Instance.Tests.ps1`](../test/Connect-Instance.Tests.ps1).

## Considered Options

* Require callers to express connection and authentication settings only in a connection string.
* Accept individual connection and credential parameters, supplied access tokens, or acquire an Azure token with `DefaultAzureCredential`, while also supporting connection strings.

## Decision Outcome

Chosen option: "Accept individual connection and credential parameters, supplied access tokens, or acquire an Azure token with `DefaultAzureCredential`", while retaining connection-string support. Individual parameters let callers configure a connection without having to learn connection-string syntax.

### Consequences

* Good, because callers can provide connection properties and credentials as individual parameters, without learning connection-string syntax; connection strings, integrated authentication, supplied tokens, and the Azure credential chain are also supported.
* Bad, because token acquisition adds Azure Identity dependencies and depends on the credential sources available in the execution environment; only a subset of SQL authentication methods is supported.
