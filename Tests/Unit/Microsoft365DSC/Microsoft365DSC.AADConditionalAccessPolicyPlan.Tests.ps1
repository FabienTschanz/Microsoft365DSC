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
    -DscResource 'AADConditionalAccessPolicyPlan' -GenericStubModule $GenericStubPath
Describe -Name $Global:DscHelper.DescribeHeader -Fixture {
    InModuleScope -ModuleName $Global:DscHelper.ModuleName -ScriptBlock {
        Invoke-Command -ScriptBlock $Global:DscHelper.InitializeScript -NoNewScope
        BeforeAll {

            $secpasswd = ConvertTo-SecureString (New-Guid | Out-String) -AsPlainText -Force
            $Credential = New-Object System.Management.Automation.PSCredential ('tenantadmin@onmicrosoft.com', $secpasswd)

            Mock -ModuleName M365DSCUtil -CommandName Confirm-M365DSCDependencies -MockWith {
            }

            Mock -CommandName New-M365DSCConnection -ModuleName '_Shared' -MockWith {
                return 'Credentials'
            }

            Mock -CommandName Add-M365DSCTelemetryEvent -ModuleName '_Shared' -MockWith {
            }

            Mock -CommandName New-M365DSCLogEntry -ModuleName '_Shared' -MockWith {
            }

            Mock -CommandName Get-PSSession -MockWith {
            }

            Mock -CommandName Remove-PSSession -MockWith {
            }

            Mock -CommandName Start-Sleep -MockWith {
            }

            Mock -CommandName New-MgBetaIdentityConditionalAccessPlan -MockWith {
            }

            Mock -CommandName Update-MgBetaIdentityConditionalAccessPlan -MockWith {
            }

            Mock -CommandName Remove-MgBetaIdentityConditionalAccessPlan -MockWith {
            }

            Mock -CommandName Remove-MgBetaIdentityConditionalAccessPlanRule -MockWith {
            }

            Mock -CommandName Get-M365DSCPrincipalNameById -MockWith {
                switch ($PrincipalId)
                {
                    '11111111-1111-1111-1111-111111111111' { return 'john.smith@contoso.com' }
                    '22222222-2222-2222-2222-222222222222' { return 'Finance Team' }
                }
            }

            Mock -CommandName Get-M365DSCPrincipalByName -MockWith {
                switch ($Name)
                {
                    'john.smith@contoso.com' { return @{ Id = '11111111-1111-1111-1111-111111111111' } }
                    'Finance Team' { return @{ Id = '22222222-2222-2222-2222-222222222222' } }
                }
            }

            Mock -CommandName Get-MgServicePrincipal -MockWith {
                return @{
                    AppId       = '33333333-3333-3333-3333-333333333333'
                    DisplayName = 'Finance App'
                }
            }

            Mock -CommandName Get-MgBetaIdentityConditionalAccessNamedLocation -MockWith {
                return @{
                    id          = '44444444-4444-4444-4444-444444444444'
                    displayName = 'Head Office'
                }
            }

            Mock -CommandName Get-MgBetaPolicyAuthenticationStrengthPolicy -MockWith {
                return @{
                    id          = '00000000-0000-0000-0000-000000000004'
                    displayName = 'Phishing-resistant MFA'
                }
            }

            Mock -CommandName Get-MgBetaIdentityConditionalAccessPlan -MockWith {
                return @{
                    id               = 'FakePlanId'
                    displayName      = 'Privileged access protection'
                    description      = 'Protects administrators'
                    owners           = @()
                    tags             = @('Security')
                    sharedConditions = @{
                        platforms = @{
                            includePlatforms = @('all')
                        }
                    }
                    rules            = @(
                        @{
                            id          = 'FakeRuleId'
                            displayName = 'Require a strong sign-in'
                            state       = 'disabled'
                            conditions  = @{
                                applications        = @{
                                    includeApplications = @('33333333-3333-3333-3333-333333333333')
                                }
                                authenticationFlows = @{
                                    transferMethods = 'deviceCodeFlow,authenticationTransfer'
                                }
                                locations           = @{
                                    excludeLocations = @('44444444-4444-4444-4444-444444444444')
                                }
                                users               = @{
                                    excludeUsers                 = @('11111111-1111-1111-1111-111111111111')
                                    includeGroups                = @('22222222-2222-2222-2222-222222222222')
                                    includeGuestsOrExternalUsers = @{
                                        externalTenants          = @{
                                            '@odata.type'  = '#microsoft.graph.conditionalAccessAllExternalTenants'
                                            membershipKind = 'all'
                                        }
                                        guestOrExternalUserTypes = 'internalGuest'
                                    }
                                }
                            }
                            controls    = @{
                                grantControls = @{
                                    authenticationStrength = @{
                                        id = '00000000-0000-0000-0000-000000000004'
                                    }
                                    operator               = 'OR'
                                }
                            }
                        }
                    )
                }
            }

            Mock -CommandName Write-M365DSCHost -MockWith {
            }

            Mock -CommandName Save-M365DSCPartialExport -MockWith {
            }

            Mock -CommandName Update-M365DSCExportAuthenticationResults -MockWith {
                return @{}
            }

        }

        # Test contexts
        Context -Name 'The instance should exist but it DOES NOT' -Fixture {
            BeforeAll {
                $testParams = @{
                    DisplayName      = 'Privileged access protection'
                    Description      = 'Protects administrators'
                    Tags             = @('Security')
                    SharedConditions = @{
                        Platforms = @{
                            IncludePlatforms = @('all')
                        }
                    }
                    Rules            = @(
                        @{
                            DisplayName = 'Require a strong sign-in'
                            State       = 'disabled'
                            Conditions  = @{
                                Applications        = @{
                                    IncludeApplications = @('Finance App')
                                }
                                AuthenticationFlows = @{
                                    TransferMethods = @('deviceCodeFlow', 'authenticationTransfer')
                                }
                                Locations           = @{
                                    ExcludeLocations = @('Head Office')
                                }
                                Users               = @{
                                    ExcludeUsers                 = @('john.smith@contoso.com')
                                    IncludeGroups                = @('Finance Team')
                                    IncludeGuestsOrExternalUsers = @{
                                        ExternalTenants          = @{
                                            MembershipKind = 'all'
                                        }
                                        GuestOrExternalUserTypes = @('internalGuest')
                                    }
                                }
                            }
                            Controls    = @{
                                GrantControls = @{
                                    AuthenticationStrength = 'Phishing-resistant MFA'
                                    Operator               = 'OR'
                                }
                            }
                        }
                    )
                    Ensure           = 'Present'
                    Credential       = $Credential
                }

                Mock -CommandName Get-MgBetaIdentityConditionalAccessPlan -MockWith {
                    return $null
                }
            }

            It 'Should return Absent from the Get method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Get().ToHashtable().Ensure | Should -Be 'Absent'
                Should -Invoke -CommandName 'Get-MgBetaIdentityConditionalAccessPlan'
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should create the instance with ids from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set()
                Should -Invoke -CommandName 'New-MgBetaIdentityConditionalAccessPlan' -Exactly 1 -ParameterFilter {
                    $conditions = $BodyParameter.rules[0].conditions
                    $conditions.applications.includeApplications[0] -eq '33333333-3333-3333-3333-333333333333' -and
                    $conditions.authenticationFlows.transferMethods -eq 'deviceCodeFlow,authenticationTransfer' -and
                    $conditions.locations.excludeLocations[0] -eq '44444444-4444-4444-4444-444444444444' -and
                    $conditions.users.excludeUsers[0] -eq '11111111-1111-1111-1111-111111111111' -and
                    $conditions.users.includeGroups[0] -eq '22222222-2222-2222-2222-222222222222' -and
                    $conditions.users.includeGuestsOrExternalUsers.externalTenants.'@odata.type' -eq '#microsoft.graph.conditionalAccessAllExternalTenants' -and
                    $BodyParameter.rules[0].controls.grantControls.authenticationStrength.id -eq '00000000-0000-0000-0000-000000000004'
                }
            }

            It 'Should throw from the Set method when a reference does not exist' {
                Mock -CommandName Get-M365DSCPrincipalByName -MockWith {
                    return $null
                }

                { (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set() } | Should -Throw -ExpectedMessage '*Could not resolve the reference*'
                Should -Invoke -CommandName 'New-MgBetaIdentityConditionalAccessPlan' -Exactly 0
            }
        }

        Context -Name 'The instance exists but it SHOULD NOT' -Fixture {
            BeforeAll {
                $testParams = @{
                    DisplayName = 'Privileged access protection'
                    Ensure      = 'Absent'
                    Credential  = $Credential
                }
            }

            It 'Should return Present from the Get method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Get().ToHashtable().Ensure | Should -Be 'Present'
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should remove the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set()
                Should -Invoke -CommandName 'Remove-MgBetaIdentityConditionalAccessPlan' -Exactly 1 -ParameterFilter {
                    $ConditionalAccessPolicyPlanId -eq 'FakePlanId'
                }
            }
        }

        Context -Name 'The instance exists and values are already in the desired state' -Fixture {
            BeforeAll {
                $testParams = @{
                    DisplayName      = 'Privileged access protection'
                    Description      = 'Protects administrators'
                    Tags             = @('Security')
                    SharedConditions = @{
                        Platforms = @{
                            IncludePlatforms = @('all')
                        }
                    }
                    Rules            = @(
                        @{
                            DisplayName = 'Require a strong sign-in'
                            State       = 'disabled'
                            Conditions  = @{
                                Applications        = @{
                                    IncludeApplications = @('Finance App')
                                }
                                AuthenticationFlows = @{
                                    TransferMethods = @('deviceCodeFlow', 'authenticationTransfer')
                                }
                                Locations           = @{
                                    ExcludeLocations = @('Head Office')
                                }
                                Users               = @{
                                    ExcludeUsers                 = @('john.smith@contoso.com')
                                    IncludeGroups                = @('Finance Team')
                                    IncludeGuestsOrExternalUsers = @{
                                        ExternalTenants          = @{
                                            MembershipKind = 'all'
                                        }
                                        GuestOrExternalUserTypes = @('internalGuest')
                                    }
                                }
                            }
                            Controls    = @{
                                GrantControls = @{
                                    AuthenticationStrength = 'Phishing-resistant MFA'
                                    Operator               = 'OR'
                                }
                            }
                        }
                    )
                    Ensure           = 'Present'
                    Credential       = $Credential
                }
            }

            It 'Should return names from the Get method' {
                $result = (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Get().ToHashtable()
                $result.Ensure | Should -Be 'Present'
                $result.Rules[0].Conditions.Applications.IncludeApplications | Should -Be 'Finance App'
                $result.Rules[0].Conditions.Locations.ExcludeLocations | Should -Be 'Head Office'
                $result.Rules[0].Conditions.Users.ExcludeUsers | Should -Be 'john.smith@contoso.com'
                $result.Rules[0].Controls.GrantControls.AuthenticationStrength | Should -Be 'Phishing-resistant MFA'
            }

            It 'Should return true from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Test() | Should -Be $true
            }

            It 'Should return true from the Test method when the configuration contains an id' {
                $testParams.Rules[0].Conditions.Users.IncludeGroups = @('22222222-2222-2222-2222-222222222222')
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Test() | Should -Be $true
            }
        }

        Context -Name 'The instance exists and values are NOT in the desired state' -Fixture {
            BeforeAll {
                $testParams = @{
                    DisplayName      = 'Privileged access protection'
                    Description      = 'Protects administrators'
                    Tags             = @('Security')
                    SharedConditions = @{
                        Platforms = @{
                            IncludePlatforms = @('all')
                        }
                    }
                    Rules            = @(
                        @{
                            DisplayName = 'Require a strong sign-in'
                            State       = 'enabledForReportingButNotEnforced' # Updated property
                            Conditions  = @{
                                Applications        = @{
                                    IncludeApplications = @('Finance App')
                                }
                                AuthenticationFlows = @{
                                    TransferMethods = @('deviceCodeFlow', 'authenticationTransfer')
                                }
                                Locations           = @{
                                    ExcludeLocations = @('Head Office')
                                }
                                Users               = @{
                                    ExcludeUsers                 = @('john.smith@contoso.com')
                                    IncludeGroups                = @('Finance Team')
                                    IncludeGuestsOrExternalUsers = @{
                                        ExternalTenants          = @{
                                            MembershipKind = 'all'
                                        }
                                        GuestOrExternalUserTypes = @('internalGuest')
                                    }
                                }
                            }
                            Controls    = @{
                                GrantControls = @{
                                    AuthenticationStrength = 'Phishing-resistant MFA'
                                    Operator               = 'OR'
                                }
                            }
                        }
                    )
                    Ensure           = 'Present'
                    Credential       = $Credential
                }
            }

            It 'Should return false from the Test method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Test() | Should -Be $false
            }

            It 'Should update the instance from the Set method' {
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set()
                Should -Invoke -CommandName 'Update-MgBetaIdentityConditionalAccessPlan' -Exactly 1 -ParameterFilter {
                    $BodyParameter.rules[0].id -eq 'FakeRuleId' -and $BodyParameter.rules[0].state -eq 'enabledForReportingButNotEnforced'
                }
                Should -Invoke -CommandName 'Remove-MgBetaIdentityConditionalAccessPlanRule' -Exactly 0
            }

            It 'Should keep the conditions that are not part of the configuration from the Set method' {
                $testParams.Rules[0].Conditions = @{
                    Users = @{
                        IncludeGroups = @('Finance Team')
                    }
                }
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set()
                Should -Invoke -CommandName 'Update-MgBetaIdentityConditionalAccessPlan' -Exactly 1 -ParameterFilter {
                    $conditions = $BodyParameter.rules[0].conditions
                    $conditions.users.excludeUsers[0] -eq '11111111-1111-1111-1111-111111111111' -and
                    $conditions.applications.includeApplications[0] -eq '33333333-3333-3333-3333-333333333333'
                }
            }

            It 'Should keep the rules when the configuration does not contain any' {
                $params = $testParams.Clone()
                $params.Remove('Rules')
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $params).Set()
                Should -Invoke -CommandName 'Remove-MgBetaIdentityConditionalAccessPlanRule' -Exactly 0
            }

            It 'Should throw when several plans have the same name' {
                Mock -CommandName Get-MgBetaIdentityConditionalAccessPlan -MockWith {
                    return @(@{ id = 'FakePlanId' }, @{ id = 'OtherPlanId' })
                }

                { (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set() } | Should -Throw -ExpectedMessage '*Specify the Id of the plan*'
            }

            It 'Should remove a rule that is not part of the configuration' {
                $testParams.Rules[0].DisplayName = 'Require a compliant device'
                (New-M365DSCResourceInstance -ResourceName 'AADConditionalAccessPolicyPlan' -Property $testParams).Set()
                Should -Invoke -CommandName 'Remove-MgBetaIdentityConditionalAccessPlanRule' -Exactly 1 -ParameterFilter {
                    $ConditionalAccessPolicyPlanId -eq 'FakePlanId' -and $ConditionalAccessPolicyRuleId -eq 'FakeRuleId'
                }
                Should -Invoke -CommandName 'Start-Sleep' -Exactly 1 -ParameterFilter { $Seconds -eq 20 }
            }
        }

        Context -Name 'ReverseDSC Tests' -Fixture {
            BeforeAll {
                $Global:CurrentModeIsExport = $true
                $Global:PartialExportFileName = "$(New-Guid).partial.ps1"
                $testParams = @{
                    Credential = $Credential
                }
            }

            It 'Should reverse engineer resource from the Export method' {
                $result = Invoke-M365DSCResourceMethod -ResourceName 'AADConditionalAccessPolicyPlan' -MethodName 'Export' -Parameters $testParams
                $result | Should -Match 'Finance App'
                Should -Invoke -CommandName 'Get-MgBetaIdentityConditionalAccessPlan'
            }
        }
    }
}

Invoke-Command -ScriptBlock $Global:DscHelper.CleanupScript -NoNewScope
