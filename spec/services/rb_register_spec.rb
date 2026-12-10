# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

service = 'rb-register'
service_status = command("systemctl is-enabled #{service}").stdout.strip
packages = %w[rb-register]

describe "Checking packages for #{service}..." do
  packages.each do |package|
    describe package(package) do
      before do
        skip("#{package} is not installed, skipping...") unless package(package).installed?
      end

      it 'is expected to be installed' do
        expect(package(package).installed?).to be true
      end
    end
  end
end

if service_status == 'enabled'
  describe "Checking #{service_status} service for #{service}..." do
    describe service(service) do
      it { should be_enabled }
      it { should be_running }
    end
  end
end

if service_status == 'disabled'
  describe "Checking #{service_status} service for #{service}..." do
    describe service(service) do
      it { should_not be_enabled }
      it { should_not be_running }
    end
  end
end

init_conf = '/etc/redborder/rb_init_conf.yml'
registration_mode = command("awk '/^registration_mode:/ {print $2}' #{init_conf}").stdout.strip
cdomain = command("awk '/^cdomain:/ {print $2}' #{init_conf}").stdout.strip
cdomain = 'redborder.cluster' if cdomain.empty?

if registration_mode == 'proxy'
  describe "Checking for config files and setup of #{service}" do
    describe file('/etc/rb-uuid') do
      it { should exist }
    end

    describe file('/etc/sysconfig/rb-register') do
      it { should exist }
    end
  end
else
  # Manager mode (rb_associate_sensor.rb from rb_init_conf): no rb-register nor /etc/rb-uuid
  describe "Checking association to the manager (registration mode: #{registration_mode})" do
    describe file('/etc/hosts') do
      its(:content) { should match(/\serchef\.service\.#{Regexp.escape(cdomain)}\s/) }
    end

    describe file('/etc/chef/client.rb') do
      its(:content) do
        should match(%r{^chef_server_url\s+["']https://erchef\.service\.#{Regexp.escape(cdomain)}/organizations/redborder["']})
      end
    end

    describe file('/etc/chef/client.pem') do
      it { should exist }
    end

    describe file('/var/log/rb-register/finish.log') do
      its(:content) { should match(/finished rb_register_finish/) }
    end
  end
end
