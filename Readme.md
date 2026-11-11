# PsSqlClient

PsSqlClient is a compiled PowerShell module for SQL Server and Azure SQL workflows commonly handled by [SQLCMD](https://learn.microsoft.com/sql/tools/sqlcmd/sqlcmd-utility) and [BCP](https://learn.microsoft.com/sql/tools/bcp-utility). It provides PowerShell commands for connecting to databases, running SQL commands and stored procedures, reading scalar values, and bulk-copying PowerShell objects into tables. It is part of [PsSqlUtils](https://github.com/abbgrade/PsSqlUtils).

For command details, visit the [online documentation](https://abbgrade.github.io/PsSqlClient/).

## Installation

Install the module from the [PowerShell Gallery](https://www.powershellgallery.com/packages/PsSqlClient):

```powershell
Install-Module -Name PsSqlClient -Scope CurrentUser
```

Alternatively, build and install it from source:

1. Clone this repository.
2. Install InvokeBuild and the project dependencies.
3. Run the installation task from the repository root:

```powershell
Invoke-Build Install
```

## Usage

See the [command reference](https://abbgrade.github.io/PsSqlClient/docs/) for command details and additional examples.

### Copy from CSV to SQL database

```powershell
# Connect to SQL Server LocalDB using the current Windows login.
Connect-TSqlInstance -DataSource '(LocalDb)\MSSQLLocalDB'

# Create a temporary table with columns matching the CSV file.
Invoke-TSqlCommand 'CREATE TABLE #Test (Id INT NULL, Name NVARCHAR(MAX))'

# Import the CSV rows into the table.
Import-Csv 'test.csv' | Export-TSqlTable '#Test'
```

This example requires SQL Server LocalDB and a `test.csv` file with `Id` and `Name` columns.

### Get a single value

```powershell
# Connect to SQL Server LocalDB using the current Windows login.
Connect-TSqlInstance -DataSource '(LocalDb)\MSSQLLocalDB'

# Get a scalar value from the database.
[string] $databaseName = Get-TSqlValue 'SELECT DB_NAME()'
```

### Parameterize a query and process results in a pipeline

```powershell
# Connect to SQL Server LocalDB using the current Windows login.
Connect-TSqlInstance -DataSource '(LocalDb)\MSSQLLocalDB'

# Get table metadata from master, then sort and select the first five rows.
Invoke-TSqlProcedure 'sp_tables' @{ 'table_qualifier' = 'master' } |
    Sort-Object TABLE_NAME |
    Select-Object -First 5
```

## Commands

| Command | Description |
| --- | --- |
| [Connect-TSqlInstance](./docs/Connect-TSqlInstance.md) | Open a SQL Server or Azure SQL connection. |
| [Disconnect-TSqlInstance](./docs/Disconnect-TSqlInstance.md) | Close a connection. |
| [Test-TSqlConnection](./docs/Test-TSqlConnection.md) | Test a connection and its current database. |
| [Invoke-TSqlCommand](./docs/Invoke-TSqlCommand.md) | Run SQL text, a SQL file, or a stored procedure and return result rows. |
| [Invoke-TSqlProcedure](./docs/Invoke-TSqlProcedure.md) | Run a stored procedure, SQL text, or a SQL file and return result rows. |
| [Get-TSqlValue](./docs/Get-TSqlValue.md) | Return the first value from a SQL command or stored procedure. |
| [Export-TSqlTable](./docs/Export-TSqlTable.md) | Bulk-copy pipeline objects into a SQL table. |

## Changelog

See the [changelog](./CHANGELOG.md) file.

## Development

[![.github/workflows/build-validation.yml](https://github.com/abbgrade/PsSqlClient/actions/workflows/build-validation.yml/badge.svg?branch=develop)](https://github.com/abbgrade/PsSqlClient/actions/workflows/build-validation.yml)

- See the [architecture decision records](./adr/README.md) for significant architectural decisions.
- This is a compiled .NET 8 PowerShell module. Its cmdlets are implemented in C# and use Microsoft.Data.SqlClient.
- [VSCode](https://code.visualstudio.com) is recommended as IDE. [VSCode Tasks](https://code.visualstudio.com/docs/editor/tasks) are configured.
- Build automation is based on [InvokeBuild](https://github.com/nightroman/Invoke-Build)
- Documentation is based on [platyPs](https://github.com/PowerShell/platyPS)
- Test automation is based on [Pester](https://pester.dev)
- Commands are named based on [Approved Verbs for PowerShell Commands](https://docs.microsoft.com/de-de/powershell/scripting/developer/cmdlet/approved-verbs-for-windows-powershell-commands)
- This project uses [git-flow](https://github.com/nvie/gitflow).
- This project uses [keep a changelog](https://keepachangelog.com/en/1.0.0/).
- This project uses [PsBuildTasks](https://github.com/abbgrade/PsBuildTasks).

### Build

The build scripts require InvokeBuild. If it is not installed, install it with the command `Install-Module InvokeBuild -Scope CurrentUser`.

You can build the module using the VS Code build task or with the command `Invoke-Build Build`.

### Testing

The tests are based on Pester. If it is not installed, install it with `Install-Module Pester -Force -SkipPublisherCheck`. Database tests use PsSqlTestServer, which can be installed with `Install-Module PsSqlTestServer -Scope CurrentUser`. Docker-based tests create a SQL Server container; install [Docker](https://www.docker.com/get-started) and PSDocker (`Install-Module PSDocker -Scope CurrentUser`) to run them. Other test groups may require LocalDB or Azure SQL credentials.

For local testing use the VSCode test tasks or execute the test scripts directly or with `Invoke-Pester`.
The InvokeBuild test tasks are for CI and do not generate console output.

### Release

1. Create a release branch using git-flow.
2. Update the version number in the module manifest.
3. Update the changelog in [CHANGELOG.md](./CHANGELOG.md).
4. If you want to create a pre-release.
   1. Push the release branch to github, to publish the pre-release to PsGallery.
5. Finish release using git-flow.
6. Check if tags are not pushed to github.
7. Check if the release branch is deleted on github.
8. Create the release on github.
