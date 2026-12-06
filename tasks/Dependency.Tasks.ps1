task InstallBuildDependencies -Jobs {
    Install-Module platyPs -Scope CurrentUser -ErrorAction Stop -Verbose
}

task InstallTestDependencies -Jobs InstallBuildDependencies, Install, {
    Install-Module Pester -MinimumVersion 5.2.0 -Scope CurrentUser -SkipPublisherCheck -Force -ErrorAction Stop -Verbose
    Install-Module PsSqlLocalDb -Scope CurrentUser -ErrorAction Stop -Verbose -AllowPrerelease
    Install-Module PsSqlTestServer -RequiredVersion 1.11.0 -Scope CurrentUser -ErrorAction Stop -Verbose -Force
}

task InstallReleaseDependencies -Jobs {}
