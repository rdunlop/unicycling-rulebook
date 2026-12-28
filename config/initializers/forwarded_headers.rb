# Rack reads the client's "Forwarded" header ahead of X-Forwarded-Host and X-Forwarded-For.
# The load balancer doesn't set or remove it, and config.hosts doesn't check it, so a client
# could use it to fake the host (and the IP address that rate limiting sees). Ignore it.
Rack::Request.forwarded_priority = [:x_forwarded]
