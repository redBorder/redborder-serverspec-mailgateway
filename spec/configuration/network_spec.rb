# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

# The interfaces configured by the setup wizard (rb_init_conf.yml), whatever
# their names (ens160 in VMware, ens18 in Proxmox, ...)
init_conf = '/etc/redborder/rb_init_conf.yml'
devices = command("awk '/^ *device:/ {print $2}' #{init_conf} 2>/dev/null").stdout.split
devices = devices.map { |d| d.delete(%q('")) }.uniq
management = command("awk '/^ *management_interface:/ {print $2}' #{init_conf} 2>/dev/null").stdout.strip.delete(%q('"))

describe 'Network interfaces of rb_init_conf.yml' do
  it 'has at least one interface' do
    expect(devices).not_to be_empty
  end
end

devices.each do |device|
  describe interface(device) do
    it { should exist }
  end
end

unless management.empty?
  describe interface(management) do
    it { should exist }
  end
end
