# frozen_string_literal: true

file = '/tmp/htpass_test'

htpasswd file do
  user 'foo'
  password 'bar'
end

htpasswd file do
  user 'jane'
  password '$apr1$PsW9V1Ij$lDqu.ixfvbG5hRN27c5Xn/'
  type 'plaintext'
end

htpasswd file do
  user 'admin'
  action :delete
end

htpasswd '/tmp/htpasswd-managed/credentials' do
  user 'test-user'
  password 'fixture'
  owner 'root'
  group 'root'
  create_parent true
  parent_mode '0710'
  mode '0600'
end

htpasswd '/tmp/htpasswd-account-mode' do
  user 'test-user'
  password 'first'
  type 'plaintext'
  create_only true
end

htpasswd '/tmp/htpasswd-account-mode' do
  user 'test-user'
  password 'updated'
  type 'plaintext'
  action :update
end
