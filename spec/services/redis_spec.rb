# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

# Local reputation cache and quarantine list of the mail filter

describe package('redis') do
  it { should be_installed }
end

describe service('redis') do
  it { should be_enabled }
  it { should be_running }
end

describe port(6379) do
  it { should be_listening.on('127.0.0.1') }
  it { should_not be_listening.on('0.0.0.0') }
end

# noeviction (cookbook-rb-mailgateway): the quarantine records have no TTL, and
# evicting one left its mail in the spool, out of the list and of the daily timeout
describe command('redis-cli config get maxmemory-policy') do
  its(:stdout) { should include('noeviction') }
end

describe command('redis-cli config get maxmemory') do
  its(:stdout) { should_not match(/^0$/) }
end
