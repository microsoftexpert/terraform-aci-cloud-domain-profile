output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the cloud domain profile — the fixed, fabric-wide
    singleton DN uni/clouddomp. Cloud-scoped modules that need to confirm the
    Cloud Network Controller has been onboarded can depend on this output.
  EOT
  value       = aci_cloud_domain_profile.this.id
}

output "site_id" {
  description = "The cloud domain profile's site_id (cloudDomainProfile.siteId)."
  value       = aci_cloud_domain_profile.this.site_id
}

output "region_detail_dns" {
  description = "Map of region_details key => cloud_template_region_detail DN for every managed region toggle."
  value       = { for k, r in aci_cloud_template_region_detail.this : k => r.id }
}
