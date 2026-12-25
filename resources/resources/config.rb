# Cookbook:: rb-reputation
# Resource:: config

actions :add, :remove
default_action :add

# memory is kept for the callers; the Go service does not need a heap size
attribute :memory, kind_of: Integer, default: 524288
attribute :config_dir, kind_of: String, default: '/etc/redborder-reputation'
attribute :name, kind_of: String, default: 'localhost'
attribute :ip, kind_of: String, default: '127.0.0.1'
attribute :aerospike_ips, kind_of: Array, default: []
attribute :port, kind_of: Integer, default: 7777
