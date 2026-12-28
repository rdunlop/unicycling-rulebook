require "ipaddr"

# The hosts that production and staging answer to (config.hosts). Rails rejects any
# other Host or X-Forwarded-Host with a 403, before the tenant lookup.
module AllowedHosts
  # The load balancer's health check asks for "/" with the task's private IP as the
  # host. Without these the check fails and the site goes offline.
  PRIVATE_NETWORKS = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"].map { |range| IPAddr.new(range) }.freeze

  # Also served by the load balancer, but not under DOMAIN. Keep this in step with
  # subject_alt_names in terraform/prod/terraform.tfvars.
  OTHER_DOMAINS = [".committees.unicycling-software.com"].freeze

  # An empty list turns the check off, which is what happens without a DOMAIN
  # (for example while the image is built).
  def self.for(domain)
    name = domain.to_s.split(":").first
    return [] if name.blank?

    # The leading dot allows the domain itself and its subdomains.
    [".#{name}", *OTHER_DOMAINS, *PRIVATE_NETWORKS]
  end
end
