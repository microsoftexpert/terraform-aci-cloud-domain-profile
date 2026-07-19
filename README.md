# 💙 Cisco ACI **Cloud Domain Profile** Terraform Module

> Manage the Cisco ACI Cloud Network Controller **cloud domain profile** — the fabric-wide singleton that marks the controller as onboarded for cloud policy (class `cloudDomainProfile`, DN `uni/clouddomp`) — together with region-level hub-networking toggles, as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages the Cloud Network Controller's cloud domain profile together with region-level hub-networking toggles, as one coherent, secure-by-default unit:

- ☁️ **The cloud domain profile** (`aci_cloud_domain_profile.this`) — a fabric-wide **singleton** (there is exactly one per Cloud Network Controller), addressed by the fixed Distinguished Name `uni/clouddomp`. It carries no `name`; its identity is the DN itself.
- 🌍 **Region-level hub-networking toggles** (`aci_cloud_template_region_detail.this`, `for_each`) — per-region on/off switches for inter-VNet hub networking, each attaching by its own `parent_dn` to a cloud template intent-network provider-region object owned elsewhere.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`, on both the keystone and every region-detail entry.
- 🔑 **Scope, not credentials** — the cloud domain profile is a fabric-root object with no parent DN; authentication and the Cloud Network Controller URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** the cloud domain profile is the marker that a Cloud Network Controller has been onboarded for cloud-scoped ACI policy — cloud accounts, cloud context profiles, and cloud EPGs all presuppose it exists. Region-level hub-networking toggles gate whether cloud subnets can be added to the infra tenant's cloud context profile in a given region — a documented, order-sensitive prerequisite step this module makes explicit and reviewable.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  cnc["Cloud Network Controller (provider auth, out of band)"]:::ext
  cdp["terraform-aci-cloud-domain-profile (this module)"]:::this
  cls["aci_cloud_domain_profile - class cloudDomainProfile - DN uni/clouddomp"]:::keystone
  rgn["aci_cloud_template_region_detail - class cloudtemplateRegionDetail (for_each)"]:::keystone
  ext["cloud template intent-network provider-region (owned elsewhere, typically infra tenant)"]:::ext
  ca["terraform-aci-cloud-account"]:::sib
  ccp["terraform-aci-cloud-context-profile"]:::sib

  cnc -->|"provider configured by caller"| cdp
  cdp -->|"manages"| cls
  cdp -->|"for_each region_details"| rgn
  rgn -->|"parent_dn (externally owned)"| ext
  cdp -->|"id (onboarding marker)"| ca
  cdp -->|"id (onboarding marker)"| ccp

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The cloud domain profile is a fabric-root singleton — it takes no parent DN and no caller-supplied `for_each` across sites. Its `id` (the fixed DN `uni/clouddomp`) is available for downstream cloud-scoped modules to confirm onboarding, though most of them do not require it as a formal input. Its region-detail entries attach to an externally-owned cloud template intent-network provider-region object, not to this module's own keystone.

## 🧬 What this module builds

```mermaid
graph TD
  cdpi["cloud_domain_profile object (site_id + metadata tail)"]:::in
  rgi["region_details map (for_each: parent_dn + hub_networking + metadata)"]:::in
  this["aci_cloud_domain_profile.this (keystone, cloudDomainProfile)"]:::this
  rgn["aci_cloud_template_region_detail.this (for_each, cloudtemplateRegionDetail)"]:::this
  oid["output: id (DN uni/clouddomp)"]:::out
  osid["output: site_id"]:::out
  ormap["output: region_detail_dns (map)"]:::out

  cdpi --> this
  rgi --> rgn
  this --> oid
  this --> osid
  rgn --> ormap

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_cloud_domain_profile` | `this` | 1 (keystone, singleton) | The cloud domain profile / cloud-onboarding marker (`cloudDomainProfile`). |
| `aci_cloud_template_region_detail` | `this` | 0..N (`for_each` over `region_details`) | Region-level hub-networking toggle (`cloudtemplateRegionDetail`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None for the keystone — a fabric-root singleton, Cloud Network Controller only. Each `region_details` entry supplies its own external `parent_dn`. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`aci_cloud_domain_profile` has no `name` argument.** Its schema exposes only `site_id`, `annotation`, `name_alias`, `description`, and `id` — there is nothing to key a natural name on, because the object is a fixed-DN singleton.
- ⚠️ **Only one instance may exist per Cloud Network Controller.** Instantiate this module once per controller; do not caller-`for_each` the keystone across sites.
- ℹ️ **`site_id`'s documented range ("0"-"1000") is not enforced as a client-side schema validator** in the live provider — `terraform validate` accepts any string for `site_id` without complaint. This module adds its own plan-time numeric-range check so an out-of-range value fails before apply.
- ℹ️ **`aci_cloud_template_region_detail.hub_networking` is a classic (SDKv2) enum.** The live provider schema rejects anything other than `enabled` / `disabled` at validate time (`expected hub_networking to be one of ["disabled" "enabled"], got ...`).
- ⚠️ **`aci_cloud_template_region_detail`'s `parent_dn` is not this module's own `id`.** It names a cloud template intent-network provider-region object, typically under the `infra` tenant's cloud template network intent profile (e.g. `uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus`) — a DN this module does not create. Passing `aci_cloud_domain_profile.this.id` there will fail at apply.
- ⚠️ **Disabling `hub_networking` is an explicit, order-sensitive prerequisite.** The provider docs state it must be set to `"disabled"` before adding cloud subnets to the infra tenant's cloud context profile in that region, then re-enabled afterward — treat toggling it as a two-step operational change, not a steady-state default.
- ℹ️ **Neither resource exposes a `relation_to_*` typed attribute.** `aci_cloud_domain_profile` has no relations at all; `aci_cloud_template_region_detail`'s only structural attribute is its flat `parent_dn` string.

## 🔑 Required APIC Roles & Privileges

- **Create / modify the cloud domain profile:** the `admin` role (or a custom role with **cloud-domain management** write privilege), scoped to the `all` security domain — onboarding the Cloud Network Controller's site identity is a fabric-scoped action.
- **Modify region-level hub-networking toggles:** the `tenant-admin` role (or a custom role with **tenant-networking-profile** write privilege) scoped to the security domain of the tenant that owns the targeted cloud template intent-network object (typically `infra`).

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cloud Network Controller (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- This module targets Cloud Network Controller deployments only — `aci_cloud_domain_profile` is documented as supported there exclusively, not on an on-premises APIC.
- Only one `aci_cloud_domain_profile` may exist per controller; a second module instance managing this resource would conflict with the first.
- For every `region_details` entry, the cloud template intent-network provider-region object named by its `parent_dn` must already exist.

## 📁 Module Structure

```
terraform-aci-cloud-domain-profile/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # cloud_domain_profile object + region_details map — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_cloud_domain_profile.this (keystone) + aci_cloud_template_region_detail.this (for_each)
├── outputs.tf       # id (the DN) first, then site_id, then region_detail_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://cloudapic.example.com"; set insecure = false in production.
}

module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {
    description = "Cloud onboarding marker for the production Cloud Network Controller"
  }
}

output "cloud_domain_profile_dn" {
  value = module.cloud_domain_profile.id # uni/clouddomp
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `cloud_domain_profile` | `object({...})` | caller (site id + metadata tail) |
| `region_details` | `map(object({...}))` | caller (`parent_dn` typically sourced from a cloud template network intent profile provider-region object owned elsewhere, e.g. under the `infra` tenant) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Cloud domain profile DN — the fixed singleton `uni/clouddomp` | downstream cloud-scoped modules confirming onboarding |
| `site_id` | The cloud domain profile's site identifier | audits / composition |
| `region_detail_dns` | Map of `region_details` key → cloud_template_region_detail DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — the cloud domain profile with secure defaults</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}
}
```

> 💡 The minimal call creates only the singleton cloud domain profile with `site_id = "0"`. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC, and no region-level toggles are created.
</details>

<details><summary><strong>2 · A specific site_id</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {
    site_id = "12"
  }
}
```

> ℹ️ `site_id` must be a numeric string from `"0"` to `"1000"` — this module validates the range at plan time even though the live provider schema does not.
</details>

<details><summary><strong>3 · Description and GUI alias</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {
    name_alias  = "Primary Cloud APIC"
    description = "Cloud onboarding marker for the production Cloud Network Controller"
  }
}
```

</details>

<details><summary><strong>4 · A custom annotation marker</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {
    annotation = "orchestrator:terraform:cloud-platform-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>5 · Disabling hub networking to stage a subnet addition</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "azure-westus" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      hub_networking = "disabled"
    }
  }
}
```

> ⚠️ Disabling `hub_networking` blocks inter-VNet traffic in that region — this is a documented, order-sensitive prerequisite step before adding cloud subnets to the infra tenant's cloud context profile. Re-enable it once the subnets are added (see example 6).
</details>

<details><summary><strong>6 · Re-enabling hub networking after the subnet addition</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "azure-westus" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      hub_networking = "enabled"
    }
  }
}
```

> 💡 Flip `hub_networking` back to `"enabled"` in a follow-up apply once the cloud subnets have been added — treat the disable/enable pair as one reviewed change, not two unrelated ones.
</details>

<details><summary><strong>7 · Leaving hub_networking unmanaged (identifiers only)</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "azure-westus" = {
      parent_dn   = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      description = "Tracked for audit; hub_networking managed manually during migration"
    }
  }
}
```

> ℹ️ Omitting `hub_networking` (leaving it `null`) manages only the metadata tail on the region-detail object and leaves the current APIC-side value untouched.
</details>

<details><summary><strong>8 · Multiple Azure regions</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "azure-westus"  = { parent_dn = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus", hub_networking = "enabled" }
    "azure-eastus2" = { parent_dn = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-eastus2", hub_networking = "enabled" }
  }
}
```

</details>

<details><summary><strong>9 · Mixed AWS and Azure regions</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "aws-us-east-1" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-aws-region-us-east-1"
      hub_networking = "enabled"
    }
    "azure-westus" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      hub_networking = "enabled"
    }
  }
}
```

> ℹ️ `region_details` is provider-agnostic — the `parent_dn` you supply determines which cloud provider's region the toggle applies to; this module does not distinguish by vendor.
</details>

<details><summary><strong>10 · Region toggle with a display alias and description</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    "azure-westus" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      hub_networking = "enabled"
      name_alias     = "West US Hub"
      description    = "Primary Azure hub-networking region for core-prod"
    }
  }
}
```

</details>

<details><summary><strong>11 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to cloud-domain management only —
# not a fabric-wide admin — for day-2 changes.
provider "aci" {
  # username    = "svc-cloud-domain-admin"   # admin role, scoped to the all
  #                                           # security domain, for the singleton
  # private_key = var.apic_private_key        # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://cloudapic.example.com"
  # insecure    = false
}

module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"
  cloud_domain_profile = {}
}
```

> 🔒 Onboarding the cloud domain profile is a fabric-scoped, `admin`-privileged action; delegate day-2 region-detail toggles to a `tenant-admin` role scoped to the tenant that owns the targeted cloud template intent-network object. Prefer signature-based (X.509) auth for automation to avoid Cloud Network Controller login-rate thresholds.
</details>

<details><summary><strong>12 · Many region toggles from one definition (caller-side locals)</strong></summary>

```hcl
locals {
  hub_regions = {
    "azure-westus"  = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
    "azure-eastus2" = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-eastus2"
    "aws-us-east-1" = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-aws-region-us-east-1"
  }
}

module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {}

  region_details = {
    for k, dn in local.hub_regions : k => {
      parent_dn      = dn
      hub_networking = "enabled"
    }
  }
}
```

> 💡 Build the `region_details` map from a single map of region → parent DN so a fleet of regions stays auditable from one definition.
</details>

<details><summary><strong>13 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"
  cloud_domain_profile = { site_id = "12" }
}

output "cloud_domain_profile_dn" { value = module.cloud_domain_profile.id }       # uni/clouddomp
output "cloud_domain_profile_site_id" { value = module.cloud_domain_profile.site_id }
```

</details>

<details><summary><strong>14 · Confirming onboarding before a cloud account (informational dependency)</strong></summary>

```hcl
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"
  cloud_domain_profile = {}
}

module "cloud_account" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-account.git?ref=v1.0.0"

  # depends_on documents the onboarding relationship even though cloud_account
  # does not take cloud_domain_profile.id as a formal input.
  depends_on = [module.cloud_domain_profile]

  tenant_dn = module.tenant.id
  cloud_account = {
    account_id = "111122223333"
    vendor     = "aws"
  }
}
```

> ℹ️ `aci_cloud_account` does not take the cloud domain profile's DN as an argument — the dependency is operational (the controller must be cloud-onboarded first), not a wired attribute. `depends_on` makes that ordering explicit in the plan.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — cloud domain profile → tenant → cloud account → cloud context profile</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The fabric-wide cloud onboarding marker — apply this once per Cloud Network Controller.
module "cloud_domain_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-domain-profile.git?ref=v1.0.0"

  cloud_domain_profile = {
    description = "Cloud onboarding marker for the production Cloud Network Controller"
  }

  region_details = {
    "azure-westus" = {
      parent_dn      = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus"
      hub_networking = "enabled"
    }
  }
}

# 2) The tenant that will own the cloud account.
module "tenant" {
  source     = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  depends_on = [module.cloud_domain_profile]
  tenant     = { name = "core-prod", description = "Core production tenant" }
}

# 3) A cloud account registered under that tenant.
module "cloud_account" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-cloud-account.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  cloud_account = {
    account_id = "111122223333"
    vendor     = "azure"
  }
}

# 4) A cloud context profile (VRF-equivalent for the cloud) scoped to the onboarded region.
module "cloud_context_profile" {
  source                = "git::https://github.com/microsoftexpert/terraform-aci-cloud-context-profile.git?ref=v1.0.0"
  tenant_dn              = module.tenant.id
  cloud_account_dn       = module.cloud_account.id
  cloud_context_profile  = { name = "core-prod-azure-westus" }
}

output "cloud_domain_profile_dn" { value = module.cloud_domain_profile.id }
```

> 🏗️ One fabric-wide onboarding marker, one hub-networking region toggle, and a tenant's cloud account and context profile compose on top of it — the cloud domain profile is the operational precondition, applied once, that every cloud-scoped tenant construct depends on existing.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `cloud_domain_profile` | `object({...})` | ➖ | `{}` | The fabric-wide singleton: `site_id` plus the metadata tail. |
| `region_details` | `map(object({...}))` | ➖ | `{}` | Region-level `hub_networking` toggles, keyed by a stable natural key, each with its own external `parent_dn`. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "cloud_domain_profile" {
  type = object({
    site_id     = optional(string, "0")                      # documented range "0"-"1000"
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
  })
  default = {}
  # validation: site_id is numeric and within "0"-"1000"
}

variable "region_details" {
  type = map(object({
    parent_dn      = string                                     # REQUIRED. DN of an externally-owned cloud template intent-network provider-region object.
    hub_networking = optional(string, null)                     # enabled | disabled. null leaves the current value unmanaged.
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
  }))
  default = {}
  # validations: parent_dn starts with "uni/"; hub_networking, if set, is enabled | disabled
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Cloud domain profile Distinguished Name — the fixed singleton `uni/clouddomp` | Primary cross-module reference. |
| `site_id` | The cloud domain profile's site identifier | For composition / audit. |
| `region_detail_dns` | Map of `region_details` key → cloud_template_region_detail DN | For downstream reference / audit. |

## 🧠 Architecture Notes

- **One fabric-root singleton, one unrelated-DN sibling.** `aci_cloud_domain_profile.this` has a fixed DN and no parent; `aci_cloud_template_region_detail.this` entries are bundled here for authoring convenience but attach to an entirely different part of the MIT via their own `parent_dn` — this module never derives a region-detail's parent from its own keystone.
- **No `name` to key on.** Because the keystone carries no `name` argument, there is nothing to validate for length/charset on `cloud_domain_profile` itself — the only plan-time check is the numeric range on `site_id`.
- **Stable `for_each` keys for region details.** `region_details` is keyed by a caller-chosen natural key (typically the provider-region pair), so inserting or removing one region's toggle never disturbs another's address in state.
- **`hub_networking` defaults to unmanaged (`null`).** Because toggling it is a documented, order-sensitive operational step (disable before adding subnets, re-enable after), the module does not force a steady-state value — the caller decides when to manage it explicitly.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation, leaves `site_id` at its documented default, and creates no region-level toggles — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `cloud_domain_profile.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `cloud_domain_profile.site_id` | `"0"` — the documented default | Set an explicit site identifier for a multi-site deployment. |
| `region_details` | `{}` — no region-level hub-networking toggles managed | Populate the map explicitly, one entry per region that needs a toggle. |
| `region_details[*].hub_networking` | `null` — current/APIC value left unmanaged | Set `"disabled"` or `"enabled"` explicitly, and treat the pair as one reviewed operational change. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — neither resource in this module carries secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a Cloud Network Controller from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.
- Apply this module once per Cloud Network Controller — a second, independent instance managing `aci_cloud_domain_profile` will conflict with the first.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves both object/map types, runs the `site_id` range check and the `region_details[*]` DN-shape / `hub_networking` enum checks, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against a Cloud Network Controller covers these): server-side rejection of a second `aci_cloud_domain_profile` instance, DN validation of `region_details[*].parent_dn` (server-side `validate_relation_dn`), the Cloud Network Controller's own enforcement of the `site_id` range, and the computed `uni/clouddomp` DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                = "uni/clouddomp"
site_id           = "0"
region_detail_dns = {
  "azure-westus" = "uni/tn-infra/infranetwork-default/intnetwork-default/provider-azure-region-westus/regiondetail"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `cloud_domain_profile.site_id must be a numeric string from "0" to "1000"` | `site_id` is non-numeric or out of the documented range | Use a numeric string between `"0"` and `"1000"`. |
| `Every region_details[*].parent_dn must be a Distinguished Name starting with "uni/"` | A `parent_dn` value is empty or not a DN | Supply the DN of the cloud template intent-network provider-region object. |
| `Every region_details[*].hub_networking, if set, must be one of: enabled, disabled` | An unsupported `hub_networking` string was supplied | Use `"enabled"` or `"disabled"` (or omit the field to leave it unmanaged). |
| Apply fails: a second `aci_cloud_domain_profile` already exists | Only one instance is permitted per Cloud Network Controller | Apply this module once per controller; do not run a second independent instance managing this resource. |
| Apply fails validating a `region_details[*].parent_dn` | The referenced cloud template intent-network provider-region object does not exist yet | Confirm the provider-region object exists (created outside this module) before referencing it; do not disable `validate_relation_dn`. |
| Adding cloud subnets to the infra tenant's cloud context profile fails in a given region | `hub_networking` was left `"enabled"` (or unmanaged) for that region | Set `hub_networking = "disabled"` for the region first, add the subnets, then set it back to `"enabled"`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_cloud_domain_profile`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/cloud_domain_profile)
- Cisco ACI provider — [`aci_cloud_template_region_detail`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/cloud_template_region_detail)
- Cisco APIC object model — classes `cloudDomainProfile` and `cloudtemplateRegionDetail`.
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-cloud-account`, `terraform-aci-cloud-context-profile`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
