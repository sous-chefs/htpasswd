# frozen_string_literal: true

default_action :add
provides :htpasswd
unified_mode true

property :file, String, name_property: true
property :user, String, required: true
property :password, String, required: [:add, :overwrite, :update], sensitive: true
property :type, String,
         equal_to: %w(md5 bcrypt sha1 plaintext crypt),
         default: 'md5'
property :mode, String, default: '0640'
property :owner, [String, Integer]
property :group, [String, Integer]
property :create_parent, [true, false], default: false
property :parent_mode, String, default: '0750'
property :require_existing, [true, false], default: false
property :create_only, [true, false], default: false
property :protect_last_user, [true, false], default: false
property :manage_htauth, [true, false], default: true

action_class do
  include Htpasswd::Cookbook::Helpers
end

action :add do
  prepare_destination(new_resource, create: true)
  htpasswd_install 'htauth' if new_resource.manage_htauth

  require_htauth unless new_resource.manage_htauth

  helper = self
  htpasswd_resource = new_resource

  ruby_block "add htpasswd user #{new_resource.user} to #{new_resource.file}" do
    block do
      if ::File.exist?(htpasswd_resource.file)
        helper.send(:htpasswd_add, htpasswd_resource)
      else
        helper.send(:htpasswd_create, htpasswd_resource)
      end
    end
    not_if do
      if htpasswd_resource.create_only
        helper.send(:htpasswd_user_exists?, htpasswd_resource)
      else
        helper.send(:htpasswd_user_set?, htpasswd_resource)
      end
    end
  end

  fix_perms(new_resource)
end

action :overwrite do
  prepare_destination(new_resource, create: true)
  htpasswd_install 'htauth' if new_resource.manage_htauth

  require_htauth unless new_resource.manage_htauth

  helper = self
  htpasswd_resource = new_resource

  ruby_block "overwrite htpasswd file #{new_resource.file} with user #{new_resource.user}" do
    block do
      helper.send(:htpasswd_create, htpasswd_resource)
    end
    not_if { helper.send(:htpasswd_overwrite_satisfied?, htpasswd_resource) }
  end

  fix_perms(new_resource)
end

action :update do
  prepare_destination(new_resource, create: false)
  htpasswd_install 'htauth' if new_resource.manage_htauth

  require_htauth unless new_resource.manage_htauth

  helper = self
  htpasswd_resource = new_resource

  ruby_block "update htpasswd user #{new_resource.user} in #{new_resource.file}" do
    block do
      helper.send(:htpasswd_update, htpasswd_resource)
    end
    not_if { helper.send(:htpasswd_user_set?, htpasswd_resource) }
  end

  fix_perms(new_resource)
end

action :delete do
  prepare_destination(new_resource, create: false)
  htpasswd_install 'htauth' if new_resource.manage_htauth

  require_htauth unless new_resource.manage_htauth

  helper = self
  htpasswd_resource = new_resource

  ruby_block "delete htpasswd user #{new_resource.user} from #{new_resource.file}" do
    block do
      helper.send(:htpasswd_delete, htpasswd_resource)
    end
    only_if { helper.send(:htpasswd_user_exists?, htpasswd_resource) }
  end

  fix_perms(new_resource, only_when_present: true)
end
