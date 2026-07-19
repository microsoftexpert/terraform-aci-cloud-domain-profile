# ── Keystone: the cloud domain profile ───────────────────────────────────────────
# The cloud domain profile (cloudDomainProfile) is a Cloud Network Controller-only,
# fabric-wide singleton — its id is the fixed Distinguished Name uni/clouddomp.
# There is no `name` argument to set (the schema carries none) and no parent DN:
# exactly one instance is permitted per Cloud Network Controller.
resource "aci_cloud_domain_profile" "this" {
  site_id = var.cloud_domain_profile.site_id

  annotation  = var.cloud_domain_profile.annotation
  name_alias  = var.cloud_domain_profile.name_alias
  description = var.cloud_domain_profile.description
}

# ── Related: region-level hub-networking toggles ─────────────────────────────────
# aci_cloud_template_region_detail (cloudtemplateRegionDetail) is NOT DN-nested
# under the cloud domain profile — each entry attaches, via its own required
# parent_dn, to a cloud template intent-network provider-region object owned
# elsewhere (typically under the infra tenant). Iterated with for_each over a
# keyed map (never count) so inserting/removing a region toggle never churns the
# rest of the set.
resource "aci_cloud_template_region_detail" "this" {
  for_each = var.region_details

  parent_dn      = each.value.parent_dn
  hub_networking = each.value.hub_networking

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}
