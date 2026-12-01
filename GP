# Active Directory Group Policy Migration

## Project Overview

This project focused on migrating an existing departmental drive-mapping Group Policy Object from a legacy on-premises Active Directory environment into the new Azure-hosted `solotech.local` forest.

The migration preserved the useful design of the original policy while replacing dependencies tied to the previous forest, file server, security groups, and security identifiers. The completed policy now maps departmental drives automatically according to each migrated employee's group membership while NTFS and SMB permissions remain controlled through the AGDLP model.

The migrated policy was deployed as:

```text
SOLOTECH Drive Mapping - MIGRATED
```

---

## Project Objectives

- Back up the legacy departmental drive-mapping GPO
- Transfer the GPO backup into the Azure environment
- Import the GPO into the new Active Directory forest
- Identify and remove legacy infrastructure dependencies
- Replace old file-server UNC paths
- Replace legacy security groups and stale SIDs
- Preserve Group Policy Preferences item-level targeting
- Link the migrated GPO to the correct OU scope
- Validate drive mappings through full interactive user logons
- Integrate drive presentation with AGDLP-based resource authorization

---

## Environment Summary

### Legacy environment

```text
Forest: solotech.local
File server: FS01
Policy: SoloTech DRIVE MAPPING
```

### Azure-hosted environment

```text
Forest: solotech.local
Domain Controller: AZ-DC01
Management Server: AZ-MGMT-SVR01
Policy: SOLOTECH Drive Mapping - MIGRATED
```

Although both forests use the same DNS name, they are separate Active Directory forests with different domain SIDs.

---

## Migration Architecture

```mermaid
flowchart LR
    A[Legacy On-Prem AD] --> B[Legacy Drive Mapping GPO]
    B --> C[GPO Backup]
    C --> D[Transfer to Azure]
    D --> E[Import with GPMC]
    E --> F[Dependency Remediation]
    F --> G[SOLOTECH Drive Mapping - MIGRATED]
    G --> H[Departments OU]
    H --> I[Migrated Employees]
```

---

## Source GPO

The original policy provided departmental drive mappings for:

```text
Finance
HR
IT
Sales
Customer Service Group
```

Example legacy settings included:

```text
Location: \\FS01\HR_Drive$
Drive: H:
Target group: SOLOTECH\HR-Team
```

The original policy used Group Policy Preferences and item-level targeting to determine which drive each department received.

---

## Backup and Transfer

Initial attempts were made to automate backup discovery and import using PowerShell. The expected backup-discovery command was unavailable, and the copied backup folder was not discovered successfully by `Import-GPO`.

Group Policy Management Console was therefore used to:

1. Back up the original GPO.
2. Transfer the backup into the Azure environment.
3. Create the target GPO.
4. Import the original settings into the target GPO.

The GUI import completed successfully.

### Administrative lesson

> Automation should support reliable administration. When native management tools provide a dependable recovery path, using the GUI is preferable to forcing an unreliable scripted workflow.

---

## Imported GPO

The imported policy was renamed:

```text
SOLOTECH Drive Mapping - MIGRATED
```

The import retained:

- Drive letters
- Labels
- Preference ordering
- Group Policy Preferences settings
- Item-level targeting structure

The imported policy also retained several obsolete references that required remediation.

---

## Legacy Dependency Analysis

The imported GPO contained two major dependency types.

### Legacy UNC paths

Example:

```text
\\FS01\HR_Drive$
```

### Legacy group references and SIDs

Example:

```text
SOLOTECH\HR-Team
```

Even though both forests use `solotech.local`, the new forest generated different domain and object SIDs. The old item-level targeting entries could not be trusted simply because the displayed group names looked familiar.

---

## UNC Path Remediation

The original file-server paths were replaced with the Azure-hosted SMB shares.

| Department | New UNC path | Drive letter | Display label |
|---|---|---:|---|
| Finance | `\\AZ-DC01\FINANCE_Drive` | `F:` | Finance Dept Drive |
| HR | `\\AZ-DC01\HR_Drive` | `H:` | HR Dept Drive |
| IT | `\\AZ-DC01\IT_Drive` | `I:` | IT Dept Drive |
| Sales | `\\AZ-DC01\SALES_Drive` | `S:` | Sales Dept Drive |
| CSG | `\\AZ-DC01\CSG_Drive` | `G:` | CSG Dept Drive |

Reconnect was enabled for every mapping.

---

## Security Group and SID Remediation

Each legacy targeting condition was removed and recreated by browsing to the matching group in the new forest.

| Department | New targeting group |
|---|---|
| Finance | `SOLOTECH\SG-Finance-Team` |
| HR | `SOLOTECH\SG-HR-Team` |
| IT | `SOLOTECH\SG-IT-Team` |
| Sales | `SOLOTECH\SG-SALES-Team` |
| CSG | `SOLOTECH\SG-CSG-Team` |

Re-selecting each group through the targeting editor ensured that Group Policy stored the SID belonging to the new forest.

---

## Group Policy Preference Configuration

Each drive map was configured with:

```text
Action: Replace
Reconnect: Enabled
Run in logged-on user's security context: Enabled
Remove this item when it is no longer applied: Enabled
Apply once and do not reapply: Disabled
Item-level targeting: Enabled
```

### Why the action is Replace

Enabling:

```text
Remove this item when it is no longer applied
```

causes Group Policy Preferences to use `Replace` for the mapped-drive item.

This supports a controlled lifecycle:

```mermaid
flowchart LR
    A[User joins department SG] --> B[GPO target matches]
    B --> C[Department drive is mapped]
    C --> D[User leaves department SG]
    D --> E[GPO target no longer matches]
    E --> F[Department drive is removed]
```

---

## OU Link

The migrated GPO was linked to:

```text
OU=Departments,DC=solotech,DC=local
```

All departmental user OUs inherit the policy.

A single GPO is used for all departments. Item-level targeting decides which mapping each user receives.

```mermaid
flowchart TB
    A[Departments OU] --> B[SOLOTECH Drive Mapping - MIGRATED]
    B --> C[Finance Mapping]
    B --> D[HR Mapping]
    B --> E[IT Mapping]
    B --> F[Sales Mapping]
    B --> G[CSG Mapping]
    C --> H[SG-Finance-Team]
    D --> I[SG-HR-Team]
    E --> J[SG-IT-Team]
    F --> K[SG-SALES-Team]
    G --> L[SG-CSG-Team]
```

---

## Integration with AGDLP

The migrated GPO controls resource presentation. AGDLP and NTFS permissions control resource authorization.

### Resource presentation

```text
Employee
→ Department SG
→ GPO item-level targeting
→ Department drive appears
```

### Resource authorization

```text
Employee
→ Department SG
→ Department DLG
→ SMB and NTFS permissions
→ Department resource access
```

### Combined architecture

```mermaid
flowchart LR
    A[Department Employee] --> B[Department SG]
    B --> C[GPO Item-Level Targeting]
    C --> D[Mapped Drive]
    B --> E[Department DLG]
    E --> F[SMB and NTFS Permission]
    D --> G[Department Share]
    F --> G
```

Example for HR:

```text
HR Employee
→ SG-HR-Team
→ GPO maps H:
→ \\AZ-DC01\HR_Drive
```

Authorization:

```text
HR Employee
→ SG-HR-Team
→ DLG-HR-Modify
→ NTFS Modify
```

This separates visibility from authorization.

---

## SYSVOL Permission Alignment

After import, Group Policy Management reported that permissions stored in Active Directory were inconsistent with the GPO permissions in SYSVOL.

GPMC was allowed to align SYSVOL permissions with the Active Directory permissions.

This ensured that the imported policy could be read and processed consistently by domain members.

---

## Testing Challenge

Initial tests used `runas` and PowerShell processes started with alternate credentials.

The GPO appeared within scope, but user policy processing returned:

```text
User Policy Update Failed
The user does not have RSoP data
```

An alternate-credential process does not reproduce a complete Windows interactive logon, profile load, Explorer session, or foreground Group Policy Preferences processing.

The validation method was changed to a full interactive RDP logon on the domain-joined management server.

---

## Final Validation

An HR employee account was used to sign into:

```text
AZ-MGMT-SVR01
```

Windows Explorer displayed:

```text
HR DEPT DRIVE (H:)
```

The `net use` command returned:

```text
Status: OK
Local: H:
Remote: \\AZ-DC01\HR_Drive
Network: Microsoft Windows Network
```

No Finance, IT, Sales, or CSG drives appeared in the HR user's session.

---

## End-to-End Validation Flow

```mermaid
sequenceDiagram
    participant U as Migrated HR User
    participant M as AZ-MGMT-SVR01
    participant G as Group Policy
    participant A as Active Directory
    participant F as AZ-DC01 File Share

    U->>M: Interactive domain logon
    M->>A: Authenticate user
    A-->>M: Token includes SG-HR-Team
    M->>G: Process user policy
    G->>A: Evaluate SG-HR-Team targeting
    A-->>G: Target matches
    G-->>M: Map H drive
    M->>F: Connect to HR_Drive
    F->>A: Evaluate DLG-HR-Modify
    A-->>F: Access permitted
    F-->>U: HR drive available
```

---

## Validation Results

```text
GPO backup and transfer:              SUCCESS
GPO import into Azure forest:         SUCCESS
Legacy UNC paths replaced:            SUCCESS
Legacy group references replaced:     SUCCESS
New forest SIDs applied:              SUCCESS
Item-level targeting configured:      SUCCESS
Departments OU link enabled:          SUCCESS
SYSVOL permissions aligned:           SUCCESS
Interactive user policy processing:   SUCCESS
Automatic HR drive mapping:           SUCCESS
Unrelated drive mappings excluded:    SUCCESS
```

---

## Troubleshooting Summary

| Issue | Root cause | Resolution |
|---|---|---|
| Backup discovery failed | Expected backup-discovery command was unavailable | Used GPMC backup and import workflow |
| `Import-GPO` could not locate backup | Extracted backup path/layout was not discovered correctly | Imported through GPMC |
| Old share paths remained | GPO retained source infrastructure references | Replaced `FS01` paths with `AZ-DC01` paths |
| Target group looked valid but was stale | Source and target forests had different SIDs | Deleted and recreated targeting entries using new groups |
| User policy had no RSoP data | Testing used alternate-process credentials instead of interactive logon | Tested through full RDP user session |
| SYSVOL and AD permissions differed | Imported GPO permissions were inconsistent | Allowed GPMC to align SYSVOL with AD |
| Drive action changed to Replace | Remove-when-not-applied requires lifecycle ownership | Retained Replace intentionally |

---

## Skills Demonstrated

### Active Directory

- Group Policy Management Console
- Group Policy Preferences
- OU linking
- Security filtering
- Item-level targeting
- SYSVOL administration
- RSoP and `gpresult`

### Migration

- Legacy GPO backup
- Cross-environment transfer
- GPO import
- Dependency discovery
- UNC path remediation
- SID remediation
- Pilot and interactive validation

### Security and access control

- Department Security Groups
- Domain Local Groups
- AGDLP
- SMB permissions
- NTFS permissions
- Separation of resource presentation and authorization

### Troubleshooting

- Group Policy processing
- User-context processing
- Credential-session limitations
- GPO permission consistency
- Mapped-drive lifecycle behavior

---

## Lessons Learned

### A successful import does not mean a functional policy

Imported GPOs can retain source-server names, share paths, group names, SIDs, scripts, printers, and other dependencies.

Every imported policy must be inspected and remediated before production linking.

### Identical DNS names do not create identical identities

The old and new forests both used:

```text
solotech.local
```

The forests nevertheless had different domain SIDs and object SIDs.

### GPO presentation does not replace permissions

The GPO determines whether a mapped drive appears. AGDLP, SMB, and NTFS determine whether the user can access and modify the content.

### Full interactive testing is essential

`runas` is useful for credential and command testing but does not reproduce complete user policy processing. Group Policy Preferences should be validated using a full interactive user logon.

### Native tools remain important

PowerShell automation is valuable, but GPMC provided the reliable migration path when backup discovery and scripted import failed.

---

## Project Outcomes

- Migrated a real legacy GPO rather than recreating a theoretical one
- Preserved useful drive-mapping design
- Updated the policy for Azure-hosted infrastructure
- Rebound item-level targeting to new forest security groups
- Integrated the policy with migrated users and AGDLP permissions
- Validated the result from a real departmental user session

---

## Screenshot Evidence

Recommended repository structure:

```text
assets/gpo-migration/
├── legacy-drive-mapping-gpo.png
├── gpo-import-success.png
├── migrated-gpo-settings.png
├── item-level-targeting-new-sid.png
├── departments-ou-link.png
├── hr-drive-mapping-validation.png
└── gpresult-drive-mapping.html
```

Suggested captions:

1. Legacy `SoloTech DRIVE MAPPING` policy in the on-premises forest.
2. Successful GPMC import into the Azure-hosted forest.
3. Updated drive mappings pointing to `AZ-DC01`.
4. Item-level targeting rebound to the new `SG-*` groups and SIDs.
5. GPO linked to the `Departments` OU.
6. Interactive HR user session showing only `HR DEPT DRIVE (H:)`.

---

## Final Status

```text
PROJECT STATUS: COMPLETED
```

The legacy departmental drive-mapping GPO is now operating successfully in the Azure-hosted SoloTech Active Directory environment.
