# Cookbook:: rb-reputation
# Provider:: config

include Reputation::Helpers

action :add do
  begin
    config_dir = new_resource.config_dir
    # The first run of a new aerospike node does not know its ips yet: use the local one
    aerospike_hosts = Array(new_resource.aerospike_ips).reject { |ip| ip.to_s.empty? }.first(5).map { |ip| "#{ip}:3000" }
    aerospike_hosts = ['127.0.0.1:3000'] if aerospike_hosts.empty?
    loaders = node['redborder']['manager']['loaders'] || {}
    proxy = node['redborder']['proxy'] || {}
    proxy_address = proxy['address'].to_s.empty? ? '' : "#{proxy['address']}:#{proxy['port']}"
    # Read before this run upgrades redborder-reputation: after an upgrade to
    # 1.2.0 the list of addresses is written in the next run
    listen = listen_addresses(new_resource.port)

    # The Java rb-reputation is replaced by redborder-reputation (same port and API)
    service 'rb-reputation' do
      action [:stop, :disable]
      only_if { ::File.exist?('/usr/lib/systemd/system/rb-reputation.service') }
    end

    dnf_package 'rb-reputation' do
      action :remove
    end

    dnf_package 'redborder-reputation' do
      action :upgrade
    end

    template "#{config_dir}/config.yml" do
      source 'redborder-reputation_config.yml.erb'
      owner 'root'
      group 'redborder-reputation'
      mode '0640'
      retries 2
      sensitive true
      cookbook 'rb-reputation'
      variables(listen: listen,
                aerospike_hosts: aerospike_hosts,
                virustotal_api_key: loaders['virustotal_api_key'].to_s,
                metadefender_api_key: loaders['metascan_api_key'].to_s,
                proxy: proxy_address)
      notifies :restart, 'service[redborder-reputation]', :delayed
    end

    template "#{config_dir}/weights.yml" do
      source 'redborder-reputation_weights.yml.erb'
      owner 'root'
      group 'redborder-reputation'
      mode '0640'
      retries 2
      cookbook 'rb-reputation'
      variables(scores: loaders['scores'] || {})
      notifies :reload, 'service[redborder-reputation]', :delayed
    end

    service 'redborder-reputation' do
      supports status: true, reload: true, restart: true
      action [:enable, :start]
    end

    Chef::Log.info('cookbook rb-reputation has been processed.')
  rescue => e
    Chef::Log.error(e.message)
  end
end

action :remove do
  begin
    %w(redborder-reputation rb-reputation).each do |s|
      service s do
        supports status: true, restart: true, start: true, enable: true, disable: true
        action [:disable, :stop]
        only_if { ::File.exist?("/usr/lib/systemd/system/#{s}.service") }
      end
    end
    Chef::Log.info('cookbook rb-reputation has been processed.')
  rescue => e
    Chef::Log.error(e.message)
  end
end
