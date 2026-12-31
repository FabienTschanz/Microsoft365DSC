<#
This example is used to test new resources and showcase the usage of new resources being worked on.
It is not meant to use as a production baseline.
#>

Configuration Example
{
    param
    (
        [Parameter()]
        [System.String]
        $ApplicationId,

        [Parameter()]
        [System.String]
        $TenantId,

        [Parameter()]
        [System.String]
        $CertificateThumbprint
    )

    Import-DscResource -ModuleName Microsoft365DSC

    Node localhost
    {
        AADConditionalAccessPolicyPlan 'AADConditionalAccessPolicyPlan-Example'
        {
            DisplayName           = "Privileged access protection"
            Description           = "Protects administrators and blocks sensitive sign-in methods" # Updated Property
            Owners                = @("AdeleV@$TenantId")
            Tags                  = @("Administrators", "Security")
            SharedConditions      = MSFT_MicrosoftGraphConditionalAccessConditionSet{
                Locations = MSFT_MicrosoftGraphConditionalAccessLocations{
                    IncludeLocations = @("All")
                    ExcludeLocations = @("AllTrusted")
                }
                Platforms = MSFT_MicrosoftGraphConditionalAccessPlatforms{
                    IncludePlatforms = @("all")
                    ExcludePlatforms = @("linux")
                }
            }
            Rules                 = @(
                MSFT_MicrosoftGraphConditionalAccessPolicyRule{
                    DisplayName = "Require multifactor authentication for administrators"
                    Description = "Asks administrators for a second factor every four hours"
                    State       = "disabled"
                    Conditions  = MSFT_MicrosoftGraphConditionalAccessConditionSet{
                        Applications   = MSFT_MicrosoftGraphConditionalAccessApplications{
                            IncludeApplications = @("All")
                            ExcludeApplications = @("Office365")
                        }
                        ClientAppTypes = @("browser", "mobileAppsAndDesktopClients")
                        Users          = MSFT_MicrosoftGraphConditionalAccessUsers{
                            IncludeRoles = @("Global Administrator", "Security Administrator")
                            ExcludeUsers = @("AdeleV@$TenantId")
                        }
                    }
                    Controls    = MSFT_MicrosoftGraphConditionalAccessPolicyRuleControls{
                        GrantControls   = MSFT_MicrosoftGraphConditionalAccessGrantControls{
                            BuiltInControls = @("mfa")
                            Operator        = "OR"
                        }
                        SessionControls = MSFT_MicrosoftGraphConditionalAccessSessionControls{
                            SignInFrequency = MSFT_MicrosoftGraphSignInFrequencySessionControl{
                                AuthenticationType = "primaryAndSecondaryAuthentication"
                                FrequencyInterval  = "timeBased"
                                IsEnabled          = $true
                                Type               = "hours"
                                Value              = 4
                            }
                        }
                    }
                }
                MSFT_MicrosoftGraphConditionalAccessPolicyRule{
                    DisplayName = "Block device code flow"
                    Description = "Blocks sign-ins that transfer the authentication to a second device"
                    State       = "disabled"
                    Conditions  = MSFT_MicrosoftGraphConditionalAccessConditionSet{
                        Applications        = MSFT_MicrosoftGraphConditionalAccessApplications{
                            IncludeApplications = @("All")
                        }
                        AuthenticationFlows = MSFT_MicrosoftGraphConditionalAccessAuthenticationFlows{
                            TransferMethods = @("deviceCodeFlow")
                        }
                        Users               = MSFT_MicrosoftGraphConditionalAccessUsers{
                            IncludeGroups = @("Retail")
                        }
                    }
                    Controls    = MSFT_MicrosoftGraphConditionalAccessPolicyRuleControls{
                        GrantControls = MSFT_MicrosoftGraphConditionalAccessGrantControls{
                            BuiltInControls = @("block")
                            Operator        = "OR"
                        }
                    }
                }
            )
            Ensure                = "Present"
            ApplicationId         = $ApplicationId
            TenantId              = $TenantId
            CertificateThumbprint = $CertificateThumbprint
        }
    }
}
