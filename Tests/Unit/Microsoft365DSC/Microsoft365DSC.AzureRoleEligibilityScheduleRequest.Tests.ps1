[CmdletBinding()]
param(
)

$M365DSCTestFolder = Join-Path -Path $PSScriptRoot `
    -ChildPath '..\..\Unit' `
    -Resolve
$CmdletModule = (Join-Path -Path $M365DSCTestFolder `
        -ChildPath '\Stubs\Microsoft365.psm1' `
        -Resolve)
$GenericStubPath = (Join-Path -Path $M365DSCTestFolder `
        -ChildPath '\Stubs\Generic.psm1' `
        -Resolve)
Import-Module -Name (Join-Path -Path $M365DSCTestFolder `
        -ChildPath '\UnitTestHelper.psm1' `
        -Resolve)
$Global:DscHelper = New-M365DscUnitTestHelper -StubModule $CmdletModule `
    -DscResource 'AzureRoleEligibilityScheduleRequest' -GenericStubModule $GenericStubPath

Describe -Name $Global:DscHelper.DescribeHeader -Fixture {
    InModuleScope -ModuleName $Global:DscHelper.ModuleName -ScriptBlock {
        Invoke-Command -ScriptBlock $Global:DscHelper.InitializeScript -NoNewScope
        BeforeAll {
            $Global:CurrentModeIsExport = $false
            $secpasswd = ConvertTo-SecureString (New-Guid | Out-String) -AsPlainText -Force
            $Credential = New-Object System.Management.Automation.PSCredential ('tenantadmin@onmicrosoft.com', $secpasswd)
            $Script:exportedInstances = $null
            $Script:ExportMode = $null
            Mock -CommandName Add-M365DSCTelemetryEvent -ModuleName '_Shared' -MockWith {
            }

            Mock -ModuleName M365DSCUtil -CommandName Confirm-M365DSCDependencies -MockWith {
            }

            Mock -CommandName New-M365DSCConnection -ModuleName '_Shared' -MockWith {
                return 'Credentials'
            }

            Mock -CommandName New-AzRoleEligibilityScheduleRequest -MockWith {
            }

            Mock -CommandName Get-AzADUser -MockWith {
                return @{
                    Id = '123456'
                    UserPrincipalName = 'John.Smith@contoso.com'
                }
            }

            Mock -CommandName Get-AzRoleDefinition -MockWith {
                return @{
                    Name = 'Owner'
                    Id   = '12345'
                }
            }
            Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                return @{
                    Name             = '12345-12345-12345-12345-12345'
                    RoleDefinitionId = '/subscriptions/12345678-1234-1234-1234-123456789012/providers/Microsoft.Authorization/roleDefinitions/12345'
                    Scope            = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    PrincipalId      = '123456'
                    PrincipalType    = 'User'
                    StartDateTime    = [System.DateTime]::Parse('2021-09-01T02:40:44Z').ToUniversalTime()
                    EndDateTime      = [System.DateTime]::Parse('2025-10-31T02:40:09Z').ToUniversalTime()
                }
            }

            # Mock Write-M365DSCHost to hide output during the tests
            Mock -CommandName Write-M365DSCHost -MockWith {
            }
            $Script:exportedInstance = $null
            $Script:exportedInstances = $null
            $Script:ExportMode = $false
            $Script:PrincipalByNameCache = $null
            $Script:PrincipalByIdCache = $null
            $Script:RoleDefinitions = $null
            $Script:AllSchedules = $null
        }
        # Test contexts
        Context -Name 'The instance should exist but it DOES NOT' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Present";
                    Principal            = "John.Smith@contoso.com";
                    PrincipalType        = "User"
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime             = '2023-09-01T02:40:44Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            endDateTime = '2099-10-31T02:40:09Z'
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }
            }
            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Absent'
            }
            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }
            It 'Should Create the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }
        }

        Context -Name 'The instance exists but it SHOULD NOT' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Absent";
                    PrincipalType        = "User"
                    Principal            = "John.Smith@contoso.com";
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }
            }

            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Present'
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should Remove the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }
        }

        Context -Name 'The instance Exists and Values are already in the desired state' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Present";
                    PrincipalType        = "User"
                    Principal            = "John.Smith@contoso.com";
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }
            }

            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Present'
            }

            It 'Should return true from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
            }
        }
        Context -Name 'The instance Exists and specified Values are NOT in the desired state' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Present";
                    PrincipalType        = "User"
                    Principal            = "John.Smith@contoso.com";
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime = '2023-01-01T02:40:44Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            endDateTime = (Get-Date).AddYears(1).ToString("yyyy-MM-ddTHH:mm:ssZ")
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }
            }

            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Present'
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should call the Set to Update the instance' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }
        }
        Context -Name 'Set() should throw when Role Definition is not found' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Present";
                    Principal            = "John.Smith@contoso.com";
                    PrincipalType        = "User"
                    RoleDefinition       = "NonExistentRole";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime = '2023-09-01T02:40:44Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            endDateTime = '2099-10-31T02:40:09Z'
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }

                Mock -CommandName Get-AzRoleDefinition -MockWith {
                    return $null
                }
            }

            It 'Should throw when Role Definition lookup fails' {
                { (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set() } | Should -Throw -ExpectedMessage "*Couldn't find Role Definition*"
            }
        }

        Context -Name 'Set() should throw when Principal is not found' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012";
                    Ensure               = "Present";
                    Principal            = "NonExistent@contoso.com";
                    PrincipalType        = "User"
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime   = '2023-09-01T02:40:44Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            endDateTime = '2099-10-31T02:40:09Z'
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }

                Mock -CommandName Get-AzADUser -MockWith {
                    return $null
                }
            }

            It 'Should throw when Principal lookup fails' {
                { (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set() } | Should -Throw -ExpectedMessage "*Couldn't find Principal*"
            }
        }

        Context -Name 'The instance has a duration without a start and the tenant lists it' -Fixture {
            BeforeAll {
                $testParams = @{
                    DirectoryScopeId = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    Ensure           = 'Present'
                    PrincipalType    = 'User'
                    Principal        = 'John.Smith@contoso.com'
                    RoleDefinition   = 'Owner'
                    ScheduleInfo     = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            duration = 'P30D'
                            type     = 'afterDuration'
                        }
                    }
                    Credential       = $Credential
                }

                $Script:ScheduleStart = [System.DateTime]::UtcNow.AddDays(-10)
                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return @{
                        Name             = '12345-12345-12345-12345-12345'
                        RoleDefinitionId = '/subscriptions/12345678-1234-1234-1234-123456789012/providers/Microsoft.Authorization/roleDefinitions/12345'
                        Scope            = '/subscriptions/12345678-1234-1234-1234-123456789012'
                        PrincipalId      = '123456'
                        PrincipalType    = 'User'
                        StartDateTime    = $Script:ScheduleStart
                        EndDateTime      = $Script:ScheduleStart.AddDays(30)
                    }
                }
            }

            It 'Should return true from the Test method when the schedule ends the duration after its start' {
                $Script:ScheduleStart = [System.DateTime]::UtcNow.AddDays(-10)
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
            }

            It 'Should return true from the Test method and not update from the Set method when the schedule has ended' {
                $Script:ScheduleStart = [System.DateTime]::UtcNow.AddDays(-60)
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 0
            }
        }

        Context -Name 'The instance has ended and the tenant no longer lists it' -Fixture {
            BeforeAll {
                $testParams = @{
                    DirectoryScopeId = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    Ensure           = 'Present'
                    PrincipalType    = 'User'
                    Principal        = 'John.Smith@contoso.com'
                    RoleDefinition   = 'Owner'
                    ScheduleInfo     = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime = '2025-01-01T00:00:00Z'
                        expiration    = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            duration = 'P30D'
                            type     = 'afterDuration'
                        }
                    }
                    Credential       = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }
            }

            It 'Should return true from the Test method and not create from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 0
            }
        }

        Context -Name 'The instance has a duration without a start and only the request history lists it' -Fixture {
            BeforeAll {
                $testParams = @{
                    DirectoryScopeId = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    Ensure           = 'Present'
                    PrincipalType    = 'User'
                    Principal        = 'John.Smith@contoso.com'
                    RoleDefinition   = 'Owner'
                    ScheduleInfo     = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            duration = 'P30D'
                            type     = 'afterDuration'
                        }
                    }
                    Credential       = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }

                $Script:GrantStart = [System.DateTime]::UtcNow.AddDays(-60)
                $Script:RemovedAfterGrant = $false
                $Script:HistoryReadFails = $false
                Mock -CommandName Get-AzRoleEligibilityScheduleRequest -MockWith {
                    if ($Script:HistoryReadFails)
                    {
                        throw 'The client does not have authorization to perform action.'
                    }

                    $scope = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    $roleDefinitionId = "$scope/providers/Microsoft.Authorization/roleDefinitions/12345"
                    $requests = @(
                        @{
                            Scope                     = $scope
                            RoleDefinitionId          = $roleDefinitionId
                            PrincipalId               = '123456'
                            RequestType               = 'AdminAssign'
                            Status                    = 'Provisioned'
                            CreatedOn                 = $Script:GrantStart
                            ScheduleInfoStartDateTime = $Script:GrantStart
                            ExpirationType            = 'AfterDuration'
                            ExpirationDuration        = 'P30D'
                        }
                        @{
                            Scope            = $scope
                            RoleDefinitionId = $roleDefinitionId
                            PrincipalId      = '123456'
                            RequestType      = 'SelfActivate'
                            Status           = 'Provisioned'
                            CreatedOn        = $Script:GrantStart.AddDays(1)
                        }
                        @{
                            Scope            = "$scope/resourceGroups/rg-001"
                            RoleDefinitionId = $roleDefinitionId
                            PrincipalId      = '123456'
                            RequestType      = 'AdminRemove'
                            Status           = 'Revoked'
                            CreatedOn        = $Script:GrantStart.AddDays(2)
                        }
                        @{
                            Scope            = $scope
                            RoleDefinitionId = $roleDefinitionId
                            PrincipalId      = '123456'
                            RequestType      = 'AdminRemove'
                            Status           = 'AdminDenied'
                            CreatedOn        = $Script:GrantStart.AddDays(3)
                        }
                    )
                    if ($Script:RemovedAfterGrant)
                    {
                        $requests += @{
                            Scope            = $scope
                            RoleDefinitionId = $roleDefinitionId
                            PrincipalId      = '123456'
                            RequestType      = 'AdminRemove'
                            Status           = 'Revoked'
                            CreatedOn        = $Script:GrantStart.AddDays(4)
                        }
                    }
                    return $requests
                }

                Mock -CommandName Write-Warning -MockWith {
                }
            }

            It 'Should return true from the Test method and not create from the Set method when the granted duration has passed' {
                $Script:GrantStart = [System.DateTime]::UtcNow.AddDays(-60)
                $Script:RemovedAfterGrant = $false
                $Script:HistoryReadFails = $false
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 0
                Should -Invoke -CommandName Get-AzRoleEligibilityScheduleRequest -ParameterFilter {
                    $Scope -eq '/subscriptions/12345678-1234-1234-1234-123456789012' -and $Filter -eq "principalId eq '123456'"
                }
            }

            It 'Should create the instance from the Set method when the granted duration lies ahead' {
                $Script:GrantStart = [System.DateTime]::UtcNow.AddDays(-10)
                $Script:RemovedAfterGrant = $false
                $Script:HistoryReadFails = $false
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }

            It 'Should create the instance from the Set method when a removal followed the grant' {
                $Script:GrantStart = [System.DateTime]::UtcNow.AddDays(-60)
                $Script:RemovedAfterGrant = $true
                $Script:HistoryReadFails = $false
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }

            It 'Should warn, report drift and create the instance when the request history cannot be read' {
                $Script:GrantStart = [System.DateTime]::UtcNow.AddDays(-60)
                $Script:RemovedAfterGrant = $false
                $Script:HistoryReadFails = $true
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
                { (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set() } | Should -Not -Throw
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
                Should -Invoke -CommandName Write-Warning -ParameterFilter {
                    $Message -like '*Microsoft.Authorization/roleEligibilityScheduleRequests/read*'
                }
            }
        }

        Context -Name 'The instance has a duration without a start and the tenant still lists it without an end' -Fixture {
            BeforeAll {
                $testParams = @{
                    DirectoryScopeId = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    Ensure           = 'Present'
                    PrincipalType    = 'User'
                    Principal        = 'John.Smith@contoso.com'
                    RoleDefinition   = 'Owner'
                    ScheduleInfo     = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            duration = 'PT5M'
                            type     = 'afterDuration'
                        }
                    }
                    Credential       = $Credential
                }

                $Script:GrantStart = [System.DateTime]::UtcNow.AddMinutes(-7)
                $Script:ListedScheduleName = 'grant-request-1'
                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return @{
                        Name             = $Script:ListedScheduleName
                        RoleDefinitionId = '/subscriptions/12345678-1234-1234-1234-123456789012/providers/Microsoft.Authorization/roleDefinitions/12345'
                        Scope            = '/subscriptions/12345678-1234-1234-1234-123456789012'
                        PrincipalId      = '123456'
                        PrincipalType    = 'User'
                        StartDateTime    = $Script:GrantStart
                        EndDateTime      = $null
                    }
                }

                Mock -CommandName Get-AzRoleEligibilityScheduleRequest -MockWith {
                    return @(
                        @{
                            Name                      = 'grant-request-1'
                            Scope                     = '/subscriptions/12345678-1234-1234-1234-123456789012'
                            RoleDefinitionId          = '/subscriptions/12345678-1234-1234-1234-123456789012/providers/Microsoft.Authorization/roleDefinitions/12345'
                            PrincipalId               = '123456'
                            RequestType               = 'AdminAssign'
                            Status                    = 'Provisioned'
                            CreatedOn                 = $Script:GrantStart
                            ScheduleInfoStartDateTime = $Script:GrantStart
                            ExpirationType            = 'AfterDuration'
                            ExpirationDuration        = 'PT5M'
                        }
                    )
                }
            }

            It 'Should return true from the Test method and not update from the Set method when the listed schedule is the ended grant' {
                $Script:ListedScheduleName = 'grant-request-1'
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 0
            }

            It 'Should return false from the Test method when the listed schedule is another grant without an end' {
                $Script:ListedScheduleName = 'permanent-grant'
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }
        }

        Context -Name 'Management Group scope - The instance should exist but it DOES NOT' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/providers/Microsoft.Management/managementGroups/MyManagementGroup";
                    Ensure               = "Present";
                    Principal            = "John.Smith@contoso.com";
                    PrincipalType        = "User"
                    RoleDefinition       = "Reader";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime   = '2023-09-01T02:40:44Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            endDateTime = (Get-Date).AddYears(1).ToString("yyyy-MM-ddTHH:mm:ssZ")
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }
            }
            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Absent'
            }
            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }
            It 'Should Create the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }
        }

        Context -Name 'Root Management Group scope - The instance Exists and Values are already in the desired state' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/providers/Microsoft.Management/managementGroups/rootGroup";
                    Ensure               = "Present";
                    PrincipalType        = "User"
                    Principal            = "John.Smith@contoso.com";
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            type        = 'afterDateTime'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return @{
                        Name             = '12345-12345-12345-12345-12345'
                        RoleDefinitionId = '/providers/Microsoft.Management/managementGroups/rootGroup/providers/Microsoft.Authorization/roleDefinitions/12345'
                        Scope            = '/providers/Microsoft.Management/managementGroups/rootGroup'
                        PrincipalId      = '123456'
                        PrincipalType    = 'User'
                        StartDateTime    = [System.DateTime]::Parse('2021-09-01T02:40:44Z').ToUniversalTime()
                        EndDateTime      = [System.DateTime]::Parse('2025-10-31T02:40:09Z').ToUniversalTime()
                    }
                }
            }

            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Present'
            }

            It 'Should return true from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
            }
        }

        Context -Name 'Group principal with noExpiration - The instance should exist but it DOES NOT' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/subscriptions/12345678-1234-1234-1234-123456789012/resourceGroups/rg-production";
                    Ensure               = "Present";
                    Principal            = "SecurityGroup";
                    PrincipalType        = "Group"
                    RoleDefinition       = "Contributor";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        startDateTime = '2024-01-01T00:00:00Z'
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            type = 'noExpiration'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzADGroup -MockWith {
                    return @{
                        Id          = '654321'
                        DisplayName = 'SecurityGroup'
                    }
                }

                Mock -CommandName Get-AzRoleDefinition -MockWith {
                    return @{
                        Name = 'Contributor'
                        Id   = '67890'
                    }
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return $null
                }
            }

            It 'Should return Absent from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Absent'
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should Create the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Set()
                Should -Invoke -CommandName New-AzRoleEligibilityScheduleRequest -Exactly 1
            }
        }

        Context -Name 'noExpiration with root management group - The instance Exists and Values are already in the desired state' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $testParams = @{
                    DirectoryScopeId     = "/providers/Microsoft.Management/managementGroups/rootGroup";
                    Ensure               = "Present";
                    PrincipalType        = "User"
                    Principal            = "John.Smith@contoso.com";
                    RoleDefinition       = "Owner";
                    ScheduleInfo         = [MSFT_AzureRoleEligibilityScheduleRequestSchedule] @{
                        expiration = [MSFT_AzureRoleEligibilityScheduleRequestScheduleExpiration] @{
                            type = 'noExpiration'
                        }
                    }
                    SubscriptionId       = "00000000-0000-0000-0000-000000000000"
                    Credential           = $Credential
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    return @{
                        Name             = '12345-12345-12345-12345-12345'
                        RoleDefinitionId = '/providers/Microsoft.Management/managementGroups/rootGroup/providers/Microsoft.Authorization/roleDefinitions/12345'
                        Scope            = '/providers/Microsoft.Management/managementGroups/rootGroup'
                        PrincipalId      = '123456'
                        PrincipalType    = 'User'
                        StartDateTime    = [System.DateTime]::Parse('2021-09-01T14:30:00Z').ToUniversalTime()
                        EndDateTime      = $null
                    }
                }
            }

            It 'Should return Values from the Get method' {
                ((New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()).Ensure | Should -Be 'Present'
            }

            It 'Should return true from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Test() | Should -Be $true
            }

            It 'Should format PM StartDateTime with 24-hour format' {
                $result = (New-M365DSCResourceInstance -ResourceName 'AzureRoleEligibilityScheduleRequest' -Property $testParams).Get().ToHashtable()
                $result.ScheduleInfo.StartDateTime | Should -Be '2021-09-01T14:30:00Z'
            }
        }

        Context -Name 'ReverseDSC Tests' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    SubscriptionId = "00000000-0000-0000-0000-000000000000"
                    Credential     = $Credential
                }

                Mock -CommandName Get-AzTenant -MockWith {
                    return @{
                        TenantRootGroupId = 'rootTenantGroupId'
                    }
                }

                Mock -CommandName Get-AzManagementGroup -MockWith {
                    return @{
                        Name     = 'rootTenantGroupId'
                        Type     = '/providers/Microsoft.Management/managementGroups'
                        Children = @(
                            @{
                                Name = 'childMgGroup'
                                Type = '/providers/Microsoft.Management/managementGroups'
                                Children = @()
                            }
                        )
                    }
                }

                Mock -CommandName Get-AzSubscription -MockWith {
                    return @()
                }
            }

            It 'Should Reverse Engineer resource from the Export method' {
                $result = Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                $result | Should -Not -BeNullOrEmpty
            }

            It 'Should not call Get-AzRoleEligibilitySchedule with Scope /' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $Scope -eq '/'
                } -Exactly 0
            }

            It 'Should call Get-AzRoleEligibilitySchedule with root management group scope' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $Scope -eq '/providers/Microsoft.Management/managementGroups/rootTenantGroupId'
                } -Exactly 1
            }

            It 'Should call Get-AzRoleEligibilitySchedule with child management group scope' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $Scope -eq '/providers/Microsoft.Management/managementGroups/childMgGroup'
                } -Exactly 1
            }

            It 'Should call Get-AzTenant to discover root management group' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzTenant -Exactly 1
            }

            It 'Should call Get-AzManagementGroup with root group ID for recursive expansion' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzManagementGroup -ParameterFilter {
                    $GroupName -eq 'rootTenantGroupId' -and $Expand -eq $true -and $Recurse -eq $true
                } -Exactly 1
            }
        }

        Context -Name 'ReverseDSC Tests - Filter omission when empty' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    SubscriptionId = "00000000-0000-0000-0000-000000000000"
                    Credential     = $Credential
                    Filter     = ''
                }

                Mock -CommandName Get-AzTenant -MockWith {
                    return $null
                }

                Mock -CommandName Get-AzManagementGroup -MockWith {
                    return @()
                }

                Mock -CommandName Get-AzSubscription -MockWith {
                    return @(
                        @{ Id = 'sub-001' }
                    )
                }

                Mock -CommandName Set-AzContext -MockWith {}

                Mock -CommandName Invoke-AzRestMethod -MockWith {
                    return @{ StatusCode = 200; Content = '{"value":[]}' }
                }
            }

            It 'Should call Get-AzRoleEligibilitySchedule without -Filter parameter when Filter is empty' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $null -eq $Filter
                }
            }
        }

        Context -Name 'ReverseDSC Tests - Schedules listed without an end' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    SubscriptionId = '00000000-0000-0000-0000-000000000000'
                    Credential     = $Credential
                }

                Mock -CommandName Get-AzTenant -MockWith {
                    return @{
                        TenantRootGroupId = 'rootTenantGroupId'
                    }
                }

                Mock -CommandName Get-AzManagementGroup -MockWith {
                    return @{
                        Name     = 'rootTenantGroupId'
                        Type     = '/providers/Microsoft.Management/managementGroups'
                        Children = @()
                    }
                }

                Mock -CommandName Get-AzSubscription -MockWith {
                    return @()
                }

                Mock -CommandName Get-AzRoleEligibilitySchedule -MockWith {
                    $scope = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    return @(
                        @{
                            Name             = 'grant-request-1'
                            RoleDefinitionId = "$scope/providers/Microsoft.Authorization/roleDefinitions/12345"
                            Scope            = $scope
                            PrincipalId      = '123456'
                            PrincipalType    = 'User'
                            StartDateTime    = [System.DateTime]::UtcNow.AddMinutes(-7)
                            EndDateTime      = $null
                        }
                        @{
                            Name             = 'permanent-grant'
                            RoleDefinitionId = "$scope/providers/Microsoft.Authorization/roleDefinitions/12345"
                            Scope            = $scope
                            PrincipalId      = '654321'
                            PrincipalType    = 'User'
                            StartDateTime    = [System.DateTime]::UtcNow.AddDays(-7)
                            EndDateTime      = $null
                        }
                    )
                }

                Mock -CommandName Get-AzRoleEligibilityScheduleRequest -MockWith {
                    $scope = '/subscriptions/12345678-1234-1234-1234-123456789012'
                    return @(
                        @{
                            Name                      = 'grant-request-1'
                            Scope                     = $scope
                            RoleDefinitionId          = "$scope/providers/Microsoft.Authorization/roleDefinitions/12345"
                            PrincipalId               = '123456'
                            RequestType               = 'AdminAssign'
                            Status                    = 'Provisioned'
                            CreatedOn                 = [System.DateTime]::UtcNow.AddMinutes(-7)
                            ScheduleInfoStartDateTime = [System.DateTime]::UtcNow.AddMinutes(-7)
                            ExpirationType            = 'AfterDuration'
                            ExpirationDuration        = 'PT5M'
                        }
                        @{
                            Name                      = 'permanent-grant'
                            Scope                     = $scope
                            RoleDefinitionId          = "$scope/providers/Microsoft.Authorization/roleDefinitions/12345"
                            PrincipalId               = '654321'
                            RequestType               = 'AdminAssign'
                            Status                    = 'Provisioned'
                            CreatedOn                 = [System.DateTime]::UtcNow.AddDays(-7)
                            ScheduleInfoStartDateTime = [System.DateTime]::UtcNow.AddDays(-7)
                            ExpirationType            = 'NoExpiration'
                        }
                    )
                }
            }

            It 'Should skip the schedule whose granting request has ended and export the permanent one' {
                $result = Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                ([regex]::Matches($result, 'AzureRoleEligibilityScheduleRequest "')).Count | Should -Be 1
                Should -Invoke -CommandName Get-AzRoleEligibilityScheduleRequest -Exactly 1 -ParameterFilter {
                    $Scope -eq '/subscriptions/12345678-1234-1234-1234-123456789012' -and $Filter -eq 'atScope()'
                }
            }
        }

        Context -Name 'ReverseDSC Tests - Resource groups of all subscriptions' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    SubscriptionId = "00000000-0000-0000-0000-000000000000"
                    Credential     = $Credential
                }

                Mock -CommandName Get-AzTenant -MockWith {
                    return $null
                }

                Mock -CommandName Get-AzManagementGroup -MockWith {
                    return @()
                }

                Mock -CommandName Get-AzSubscription -MockWith {
                    return @(
                        @{ Id = 'sub-001' }
                    )
                }

                Mock -CommandName Set-AzContext -MockWith {}

                Mock -CommandName Invoke-AzRestMethod -ParameterFilter { $Path -eq '/subscriptions/sub-001/resourcegroups?api-version=2021-04-01' } -MockWith {
                    return @{ StatusCode = 200; Content = '{"value":[{"name":"rg-001"}],"nextLink":"https://management.azure.com/next"}' }
                }

                Mock -CommandName Invoke-AzRestMethod -ParameterFilter { $Uri -eq 'https://management.azure.com/next' } -MockWith {
                    return @{ StatusCode = 200; Content = '{"value":[{"name":"rg-002"}]}' }
                }
            }

            It 'Should query the resource groups of every page without changing the Azure context' {
                Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $Scope -eq '/subscriptions/sub-001/resourceGroups/rg-001'
                } -Exactly 1
                Should -Invoke -CommandName Get-AzRoleEligibilitySchedule -ParameterFilter {
                    $Scope -eq '/subscriptions/sub-001/resourceGroups/rg-002'
                } -Exactly 1
                Should -Invoke -CommandName Set-AzContext -Exactly 0
            }
        }

        Context -Name 'ReverseDSC Tests - Unresolved principal' -Fixture {
            BeforeAll {
                $Script:RoleDefinitions = $null
                $Script:AllSchedules = $null
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    SubscriptionId = "00000000-0000-0000-0000-000000000000"
                    Credential     = $Credential
                }

                Mock -CommandName Get-AzTenant -MockWith {
                    return @{
                        TenantRootGroupId = 'rootTenantGroupId'
                    }
                }

                Mock -CommandName Get-AzManagementGroup -MockWith {
                    return @{
                        Name     = 'rootTenantGroupId'
                        Type     = '/providers/Microsoft.Management/managementGroups'
                        Children = @()
                    }
                }

                Mock -CommandName Get-AzSubscription -MockWith {
                    return @()
                }

                Mock -CommandName Get-AzADUser -MockWith {
                    return $null
                }
            }

            It 'Should skip the instance instead of failing' {
                $result = Invoke-M365DSCResourceMethod -ResourceName 'AzureRoleEligibilityScheduleRequest' -MethodName 'Export' -Parameters $testParams
                $result | Should -Not -BeLike '*12345-12345-12345-12345-12345*'
            }
        }
    }
}

Invoke-Command -ScriptBlock $Global:DscHelper.CleanupScript -NoNewScope
