# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

# The webui manages the quarantine through redborder-hub and this satellite

describe package('redborder-satellite') do
  it { should be_installed }
end

describe service('redborder-satellite') do
  it { should be_enabled }
  it { should be_running }
end

describe file('/etc/redborder-satellite/satellite.json') do
  it { should be_file }
  it { should_not be_readable.by('others') }
  %w(mail_quarantine_list mail_quarantine_release mail_quarantine_drop).each do |cmd|
    its(:content) { should include("\"#{cmd}\"") }
  end
end

describe command('journalctl -u redborder-satellite --no-pager -n 200') do
  its(:stdout) { should include('Connected successfully to Hub') }
end
