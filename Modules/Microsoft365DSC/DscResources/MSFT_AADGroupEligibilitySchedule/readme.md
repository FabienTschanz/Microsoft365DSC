# AADGroupEligibilitySchedule

## Description

Azure AD Group Eligibility Schedule

**Please note:** A schedule that expires `afterDuration` without a `StartDateTime` in `ScheduleInfo` counts as ended once its duration has passed since the start Graph recorded on the latest request that granted it. Reading the request history needs the `PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup` permission. Without it the resource writes a warning and treats the schedule as not ended.
