require "spec_helper"
require Rails.root.join("config/allowed_hosts")

# config.hosts is only set in production, so this runs the same middleware, with the
# production list, in front of the app.
describe "Allowed hosts" do
  let(:hosts) { AllowedHosts.for("rulebook.example.com") }
  let(:app) { ActionDispatch::HostAuthorization.new(Rails.application, hosts) }

  def status_for(host, headers = {})
    env = { "HTTP_HOST" => host }.merge(headers)
    Rack::MockRequest.new(app).get("/welcome/index_all", env).status
  end

  it "allows our domain" do
    expect(status_for("rulebook.example.com")).to eq(200)
  end

  it "allows a subdomain, including one without a rulebook" do
    expect(status_for("iuf.rulebook.example.com")).to eq(200)
    expect(status_for("unknown.rulebook.example.com:443")).to eq(200)
  end

  it "allows the committees domain and its subdomains" do
    expect(status_for("committees.unicycling-software.com")).to eq(200)
    expect(status_for("iuf.committees.unicycling-software.com")).to eq(200)
  end

  it "allows a private IP address, with or without a port, for the health check" do
    ["10.0.1.5", "10.0.1.5:3000", "172.31.20.7:3000", "192.168.1.2"].each do |host|
      expect(status_for(host)).to eq(200), "expected #{host} to be allowed"
    end
  end

  it "rejects a host that is not ours" do
    [
      "evil.example.org",
      "rulebook.example.com.evil.example.org",
      "evilrulebook.example.com",
      "203.0.113.9",
      "10.0.0.1.evil.example.org"
    ].each do |host|
      expect(status_for(host)).to eq(403), "expected #{host} to be rejected"
    end
  end

  it "rejects a good host with a junk X-Forwarded-Host" do
    expect(status_for("rulebook.example.com", "HTTP_X_FORWARDED_HOST" => "${jndi:x}")).to eq(403)
  end

  it "ignores the Forwarded header, so it can't replace a good host" do
    request = Rack::Request.new("HTTP_HOST" => "rulebook.example.com", "HTTP_FORWARDED" => "host=evil.example.org")

    expect(request.host).to eq("rulebook.example.com")
  end

  it "checks nothing without a domain" do
    expect(AllowedHosts.for(nil)).to eq([])
    expect(AllowedHosts.for("")).to eq([])
  end

  it "ignores a port in the domain" do
    expect(AllowedHosts.for("localhost:9292")).to include(".localhost")
  end
end
