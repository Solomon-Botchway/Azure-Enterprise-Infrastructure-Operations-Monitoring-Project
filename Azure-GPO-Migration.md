# Active Directory Group Policy Migration

## Project Overview

This project focused on migrating an existing Group Policy Object from a legacy on-premises Active Directory environment into the new Azure-hosted `solotech.local` Active Directory forest.

Rather than manually recreating the original Group Policy settings, the existing departmental drive-mapping GPO was backed up, transferred to the Azure environment, imported into the new forest, remediated for new infrastructure dependencies, and validated using migrated departmental users.

The project simulated a real-world Group Policy migration during an Active Directory infrastructure modernization project.

---

# Project Objectives

The objectives were to:

- Migrate an existing production-style GPO into the Azure-hosted forest
- Preserve useful configuration from the legacy environment
- Identify legacy infrastructure dependencies
- Replace obsolete UNC paths
- Replace old forest security-group references
- Replace stale Active Directory SIDs
- Maintain Group Policy Preferences item-level targeting
- Validate policy application with migrated users
- Integrate the GPO with the new AGDLP permission model

---

# Source Environment

The legacy `solotech.local` environment previously contained a departmental drive-mapping GPO:

```text
SoloTech DRIVE MAPPING
```

The policy mapped departmental file shares including:

```text
Finance
HR
IT
Sales
Customer Service
```

The mappings referenced the legacy file-server infrastructure and original Active Directory security groups.

Example legacy configuration:

```text
\\FS01\HR_Drive$
```

with item-level targeting based on:

```text
SOLOTECH\HR-Team
```

---

# Target Environment

The new Azure-hosted Active Directory environment consists of:

```text
Forest:
solotech.local

Domain Controller:
AZ-DC01

Management Server:
AZ-MGMT-SVR01
```

Department shares were rebuilt as:

```text
\\AZ-DC01\FINANCE_Drive

\\AZ-DC01\HR_Drive

\\AZ-DC01\IT_Drive

\\AZ-DC01\SALES_Drive

\\AZ-DC01\CSG_Drive
```

New department Security Groups:

```text
SG-Finance-Team

SG-HR-Team

SG-IT-Team

SG-SALES-Team

SG-CSG-Team
```

---

# Migration Architecture

```mermaid
flowchart LR

    A[Legacy On-Prem AD]

    --> B[Legacy Drive Mapping GPO]

    --> C[GPO Backup]

    --> D[Transfer To Azure]

    --> E[Import Into New Forest]

    --> F[Dependency Remediation]

    --> G[SOLOTECH Drive Mapping - MIGRATED]

    --> H[Departments OU]

    --> I[Migrated Employees]
```

---

# GPO Backup and Transfer

An initial attempt was made to automate the migration using PowerShell.

During troubleshooting, the expected backup-discovery command was unavailable and the imported backup structure was not discovered correctly by `Import-GPO`.

Rather than continue forcing an unreliable automation path, Group Policy Management Console was used to complete the backup and import process.

This demonstrated an important administration principle:

> Automation should support administration rather than prevent progress when native management tooling provides a reliable recovery path.

The original GPO backup was transferred from the legacy environment into the Azure-hosted forest and imported successfully using GPMC.

---

# Imported GPO

The migrated policy was created as:

```text
SOLOTECH Drive Mapping - MIGRATED
```

The imported GPO preserved the original:

- Drive-map preferences
- Drive letters
- Labels
- Preference ordering
- Item-level targeting architecture

However, several configuration elements belonged to the legacy forest and required remediation.

---

# Legacy Dependency Analysis

The imported policy contained references to the original file server.

Example:

```text
\\FS01\HR_Drive$
```

The old environment also referenced legacy security groups such as:

```text
SOLOTECH\HR-Team

SOLOTECH\IT-Team
```

Although the old and new forests both use:

```text
solotech.local
```

the forests have different security identifiers.

Therefore the imported item-level targeting entries contained stale SIDs from the legacy forest.

---

# UNC Path Remediation

Legacy paths were replaced with the new Azure-hosted share locations.

| Department | New Mapping | Drive |
|---|---|---|
| Finance | `\\AZ-DC01\FINANCE_Drive` | F: |
| HR | `\\AZ-DC01\HR_Drive` | H: |
| IT | `\\AZ-DC01\IT_Drive` | I: |
| Sales | `\\AZ-DC01\SALES_Drive` | S: |
| CSG | `\\AZ-DC01\CSG_Drive` | G: |

Reconnect was enabled for each mapping.

---

# Security Group and SID Remediation

Old targeting conditions were removed.

Each Group Policy Preference item was then rebuilt using the browse function against the new Azure-hosted Active Directory forest.

Mappings were targeted to:

```text
SG-Finance-Team

SG-HR-Team

SG-IT-Team

SG-SALES-Team

SG-CSG-Team
```

This ensured Group Policy stored the correct SIDs belonging to the new forest.

---

# Item-Level Targeting

Each mapped drive uses Group Policy Preferences item-level targeting.

Example:

```text
HR Drive
    ↓
User is member of
    ↓
SG-HR-Team
```

The resulting design is:

```mermaid
flowchart LR

    A[Migrated Employee]

    --> B[Department SG]

    --> C[GPO Item-Level Targeting]

    --> D[Mapped Department Drive]
```

---

# Group Policy Preference Lifecycle

The migrated mappings were configured with:

```text
Run in logged-on user's security context:
Enabled

Remove this item when it is no longer applied:
Enabled

Apply once and do not reapply:
Disabled

Item-level targeting:
Enabled
```

Enabling:

```text
Remove this item when it is no longer applied
```

changed the preference action to:

```text
Replace
```

This behavior was retained deliberately.

It creates a useful lifecycle:

```text
User joins department SG
        ↓
Drive is mapped

User leaves department SG
        ↓
Target no longer applies
        ↓
Drive is removed
```

---

# GPO Link

The migrated GPO was linked to:

```text
OU=Departments,DC=solotech,DC=local
```

All departmental user OUs inherit the GPO.

Individual drive-map preference items determine which
