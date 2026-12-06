task InstallBuildDependencies -Jobs {
    Install-Module platyPs -Scope CurrentUser -ErrorAction Stop -Verbose
}

task InstallTestDependencies -Jobs InstallBuildDependencies, Install, {
    Install-Module PsSqlLocalDb -Scope CurrentUser -ErrorAction Stop -Verbose -AllowPrerelease
    Install-Module PsSqlTestServer -RequiredVersion 1.11.0 -Scope CurrentUser -ErrorAction Stop -Verbose -Force
}

task InstallReleaseDependencies -Jobs {}
