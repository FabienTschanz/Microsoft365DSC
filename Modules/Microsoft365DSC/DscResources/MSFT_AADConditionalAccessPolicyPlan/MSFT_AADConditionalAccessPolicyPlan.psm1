using module ..\_Base\M365DSCResourceBase.psm1

[DscResource()]
class AADConditionalAccessPolicyPlan : M365DSCResourceBase
{
    [DscProperty(Key)]
    [System.ComponentModel.Description('The administrator-defined display name for the plan.')]
    [System.String] $DisplayName

    [DscProperty()]
    [System.ComponentModel.Description('The unique identifier for the plan. Read-only.')]
    [System.String] $Id

    [DscProperty()]
    [System.ComponentModel.Description('A free-text description of the plan''s purpose and scope.')]
    [System.String] $Description

    [DscProperty()]
    [System.ComponentModel.Description('The names of users and groups recorded as metadata owners of the plan. Does not grant any role or permission to the plan.')]
    [System.String[]] $Owners

    [DscProperty()]
    [System.ComponentModel.Description('The unordered collection of rules contained in the plan. Each rule defines scenario-specific conditions and enforcement controls.')]
    [MSFT_MicrosoftGraphConditionalAccessPolicyRule[]] $Rules

    [DscProperty()]
    [System.ComponentModel.Description('The conditions that apply to every rule in the plan. During evaluation, these conditions are combined with each rule''s conditions property. Rules can add conditions but can''t remove plan-level conditions.')]
    [MSFT_MicrosoftGraphConditionalAccessConditionSet] $SharedConditions

    [DscProperty()]
    [System.ComponentModel.Description('The administrator-defined tags used to categorize and organize the plan.')]
    [System.String[]] $Tags

    [DscProperty()]
    [System.ComponentModel.Description('Specify if the plan should exist.')]
    [ValidateSet('Present', 'Absent')]
    [System.String] $Ensure

    [DscProperty()]
    [System.ComponentModel.Description('Credentials of the account to authenticate with.')]
    [System.Management.Automation.PSCredential] $Credential

    [DscProperty()]
    [System.ComponentModel.Description('Id of the Entra ID application to authenticate with.')]
    [System.String] $ApplicationId

    [DscProperty()]
    [System.ComponentModel.Description('Name of the Entra ID tenant used for authentication. Format contoso.onmicrosoft.com')]
    [System.String] $TenantId

    [DscProperty()]
    [System.ComponentModel.Description('Secret of the Entra ID application to authenticate with.')]
    [System.Management.Automation.PSCredential] $ApplicationSecret

    [DscProperty()]
    [System.ComponentModel.Description('Thumbprint of the Entra ID application''s authentication certificate to use for authentication.')]
    [System.String] $CertificateThumbprint

    [DscProperty()]
    [System.ComponentModel.Description('Username can be made up to anything but password will be used for CertificatePassword')]
    [System.Management.Automation.PSCredential] $CertificatePassword

    [DscProperty()]
    [System.ComponentModel.Description('Path to certificate used in service principal usually a PFX file.')]
    [System.String] $CertificatePath

    [DscProperty()]
    [System.ComponentModel.Description('Managed ID being used for authentication.')]
    [System.Nullable[System.Boolean]] $ManagedIdentity

    [DscProperty()]
    [System.ComponentModel.Description('Access token used for authentication.')]
    [System.String[]] $AccessTokens

    [System.String] $Filter

    [AADConditionalAccessPolicyPlan] Get()
    {
        if ($this.RequiresPowerShellCore())
        {
            $remote = [AADConditionalAccessPolicyPlan]::new()
            $remote.FromHashtable($this.InvokeInPowerShellCore('Get'))
            return $remote
        }

        Write-Verbose -Message "Getting configuration of the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

        try
        {
            if (-not $this.ExportedInstance -or $this.ExportedInstance.Id -ne $this.Id)
            {
                $null = $this.Connect('MicrosoftGraph')

                Confirm-M365DSCDependencies

                $this.AddTelemetry('Get')

                $nullResult = $this.GetBoundParameters()
                $nullResult.Ensure = 'Absent'

                $getValue = $null
                if (-not [System.String]::IsNullOrEmpty($this.Id))
                {
                    $planId = $this.Id
                    $headers = $this.GetRequestHeaders()
                    $getValue = Invoke-M365DSCCommand -ScriptBlock {
                        Get-MgBetaIdentityConditionalAccessPlan -ConditionalAccessPolicyPlanId $planId -Headers $headers -ErrorAction Stop
                    } -SuppressNotFoundError
                }

                if ($null -eq $getValue)
                {
                    $plans = @(Get-MgBetaIdentityConditionalAccessPlan `
                            -Filter "displayName eq '$($this.DisplayName -replace "'", "''")'" `
                            -Headers $this.GetRequestHeaders() `
                            -ErrorAction Stop)
                    if ($plans.Count -gt 1)
                    {
                        throw "Multiple Conditional Access policy plans with display name {$($this.DisplayName)} were found. Specify the Id of the plan."
                    }

                    $getValue = $plans[0]
                }

                if ($null -eq $getValue)
                {
                    Write-Verbose -Message "Could not find the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"
                    return $this.AsResult($nullResult)
                }

                $this.ResourceCache['CurrentRules'] = $getValue.rules
            }
            else
            {
                $getValue = $this.ExportedInstance
            }

            Write-Verbose -Message "Found the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

            $result = @{
                DisplayName      = $getValue.displayName
                Id               = $getValue.id
                Description      = $getValue.description
                Owners           = $getValue.owners
                Rules            = $this.GetComplexValue($getValue, 'Rules')
                SharedConditions = $this.GetComplexValue($getValue, 'SharedConditions')
                Tags             = $getValue.tags
                Ensure           = 'Present'
            }
            $this.ConvertReferences($result, 'Name')

            return $this.AsResult($result)
        }
        catch
        {
            $this.LogError($_, 'Error retrieving data:')

            throw
        }
    }

    [void] Set()
    {
        if ($this.RequiresPowerShellCore())
        {
            $null = $this.InvokeInPowerShellCore('Set')
            return
        }

        Write-Verbose -Message "Setting configuration of the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

        Confirm-M365DSCDependencies

        $this.AddTelemetry('Set')

        try
        {
            $null = $this.Connect('MicrosoftGraph')

            $currentInstance = $this.Get().ToHashtable()

            $boundParameters = Remove-M365DSCAuthenticationParameter -BoundParameters $this.GetBoundParameters()

            $boundParameters = Rename-M365DSCCimInstanceParameter -Properties $boundParameters
            $boundParameters.Remove('Id') | Out-Null

            if ($this.Ensure -eq 'Present')
            {
                $duplicateNames = $this.Rules.DisplayName | Group-Object | Where-Object -Property Count -GT 1
                if ($null -ne $duplicateNames)
                {
                    throw "The rule names {$($duplicateNames.Name -join ', ')} are used more than once in the Conditional Access policy plan {$($this.DisplayName)}."
                }

                $this.ConvertReferences($boundParameters, 'Id')
            }

            if ($this.Ensure -eq 'Present' -and $currentInstance.Ensure -eq 'Absent')
            {
                Write-Verbose -Message "Creating the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

                New-MgBetaIdentityConditionalAccessPlan -BodyParameter $boundParameters | Out-Null
            }
            elseif ($this.Ensure -eq 'Present' -and $currentInstance.Ensure -eq 'Present')
            {
                Write-Verbose -Message "Updating the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

                foreach ($rule in $boundParameters.rules)
                {
                    $currentRule = $this.ResourceCache['CurrentRules'] | Where-Object -Property displayName -EQ $rule.displayName | Select-Object -First 1
                    if ($null -ne $currentRule)
                    {
                        $rule.id = $currentRule.id
                        [AADConditionalAccessPolicyPlan]::AddCurrentValues($rule.conditions, $currentRule.conditions, 1)
                        [AADConditionalAccessPolicyPlan]::AddCurrentValues($rule.controls, $currentRule.controls, 0)
                        if ($null -ne $rule.controls.grantControls.authenticationStrength)
                        {
                            $rule.controls.grantControls.authenticationStrength = @{
                                id = $rule.controls.grantControls.authenticationStrength.id
                            }
                        }
                    }
                }

                Update-MgBetaIdentityConditionalAccessPlan -ConditionalAccessPolicyPlanId $currentInstance.Id -BodyParameter $boundParameters | Out-Null

                # An update keeps the rules that are not part of the request. The service loses a change that follows another one too quickly.
                if ($boundParameters.ContainsKey('Rules'))
                {
                    $removedRules = @($this.ResourceCache['CurrentRules'] | Where-Object -FilterScript { $null -ne $_ -and $_.id -notin $boundParameters.rules.id })
                    foreach ($removedRule in $removedRules)
                    {
                        Write-Verbose -Message "Removing the rule {$($removedRule.displayName)} of the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

                        Start-Sleep -Seconds 20
                        Remove-MgBetaIdentityConditionalAccessPlanRule -ConditionalAccessPolicyPlanId $currentInstance.Id -ConditionalAccessPolicyRuleId $removedRule.id | Out-Null
                    }
                }
            }
            elseif ($this.Ensure -eq 'Absent' -and $currentInstance.Ensure -eq 'Present')
            {
                Write-Verbose -Message "Removing the Entra ID Conditional Access Policy Plan with DisplayName {$($this.DisplayName)}"

                Remove-MgBetaIdentityConditionalAccessPlan -ConditionalAccessPolicyPlanId $currentInstance.Id | Out-Null
            }
        }
        catch
        {
            $this.LogError($_, 'Error updating data:')

            throw
        }
    }

    [bool] Test()
    {
        return ([M365DSCResourceBase] $this).Test()
    }

    hidden [System.String] GetWorkload()
    {
        return 'MicrosoftGraph'
    }

    hidden [System.Object[]] GetExportInstances()
    {
        return Get-MgBetaIdentityConditionalAccessPlan -All -Filter $this.Filter -Headers $this.GetRequestHeaders() -ErrorAction Stop
    }

    # Without this header the service returns newer values, such as strictLocation, as unknownFutureValue.
    hidden [System.Collections.Hashtable] GetRequestHeaders()
    {
        return @{
            Prefer = 'include-unknown-enum-members'
        }
    }

    # The service replaces the conditions and the controls of a rule as a whole.
    hidden static [void] AddCurrentValues([System.Collections.IDictionary] $Object, [System.Collections.IDictionary] $CurrentObject, [System.Int32] $Depth)
    {
        if ($null -eq $Object -or $null -eq $CurrentObject)
        {
            return
        }

        foreach ($key in @($CurrentObject.Keys))
        {
            if (-not $Object.Contains($key))
            {
                $Object[$key] = $CurrentObject[$key]
            }
            elseif ($Depth -gt 0 -and $Object[$key] -is [System.Collections.IDictionary])
            {
                [AADConditionalAccessPolicyPlan]::AddCurrentValues($Object[$key], $CurrentObject[$key], $Depth - 1)
            }
        }
    }

    hidden [void] ConvertReferences([System.Collections.IDictionary] $Object, [System.String] $Target)
    {
        $referenceTypes = @{
            ExcludeApplications                         = 'Application'
            ExcludeGroups                               = 'Group'
            ExcludeLocations                            = 'Location'
            ExcludeRoles                                = 'Role'
            ExcludeServicePrincipals                    = 'ServicePrincipal'
            ExcludeUsers                                = 'User'
            IncludeApplications                         = 'Application'
            IncludeAuthenticationContextClassReferences = 'AuthenticationContext'
            IncludeGroups                               = 'Group'
            IncludeLocations                            = 'Location'
            IncludeRoles                                = 'Role'
            IncludeServicePrincipals                    = 'ServicePrincipal'
            IncludeUsers                                = 'User'
            Owners                                      = 'Owner'
            TermsOfUse                                  = 'TermsOfUse'
        }

        foreach ($key in @($Object.Keys))
        {
            $value = $Object[$key]
            if ($null -eq $value)
            {
                continue
            }

            if ($key -eq 'AuthenticationStrength' -and $Target -eq 'Name')
            {
                $Object[$key] = $this.GetReferenceName('AuthenticationStrength', $value.id)
            }
            elseif ($key -eq 'AuthenticationStrength')
            {
                $Object[$key] = @{
                    id = $this.GetReferenceId('AuthenticationStrength', $value)
                }
            }
            elseif ($key -in @('GuestOrExternalUserTypes', 'InsiderRiskLevels', 'TransferMethods') -and $Target -eq 'Name')
            {
                $Object[$key] = $value.Split(',')
            }
            elseif ($key -in @('GuestOrExternalUserTypes', 'InsiderRiskLevels', 'TransferMethods'))
            {
                $Object[$key] = $null
                if ($value.Count -gt 0)
                {
                    $Object[$key] = $value -join ','
                }
            }
            elseif ($referenceTypes.ContainsKey($key))
            {
                $references = @()
                foreach ($reference in $value)
                {
                    if ($Target -eq 'Name')
                    {
                        $references += $this.GetReferenceName($referenceTypes[$key], $reference)
                    }
                    else
                    {
                        $references += $this.GetReferenceId($referenceTypes[$key], $reference)
                    }
                }
                $Object[$key] = $references
            }
            else
            {
                $nestedObjects = @($value | Where-Object -FilterScript { $_ -is [System.Collections.IDictionary] })
                foreach ($nestedObject in $nestedObjects)
                {
                    $this.ConvertReferences($nestedObject, $Target)
                }
            }
        }

        if ($Target -eq 'Id' -and $Object['membershipKind'] -eq 'all')
        {
            $Object['@odata.type'] = '#microsoft.graph.conditionalAccessAllExternalTenants'
        }
        elseif ($Target -eq 'Id' -and $Object['membershipKind'] -eq 'enumerated')
        {
            $Object['@odata.type'] = '#microsoft.graph.conditionalAccessEnumeratedExternalTenants'
        }
    }

    # An id that is declared in the configuration stays as it is.
    hidden [System.String] GetReferenceName([System.String] $Type, [System.String] $Reference)
    {
        $declaredValues = ConvertTo-Json -InputObject @($this.Owners, $this.SharedConditions, $this.Rules) -Depth 10
        if ($declaredValues.Contains("`"$Reference`"", [System.StringComparison]::OrdinalIgnoreCase))
        {
            return $Reference
        }

        $name = $null
        if ($Type -notin @('Application', 'Group', 'Owner', 'ServicePrincipal', 'User'))
        {
            $name = $this.GetReferenceTable($Type)[$Reference]
        }
        elseif ([System.Guid]::TryParse($Reference, [ref][System.Guid]::Empty))
        {
            switch ($Type)
            {
                'Application'
                {
                    $name = (Get-MgServicePrincipal -Filter "appId eq '$Reference'" -ErrorAction Stop).DisplayName
                }
                'Owner'
                {
                    $name = Get-M365DSCPrincipalNameById -PrincipalId $Reference -Type @('User', 'Group')
                }
                default
                {
                    $name = Get-M365DSCPrincipalNameById -PrincipalId $Reference -Type $Type
                }
            }
        }

        if ([System.String]::IsNullOrEmpty($name) -or $name -in $this.GetReservedReferences())
        {
            return $Reference
        }

        return $name
    }

    hidden [System.String[]] GetReservedReferences()
    {
        return @('All', 'AllAgentIdResources', 'AllTrusted', 'GuestsOrExternalUsers', 'MicrosoftAdminPortals', 'None', 'Office365', 'ServicePrincipalsInMyTenant')
    }

    hidden [System.String] GetReferenceId([System.String] $Type, [System.String] $Reference)
    {
        if ($Reference -in $this.GetReservedReferences() -or [System.Guid]::TryParse($Reference, [ref][System.Guid]::Empty))
        {
            return $Reference
        }

        $ids = @()
        switch ($Type)
        {
            'Application'
            {
                $ids = @((Get-MgServicePrincipal -Filter "displayName eq '$($Reference -replace "'", "''")'" -ErrorAction Stop).AppId)
            }
            'Owner'
            {
                $ids = @((Get-M365DSCPrincipalByName -Name $Reference -Type @('User', 'Group')).Id)
            }
            { $_ -in @('Group', 'ServicePrincipal', 'User') }
            {
                $ids = @((Get-M365DSCPrincipalByName -Name $Reference -Type $Type).Id)
            }
            default
            {
                $names = $this.GetReferenceTable($Type)
                $ids = @($names.Keys | Where-Object -FilterScript { $_ -eq $Reference -or $names[$_] -eq $Reference })
            }
        }

        if ($ids.Count -ne 1 -or [System.String]::IsNullOrEmpty($ids[0]))
        {
            throw "Could not resolve the reference {$Reference} of type {$Type} in the Conditional Access policy plan {$($this.DisplayName)}."
        }

        return $ids[0]
    }

    hidden [System.Collections.Hashtable] GetReferenceTable([System.String] $Type)
    {
        if (-not $this.ResourceCache.ContainsKey($Type))
        {
            $names = @{}
            $items = @()
            switch ($Type)
            {
                'AuthenticationContext'
                {
                    $items = Get-MgBetaIdentityConditionalAccessAuthenticationContextClassReference -ErrorAction Stop
                }
                'AuthenticationStrength'
                {
                    $items = Get-MgBetaPolicyAuthenticationStrengthPolicy -ErrorAction Stop
                }
                'Location'
                {
                    $names['00000000-0000-0000-0000-000000000000'] = 'Multifactor authentication trusted IPs'
                    $items = Get-MgBetaIdentityConditionalAccessNamedLocation -All -ErrorAction Stop
                }
                'Role'
                {
                    $items = Get-MgDirectoryRoleTemplate -All -ErrorAction Stop
                }
                'TermsOfUse'
                {
                    $items = Get-MgBetaAgreement -All -ErrorAction Stop
                }
            }

            foreach ($item in $items)
            {
                $names[$item.id] = $item.displayName
            }
            $this.ResourceCache[$Type] = $names
        }

        return $this.ResourceCache[$Type]
    }
}

class MSFT_MicrosoftGraphConditionalAccessFilter
{
    [DscProperty()]
    [System.ComponentModel.Description('Mode to use for the filter. Possible values are include or exclude.')]
    [ValidateSet('include', 'exclude')]
    [System.String] $Mode

    [DscProperty()]
    [System.ComponentModel.Description('Rule syntax is similar to that used for membership rules for groups in Microsoft Entra ID.')]
    [System.String] $Rule
}

class MSFT_MicrosoftGraphConditionalAccessApplications
{
    [DscProperty()]
    [System.ComponentModel.Description('Can be one of the following:  The list of application names explicitly excluded from the policy. Office365 - For the list of apps included in Office365, see Apps included in Conditional Access Office 365 app suite  MicrosoftAdminPortals - For more information, see Conditional Access Target resources: Microsoft Admin Portals')]
    [System.String[]] $ExcludeApplications

    [DscProperty()]
    [System.ComponentModel.Description('Can be one of the following:  The list of application names the policy applies to, unless explicitly excluded (in excludeApplications)  All  Office365 - For the list of apps included in Office365, see Apps included in Conditional Access Office 365 app suite  MicrosoftAdminPortals - For more information, see Conditional Access Target resources: Microsoft Admin Portals')]
    [System.String[]] $IncludeApplications

    [DscProperty()]
    [System.ComponentModel.Description('Names of the authentication context class references to include.')]
    [System.String[]] $IncludeAuthenticationContextClassReferences

    [DscProperty()]
    [System.ComponentModel.Description('User actions to include. Supported values are urn:user:registersecurityinfo and urn:user:registerdevice')]
    [System.String[]] $IncludeUserActions
}

class MSFT_MicrosoftGraphConditionalAccessAuthenticationFlows
{
    [DscProperty()]
    [System.ComponentModel.Description('Represents the transfer methods in scope for the policy. The possible values are: none, deviceCodeFlow, authenticationTransfer.')]
    [ValidateSet('none', 'deviceCodeFlow', 'authenticationTransfer')]
    [System.String[]] $TransferMethods
}

class MSFT_MicrosoftGraphConditionalAccessClientApplications
{
    [DscProperty()]
    [System.ComponentModel.Description('Service principal names excluded from the policy scope.')]
    [System.String[]] $ExcludeServicePrincipals

    [DscProperty()]
    [System.ComponentModel.Description('Service principal names included in the policy scope or ServicePrincipalsInMyTenant.')]
    [System.String[]] $IncludeServicePrincipals
}

class MSFT_MicrosoftGraphConditionalAccessDevices
{
    [DscProperty()]
    [System.ComponentModel.Description('Filter that defines the dynamic-device-syntax rule to include/exclude devices. A filter can use device properties (such as extension attributes) to include/exclude them.')]
    [MSFT_MicrosoftGraphConditionalAccessFilter] $DeviceFilter
}

class MSFT_MicrosoftGraphConditionalAccessLocations
{
    [DscProperty()]
    [System.ComponentModel.Description('Location names excluded from scope of policy.')]
    [System.String[]] $ExcludeLocations

    [DscProperty()]
    [System.ComponentModel.Description('Location names in scope of policy unless explicitly excluded, All, or AllTrusted.')]
    [System.String[]] $IncludeLocations
}

class MSFT_MicrosoftGraphConditionalAccessPlatforms
{
    [DscProperty()]
    [System.ComponentModel.Description('The possible values are: android, iOS, windows, windowsPhone, macOS, all, linux.')]
    [ValidateSet('android', 'iOS', 'windows', 'windowsPhone', 'macOS', 'all', 'linux')]
    [System.String[]] $ExcludePlatforms

    [DscProperty()]
    [System.ComponentModel.Description('The possible values are: android, iOS, windows, windowsPhone, macOS, all, linux.')]
    [ValidateSet('android', 'iOS', 'windows', 'windowsPhone', 'macOS', 'all', 'linux')]
    [System.String[]] $IncludePlatforms
}

class MSFT_MicrosoftGraphConditionalAccessExternalTenants
{
    [DscProperty()]
    [System.ComponentModel.Description('A collection of tenant IDs that define the scope of a policy targeting conditional access for guests and external users.')]
    [System.String[]] $Members

    [DscProperty()]
    [System.ComponentModel.Description('The membership kind. The possible values are: all, enumerated.')]
    [ValidateSet('all', 'enumerated')]
    [System.String] $MembershipKind
}

class MSFT_MicrosoftGraphConditionalAccessGuestsOrExternalUsers
{
    [DscProperty()]
    [System.ComponentModel.Description('The tenant IDs of the selected types of external users. Either all B2B tenant or a collection of tenant IDs. External tenants can be specified only when the property guestOrExternalUserTypes isn''t null or an empty String.')]
    [MSFT_MicrosoftGraphConditionalAccessExternalTenants] $ExternalTenants

    [DscProperty()]
    [System.ComponentModel.Description('Indicates internal guests or external user types, and is a multi-valued property. The possible values are: none, internalGuest, b2bCollaborationGuest, b2bCollaborationMember, b2bDirectConnectUser,  otherExternalUser, serviceProvider.')]
    [ValidateSet('none', 'internalGuest', 'b2bCollaborationGuest', 'b2bCollaborationMember', 'b2bDirectConnectUser', 'otherExternalUser', 'serviceProvider')]
    [System.String[]] $GuestOrExternalUserTypes
}

class MSFT_MicrosoftGraphConditionalAccessUsers
{
    [DscProperty()]
    [System.ComponentModel.Description('Group names excluded from scope of policy.')]
    [System.String[]] $ExcludeGroups

    [DscProperty()]
    [System.ComponentModel.Description('Internal guests or external users excluded from the policy scope. Optionally populated.')]
    [MSFT_MicrosoftGraphConditionalAccessGuestsOrExternalUsers] $ExcludeGuestsOrExternalUsers

    [DscProperty()]
    [System.ComponentModel.Description('Role names excluded from scope of policy.')]
    [System.String[]] $ExcludeRoles

    [DscProperty()]
    [System.ComponentModel.Description('User principal names excluded from scope of policy and/or GuestsOrExternalUsers.')]
    [System.String[]] $ExcludeUsers

    [DscProperty()]
    [System.ComponentModel.Description('Group names in scope of policy unless explicitly excluded.')]
    [System.String[]] $IncludeGroups

    [DscProperty()]
    [System.ComponentModel.Description('Internal guests or external users included in the policy scope. Optionally populated.')]
    [MSFT_MicrosoftGraphConditionalAccessGuestsOrExternalUsers] $IncludeGuestsOrExternalUsers

    [DscProperty()]
    [System.ComponentModel.Description('Role names in scope of policy unless explicitly excluded.')]
    [System.String[]] $IncludeRoles

    [DscProperty()]
    [System.ComponentModel.Description('User principal names in scope of policy unless explicitly excluded, None, All, or GuestsOrExternalUsers.')]
    [System.String[]] $IncludeUsers
}

class MSFT_MicrosoftGraphConditionalAccessConditionSet
{
    [DscProperty()]
    [System.ComponentModel.Description('Applications and user actions included in and excluded from the policy.')]
    [MSFT_MicrosoftGraphConditionalAccessApplications] $Applications

    [DscProperty()]
    [System.ComponentModel.Description('Authentication flows included in the policy scope.')]
    [MSFT_MicrosoftGraphConditionalAccessAuthenticationFlows] $AuthenticationFlows

    [DscProperty()]
    [System.ComponentModel.Description('Client applications (service principals and workload identities) included in and excluded from the policy. Either users or clientApplications is required.')]
    [MSFT_MicrosoftGraphConditionalAccessClientApplications] $ClientApplications

    [DscProperty()]
    [System.ComponentModel.Description('Client application types included in the policy. The possible values are: browser, mobileAppsAndDesktopClients, exchangeActiveSync, easSupported, other. An empty list includes all types.  The easUnsupported enumeration member is deprecated in favor of exchangeActiveSync, which includes EAS supported and unsupported platforms.')]
    [ValidateSet('browser', 'mobileAppsAndDesktopClients', 'exchangeActiveSync', 'easSupported', 'easUnsupported', 'other')]
    [System.String[]] $ClientAppTypes

    [DscProperty()]
    [System.ComponentModel.Description('Devices in the policy.')]
    [MSFT_MicrosoftGraphConditionalAccessDevices] $Devices

    [DscProperty()]
    [System.ComponentModel.Description('Insider risk levels included in the policy. The possible values are: minor, moderate, elevated.')]
    [ValidateSet('minor', 'moderate', 'elevated')]
    [System.String[]] $InsiderRiskLevels

    [DscProperty()]
    [System.ComponentModel.Description('Locations included in and excluded from the policy.')]
    [MSFT_MicrosoftGraphConditionalAccessLocations] $Locations

    [DscProperty()]
    [System.ComponentModel.Description('Platforms included in and excluded from the policy.')]
    [MSFT_MicrosoftGraphConditionalAccessPlatforms] $Platforms

    [DscProperty()]
    [System.ComponentModel.Description('Service principal risk levels included in the policy. The possible values are: low, medium, high, none.')]
    [ValidateSet('low', 'medium', 'high', 'hidden', 'none', 'notEvaluated')]
    [System.String[]] $ServicePrincipalRiskLevels

    [DscProperty()]
    [System.ComponentModel.Description('Sign-in risk levels included in the policy. The possible values are: low, medium, high, hidden, none.')]
    [ValidateSet('low', 'medium', 'high', 'hidden', 'none', 'notEvaluated')]
    [System.String[]] $SignInRiskLevels

    [DscProperty()]
    [System.ComponentModel.Description('User risk levels included in the policy. The possible values are: low, medium, high, hidden, none.')]
    [ValidateSet('low', 'medium', 'high', 'hidden', 'none', 'notEvaluated')]
    [System.String[]] $UserRiskLevels

    [DscProperty()]
    [System.ComponentModel.Description('Users, groups, and roles included in and excluded from the policy. Either users or clientApplications is required.')]
    [MSFT_MicrosoftGraphConditionalAccessUsers] $Users
}

class MSFT_MicrosoftGraphConditionalAccessGrantControls
{
    [DscProperty()]
    [System.ComponentModel.Description('The name of the authentication strength required by the conditional access policy. Optional.')]
    [System.String] $AuthenticationStrength

    [DscProperty()]
    [System.ComponentModel.Description('List of values of built-in controls required by the policy. Possible values: block, mfa, compliantDevice, domainJoinedDevice, approvedApplication, compliantApplication, passwordChange, riskRemediation, verifiedID.')]
    [ValidateSet('block', 'mfa', 'compliantDevice', 'domainJoinedDevice', 'approvedApplication', 'compliantApplication', 'passwordChange', 'riskRemediation', 'verifiedID')]
    [System.String[]] $BuiltInControls

    [DscProperty()]
    [System.ComponentModel.Description('Defines the relationship of the grant controls. Possible values: AND, OR. The service stores OR for a rule with a single control.')]
    [ValidateSet('AND', 'OR')]
    [System.String] $Operator

    [DscProperty()]
    [System.ComponentModel.Description('List of terms of use names required by the policy.')]
    [System.String[]] $TermsOfUse
}

class MSFT_MicrosoftGraphApplicationEnforcedRestrictionsSessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('Specifies whether the session control is enabled.')]
    [System.Nullable[System.Boolean]] $IsEnabled
}

class MSFT_MicrosoftGraphCloudAppSecuritySessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('The possible values are: mcasConfigured, monitorOnly, blockDownloads.')]
    [ValidateSet('mcasConfigured', 'monitorOnly', 'blockDownloads')]
    [System.String] $CloudAppSecurityType

    [DscProperty()]
    [System.ComponentModel.Description('Specifies whether the session control is enabled.')]
    [System.Nullable[System.Boolean]] $IsEnabled
}

class MSFT_MicrosoftGraphContinuousAccessEvaluationSessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('Specifies continuous access evaluation settings. The possible values are: strictEnforcement, disabled, strictLocation.')]
    [ValidateSet('strictEnforcement', 'disabled', 'strictLocation')]
    [System.String] $Mode
}

class MSFT_MicrosoftGraphPersistentBrowserSessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('Specifies whether the session control is enabled.')]
    [System.Nullable[System.Boolean]] $IsEnabled

    [DscProperty()]
    [System.ComponentModel.Description('The possible values are: always, never.')]
    [ValidateSet('always', 'never')]
    [System.String] $Mode
}

class MSFT_MicrosoftGraphSecureSignInSessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('Specifies whether the session control is enabled.')]
    [System.Nullable[System.Boolean]] $IsEnabled
}

class MSFT_MicrosoftGraphSignInFrequencySessionControl
{
    [DscProperty()]
    [System.ComponentModel.Description('The possible values are primaryAndSecondaryAuthentication, secondaryAuthentication. This property isn''t required when using frequencyInterval with the value of timeBased.')]
    [ValidateSet('primaryAndSecondaryAuthentication', 'secondaryAuthentication')]
    [System.String] $AuthenticationType

    [DscProperty()]
    [System.ComponentModel.Description('The possible values are timeBased, everyTime. Sign-in frequency of everyTime is available for risky users, risky sign-ins, Intune device enrollment, any application, authentication context, and user actions.')]
    [ValidateSet('timeBased', 'everyTime')]
    [System.String] $FrequencyInterval

    [DscProperty()]
    [System.ComponentModel.Description('Specifies whether the session control is enabled.')]
    [System.Nullable[System.Boolean]] $IsEnabled

    [DscProperty()]
    [System.ComponentModel.Description('The possible values are: days, hours, or null if frequencyInterval is everyTime .')]
    [ValidateSet('days', 'hours')]
    [System.String] $Type

    [DscProperty()]
    [System.ComponentModel.Description('The number of days or hours.')]
    [System.Nullable[System.Int32]] $Value
}

class MSFT_MicrosoftGraphConditionalAccessSessionControls
{
    [DscProperty()]
    [System.ComponentModel.Description('Session control to enforce application restrictions. Only Exchange Online and Sharepoint Online support this session control.')]
    [MSFT_MicrosoftGraphApplicationEnforcedRestrictionsSessionControl] $ApplicationEnforcedRestrictions

    [DscProperty()]
    [System.ComponentModel.Description('Session control to apply cloud app security.')]
    [MSFT_MicrosoftGraphCloudAppSecuritySessionControl] $CloudAppSecurity

    [DscProperty()]
    [System.ComponentModel.Description('Session control for continuous access evaluation settings.')]
    [MSFT_MicrosoftGraphContinuousAccessEvaluationSessionControl] $ContinuousAccessEvaluation

    [DscProperty()]
    [System.ComponentModel.Description('Session control that determines whether it''s acceptable for Microsoft Entra ID to extend existing sessions based on information collected prior to an outage or not.')]
    [System.Nullable[System.Boolean]] $DisableResilienceDefaults

    [DscProperty()]
    [System.ComponentModel.Description('Session control to define whether to persist cookies or not. All apps should be selected for this session control to work correctly.')]
    [MSFT_MicrosoftGraphPersistentBrowserSessionControl] $PersistentBrowser

    [DscProperty()]
    [System.ComponentModel.Description('Session control to require sign in sessions to be bound to a device.')]
    [MSFT_MicrosoftGraphSecureSignInSessionControl] $SecureSignInSession

    [DscProperty()]
    [System.ComponentModel.Description('Session control to enforce signin frequency.')]
    [MSFT_MicrosoftGraphSignInFrequencySessionControl] $SignInFrequency
}

class MSFT_MicrosoftGraphConditionalAccessPolicyRuleControls
{
    [DscProperty()]
    [System.ComponentModel.Description('The grant controls to enforce, such as multifactor authentication, a compliant device, or blocking access.')]
    [MSFT_MicrosoftGraphConditionalAccessGrantControls] $GrantControls

    [DscProperty()]
    [System.ComponentModel.Description('The session controls to enforce, such as sign-in frequency or persistent browser settings.')]
    [MSFT_MicrosoftGraphConditionalAccessSessionControls] $SessionControls
}

class MSFT_MicrosoftGraphConditionalAccessPolicyRule
{
    [DscProperty(Mandatory)]
    [System.ComponentModel.Description('The administrator-defined display name for the rule.')]
    [System.String] $DisplayName

    [DscProperty()]
    [System.ComponentModel.Description('The conditions specific to the rule. During evaluation, these conditions are combined with the parent plan''s sharedConditions property to determine the rule''s effective targeting.')]
    [MSFT_MicrosoftGraphConditionalAccessConditionSet] $Conditions

    [DscProperty()]
    [System.ComponentModel.Description('The grant and session controls enforced when the rule''s effective conditions are met.')]
    [MSFT_MicrosoftGraphConditionalAccessPolicyRuleControls] $Controls

    [DscProperty()]
    [System.ComponentModel.Description('A free-text description of the rule''s purpose.')]
    [System.String] $Description

    [DscProperty()]
    [System.ComponentModel.Description('The state of the rule. The possible values are: enabled, disabled, enabledForReportingButNotEnforced.')]
    [ValidateSet('enabled', 'disabled', 'enabledForReportingButNotEnforced')]
    [System.String] $State
}
