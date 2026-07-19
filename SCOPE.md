# SCOPE.md — terraform-aci-cloud-domain-profile

## Design intent

This module manages the Cisco ACI **cloud domain profile** (`aci_cloud_domain_profile`, class
`cloudDomainProfile`, DN `uni/clouddomp`) — a Cloud Network Controller-only, fabric-wide **singleton**
that marks the controller as onboarded for cloud-scoped policy and carries its site identifier. Unlike a
tenant or bridge domain, it takes no `name` and no parent DN: exactly one instance is permitted per Cloud
Network Controller. Alongside it, this module manages **region-level hub-networking toggles**
(`aci_cloud_template_region_detail`, class `cloudtemplateRegionDetail`) — the per-region on/off switch for
inter-VNet hub networking. These are not DN-nested under the cloud domain profile (their DN lives under a
tenant's cloud template intent-network hierarchy, not under `uni/clouddomp`); they are bundled here because
they are the region-scoped sibling of the fabric-wide cloud configuration this module otherwise owns, and
each attaches to its own externally-supplied `parent_dn`.

## In scope

- `aci_cloud_domain_profile.this` — the cloud domain profile (single keystone, singleton). Includes
  `site_id` and the metadata tail (`annotation`, `name_alias`, `description`).
- `aci_cloud_template_region_detail.this` — region-level `hub_networking` toggles, created with `for_each`
  over a typed `region_details` map keyed by a stable natural key (typically the provider-region pair),
  each carrying its own required `parent_dn`.

## Out of scope / consumed by DN

- The cloud template intent-network provider-region object that each `region_details[*].parent_dn` attaches
  to (typically under the `infra` tenant's cloud template network intent profile) — owned elsewhere and
  consumed here purely by DN string; this module does not create it.
- Cloud accounts, cloud credentials, and other Cloud Network Controller onboarding objects — owned by
  `terraform-aci-cloud-account`.
- Cloud context profiles, cloud EPGs, and other cloud-scoped tenant policy — owned by their own modules and
  unrelated to this singleton.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `cloud_domain_profile` | `object({ site_id, annotation, name_alias, description })` | caller |
| `region_details` | `map(object({ parent_dn, hub_networking, annotation, name_alias, description }))` | caller (`parent_dn` typically sourced from a cloud template network intent profile provider-region object owned elsewhere) |

Neither the keystone nor the region-detail entries take a parent DN wired from a sibling module's `id` — the
cloud domain profile is a fabric-root singleton, and each region-detail entry's `parent_dn` names an object
outside this module's own tree.

## 🔑 Required APIC Roles & Privileges

- **Create / modify the cloud domain profile:** the `admin` role (or a custom role with **cloud-domain
  management** write privilege), scoped to the `all` security domain — onboarding the Cloud Network
  Controller's site identity is a fabric-scoped action.
- **Modify region-level hub-networking toggles:** the `tenant-admin` role (or a custom role with
  **tenant-networking-profile** write privilege) scoped to the security domain of the tenant that owns the
  targeted cloud template intent-network object (typically `infra`).

## Cisco ACI Prerequisites

- A reachable Cloud Network Controller (`ACI_URL`) whose version is compatible with the `~> 2.20` provider,
  with the provider configured and authenticated by the caller. In production, set `insecure = false` with
  proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- This module targets Cloud Network Controller deployments only — `aci_cloud_domain_profile` is documented
  as supported there exclusively, not on an on-premises APIC.
- Only one `aci_cloud_domain_profile` may exist per Cloud Network Controller; a second `module` instance
  managing this resource would conflict with the first.
- For every `region_details` entry, the cloud template intent-network provider-region object named by its
  `parent_dn` must already exist.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Cloud domain profile DN (the fixed singleton `uni/clouddomp`) | downstream cloud-scoped modules confirming onboarding |
| `site_id` | The cloud domain profile's site identifier | audits / composition |
| `region_detail_dns` | Map of `region_details` key → cloud_template_region_detail DN | audits / downstream reference |

## Provider gotchas

- `aci_cloud_domain_profile` has no `name` argument and no parent DN — its DN is the fixed string
  `uni/clouddomp`. Do not attempt to pass a `name` or a parent variable; the live schema exposes neither.
- Only one `aci_cloud_domain_profile` resource may be applied per Cloud Network Controller — instantiate
  this module once per controller, not with a caller-side `for_each` over distinct sites.
- `site_id`'s documented range ("0"-"1000") is enforced only in the provider's documentation, not by a
  client-side schema validator observed against the live provider — this module adds its own plan-time
  range check so an out-of-range value fails before apply rather than at the Cloud Network Controller.
- `aci_cloud_template_region_detail.hub_networking` is a classic (SDKv2) enum: the live provider schema
  rejects any value other than `enabled` / `disabled` at validate time. Disabling it blocks inter-VNet
  traffic in that region and is a documented prerequisite step before adding cloud subnets to the
  associated infra tenant context profile — re-enable it afterward.
- `aci_cloud_template_region_detail`'s `parent_dn` is **not** the cloud domain profile's DN — it points at a
  cloud template intent-network provider-region object, typically under the `infra` tenant. Passing this
  module's own `id` as a region-detail `parent_dn` will fail at apply.
- `validate_relation_dn` (provider default `true`) fails apply if a `region_details[*].parent_dn` names an
  object that does not exist — fix the missing parent rather than disabling validation.

## Design decisions

- Per this module suite's standalone-singleton convention (applied here to a composite module with a
  fabric-root keystone), `aci_cloud_domain_profile.this` takes no `name` and no parent DN, and the module's
  `id` is emitted first for any downstream module that needs to confirm cloud onboarding.
- Per this suite's composite convention, `aci_cloud_template_region_detail` is modeled as a `for_each` over
  a typed, natural-keyed map (never `count`), even though its DN tree is unrelated to the keystone's — it is
  bundled here as the region-scoped sibling of the fabric's cloud configuration rather than forced under a
  DN it does not share.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, leaves `site_id` at its documented default, and manages no region-level `hub_networking`
  toggles unless explicitly supplied.
- Per this suite's type-is-the-contract convention, `site_id` and `hub_networking` are validated at plan
  time against the documented range / the live provider's enum, and every `region_details[*].parent_dn` is
  checked to look like a Distinguished Name before apply.
