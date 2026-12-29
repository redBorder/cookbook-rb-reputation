module Reputation
  module Helpers
    # redborder-reputation listens only in localhost and the sync network: the
    # managers (nginx, vortex) reach it by <manager>.<cdomain>, which resolves
    # to 127.0.0.1 in the manager itself and to its sync ip in the others, and
    # the mail gateways through nginx (443). The list needs redborder-reputation
    # 1.2.0; with an older one, or without a sync ip, it listens everywhere.
    LISTEN_LIST_VERSION = '1.2.0'.freeze

    def listen_addresses(port)
      sync_ip = node['ipaddress_sync'].to_s
      return ["0.0.0.0:#{port}"] if sync_ip.empty? || !listen_list_supported?

      ["127.0.0.1:#{port}", "#{sync_ip}:#{port}"].uniq
    end

    def listen_list_supported?
      cmd = Mixlib::ShellOut.new('rpm', '-q', '--qf', '%{VERSION}', 'redborder-reputation')
      cmd.run_command
      return false unless cmd.exitstatus == 0

      Gem::Version.new(cmd.stdout.strip) >= Gem::Version.new(LISTEN_LIST_VERSION)
    rescue ArgumentError
      false
    end
  end
end
