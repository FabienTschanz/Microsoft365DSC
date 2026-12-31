
# AADConditionalAccessPolicyPlan

## Description

This resource configures a Conditional Access policy plan. A plan groups shared conditions and related rules in a single policy configuration.

**Please note:** The service needs up to 15 seconds until a change is visible. A change in the first seconds after the creation of the plan can fail. The resource waits 20 seconds before it removes a rule, because the service can lose a change that follows another one too quickly.

**Please note:** Conditions that are not part of the configuration of a rule stay unchanged. `GrantControls` and `SessionControls` are replaced as a whole when they are part of it.

**Please note:** `SharedConditions` does not accept the value `None` for users and applications.
