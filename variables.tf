variable "cloud_domain_profile" {
  description = <<-EOT
    The ACI cloud domain profile to manage (resource aci_cloud_domain_profile,
    class cloudDomainProfile, DN uni/clouddomp).

    The cloud domain profile is a Cloud Network Controller-only, fabric-wide
    singleton — there is exactly one per Cloud Network Controller and it carries
    no `name` argument; its identity is the fixed DN uni/clouddomp. The minimal
    call (an empty object) produces the safe object: the Terraform orchestrator
    annotation is preserved so the object is identifiable in APIC, and `site_id`
    is left at its documented default.

    object({
      site_id     = optional(string, "0")                      # Site-ID of the cloud domain profile. Documented range "0"-"1000".
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
    })
  EOT

  type = object({
    site_id     = optional(string, "0")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
  default = {}

  validation {
    condition     = can(tonumber(var.cloud_domain_profile.site_id)) && tonumber(var.cloud_domain_profile.site_id) >= 0 && tonumber(var.cloud_domain_profile.site_id) <= 1000
    error_message = "cloud_domain_profile.site_id must be a numeric string from \"0\" to \"1000\" (the documented Cloud Network Controller range)."
  }
}

variable "region_details" {
  description = <<-EOT
    Region-level hub-networking toggles (resource aci_cloud_template_region_detail,
    class cloudtemplateRegionDetail, DN
    uni/tn-{tenant}/infranetwork-{infra}/stats-{name}/provider-{provider}-region-{region}/regiondetail)
    as a map keyed by a stable natural key — typically the provider-region pair
    (e.g. "azure-westus"). These objects are NOT DN-nested under the cloud domain
    profile: each entry attaches, by its own required `parent_dn`, to a cloud
    template intent-network provider-region object owned elsewhere (typically
    under the `infra` tenant's cloud template network intent profile) — this
    module bundles them here purely because they are the region-scoped sibling
    of the fabric-wide cloud domain configuration. Empty (the default) manages
    none.

    map(object({
      parent_dn      = string                                     # REQUIRED. DN of the parent cloud template intent-network provider-region object.
      hub_networking = optional(string, null)                     # enabled | disabled. null leaves the current/provider-computed value unmanaged.
      annotation     = optional(string, "orchestrator:terraform")
      name_alias     = optional(string, null)
      description    = optional(string, null)
    }))
  EOT

  type = map(object({
    parent_dn      = string
    hub_networking = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
  }))
  default = {}

  validation {
    condition     = alltrue([for k, r in var.region_details : can(regex("^uni/", r.parent_dn))])
    error_message = "Every region_details[*].parent_dn must be a Distinguished Name starting with \"uni/\"."
  }
  validation {
    condition     = alltrue([for k, r in var.region_details : r.hub_networking == null || contains(["enabled", "disabled"], r.hub_networking)])
    error_message = "Every region_details[*].hub_networking, if set, must be one of: enabled, disabled."
  }
}
