# frozen_string_literal: true

require 'etc'
require 'tempfile'

module Htpasswd
  module Cookbook
    module Helpers
      private

      def install_htauth_gem
        build_essential 'htpasswd gem dependencies' do
          action :install
        end

        chef_gem 'htauth' do
          compile_time false
          action :install
        end
      end

      def prepare_destination(resource, create:)
        destination_stat(resource)

        if create && resource.create_parent
          directory ::File.dirname(resource.file) do
            recursive true
            mode resource.parent_mode
            not_if { ::File.directory?(::File.dirname(resource.file)) }
          end
        end
      end

      def destination_stat(resource)
        stat = ::File.lstat(resource.file)
        raise ArgumentError, 'htpasswd destination must be a regular file' unless stat.file?

        stat
      rescue Errno::ENOENT
        raise if resource.require_existing

        nil
      end

      def fix_perms(resource, only_when_present: false)
        helper = self
        file resource.file do
          mode resource.mode
          owner resource.owner unless resource.owner.nil?
          group resource.group unless resource.group.nil?
          sensitive true
          only_if { helper.send(:destination_stat, resource) } if only_when_present
        end
      end

      def publish(resource, contents)
        stat = destination_stat(resource)
        uid = resource.owner.is_a?(String) ? Etc.getpwnam(resource.owner).uid : resource.owner
        gid = resource.group.is_a?(String) ? Etc.getgrnam(resource.group).gid : resource.group

        Tempfile.create('.htpasswd-', ::File.dirname(resource.file)) do |candidate|
          candidate.binmode
          candidate.write(contents)
          candidate.flush
          uid ||= stat&.uid
          gid ||= stat&.gid
          candidate.chown(uid || -1, gid || -1) if uid || gid
          candidate.chmod(Integer(resource.mode, 8))
          candidate.fsync
          ::File.rename(candidate.path, resource.file)
        end
      end

      def htpasswd_user_exists?(new_resource)
        !user_entry(new_resource).nil?
      end

      def htpasswd_user_set?(new_resource)
        return false if user_entry(new_resource).nil?
        if new_resource.type == 'plaintext'
          new_resource.password == user_entry(new_resource).digest
        else
          user_entry(new_resource).authenticated?(new_resource.password)
        end
      end

      def htpasswd_create(new_resource)
        require_htauth
        pf = HTAuth::PasswdFile.new(new_resource.file, HTAuth::File::CREATE)
        pf.add(new_resource.user, new_resource.password, new_resource.type)
        publish(new_resource, pf.contents)
      end

      def htpasswd_add(new_resource)
        require_htauth
        pf = HTAuth::PasswdFile.new(new_resource.file)
        pf.add_or_update(new_resource.user, new_resource.password, new_resource.type)
        publish(new_resource, pf.contents)
      end

      def htpasswd_delete(new_resource)
        require_htauth
        pf = HTAuth::PasswdFile.new(new_resource.file)
        pf.delete(new_resource.user)
        publish(new_resource, pf.contents)
      end

      def user_entry(new_resource)
        require_htauth
        HTAuth::PasswdFile.new(new_resource.file).fetch(new_resource.user)
      rescue StandardError
        nil
      end

      def require_htauth
        require 'htauth'
      rescue LoadError
        raise "Missing gem 'htauth'. The htpasswd resource installs it before managing files."
      end
    end
  end
end
