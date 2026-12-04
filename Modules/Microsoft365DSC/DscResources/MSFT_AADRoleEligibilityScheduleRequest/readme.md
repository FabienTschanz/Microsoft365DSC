# AADRoleEligibilityScheduleRequest

## Description

Represents a request for a role eligibility for a principal through PIM. The role eligibility can be permanently eligible without an expiry date or temporarily eligible with an expiry date.

**Please note:** The difference between start and end times of assignments must be at least 5 minutes. Lower assignment times will result in an error.
Also, if you attempt to remove or update an assignment less than 5 minutes after the last modification, it will fail as well.

**Please note:** A schedule that expires `afterDuration` without a `StartDateTime` in `ScheduleInfo` counts as ended once its duration has passed since the start Graph recorded on the latest request that granted it. Reading the request history needs the `RoleEligibilitySchedule.ReadWrite.Directory` permission. Without it the resource writes a warning and treats the schedule as not ended.
