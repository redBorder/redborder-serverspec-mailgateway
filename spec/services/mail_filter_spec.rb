# frozen_string_literal: true

require 'spec_helper'
set :os, family: 'redhat', release: '9', arch: 'x86_64'

# Mail filter of redborder-mailgateway: rb_mail_filter.sh (postfix pipe),
# rb_mail_dissection, rb_mail_quarantine and rb_sync_mail_cache

describe package('redborder-mailgateway') do
  it { should be_installed }
end

describe user('rb_filter') do
  it { should exist }
  it { should belong_to_group 'rb_filter' }
  it { should have_login_shell '/sbin/nologin' }
end

%w(/var/spool/rb_mail_filter /var/log/rb_mail_gateway).each do |dir|
  describe file(dir) do
    it { should be_directory }
    it { should be_owned_by 'rb_filter' }
    it { should be_mode 750 }
  end

  # postfix_pipe_t can only write mail_spool_t
  describe command("ls -dZ #{dir}") do
    its(:stdout) { should include(':mail_spool_t:') }
  end
end

describe file('/etc/redborder/mailgateway.yml') do
  it { should be_file }
  it { should be_owned_by 'root' }
  it { should be_grouped_into 'rb_filter' }
  it { should be_mode 640 }
  its(:content) { should match(/^sensor_uuid: \S+/) }
  its(:content) { should match(%r{^http2k_url: https://http2k\.\S+/rbdata/\S+}) }
end

%w(rb_mail_filter.sh rb_mail_dissection rb_mail_quarantine rb_sync_mail_cache).each do |script|
  describe file("/usr/lib/redborder/bin/#{script}") do
    it { should exist }
    it { should be_executable }
  end
end

describe file('/usr/lib/redborder/lib/rb_mail_gateway.rb') do
  it { should be_file }
end

# As redborder-satellite runs it: with a clean environment
quarantine = 'env -i PATH=/usr/sbin:/usr/bin runuser -u rb_filter -- /usr/lib/redborder/bin/rb_mail_quarantine'

describe command("#{quarantine} --list --json") do
  its(:exit_status) { should eq 0 }
  its(:stdout) { should match(/\A\s*\[/) }
end

describe command(%(#{quarantine} --drop --json --mails "1; id")) do
  its(:stdout) { should_not include('uid=') }
end

describe service('rb-mail-quarantine-timeout.timer') do
  it { should be_enabled }
  it { should be_running }
end

describe file('/etc/systemd/system/rb-sync-mail-cache.timer') do
  it { should be_file }
end

describe file('/etc/logrotate.d/rb_mail_gateway') do
  it { should be_file }
  its(:content) { should include('/var/log/rb_mail_gateway/*.log') }
end
