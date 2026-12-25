# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

# Postfix receives the mail of the relay domains and passes it through the
# rb_filter content filter of redborder-mailgateway (cookbook-rb-mailgateway)

describe package('postfix') do
  it { should be_installed }
end

describe service('postfix') do
  it { should be_enabled }
  it { should be_running }
end

describe port(25) do
  it { should be_listening.with('tcp') }
end

describe command('firewall-cmd --zone=public --list-ports') do
  its(:stdout) { should match(%r{\b25/tcp\b}) }
end

describe command('postfix check') do
  its(:exit_status) { should eq 0 }
end

describe command('postconf -h smtpd_relay_restrictions') do
  its(:stdout) { should include('reject_unauth_destination') }
end

# Domain names, or empty: a gateway has no relay domain until one is set in the
# webui (malware settings, Mail Gateway), and then accepts no mail. The tests of
# reject_unauth_destination and mynetworks check it is never an open relay
describe command('postconf -h relay_domains') do
  its(:stdout) { should match(/\A\s*(?:[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:[\s,]+|\z))*\z/i) }
end

describe command('postconf -P smtp/inet/content_filter') do
  its(:stdout) { should include('content_filter = rb_filter:dummy') }
end

describe command('postconf -M rb_filter/unix') do
  its(:stdout) { should include('pipe') }
  its(:stdout) { should include('user=rb_filter') }
  its(:stdout) { should include('/usr/lib/redborder/bin/rb_mail_filter.sh') }
end

describe file('/etc/systemd/system/postfix.service.d/20-rb-mailgateway.conf') do
  it { should be_file }
  its(:content) { should match(/^Restart=on-failure$/) }
end

# Not an open relay: only the gateway itself is trusted, any other client can
# only send to the relay domains
describe command('postconf -h mynetworks_style') do
  its(:stdout) { should eq "host\n" }
end

describe command('postconf -h smtpd_relay_restrictions') do
  its(:stdout) { should match(/permit_mynetworks,\s*reject_unauth_destination/) }
end
