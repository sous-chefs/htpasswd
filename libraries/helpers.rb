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

      def htpasswd_user_set?(resource)
        matching_password?(user_entry(resource), resource)
      end

      def htpasswd_overwrite_satisfied?(resource)
        file = existing_passwd_file(resource)
        return false unless file

        entries = passwd_entries(file)
        entries.one? && matching_password?(file.fetch(resource.user), resource)
      end

      def matching_password?(entry, resource)
        return false unless entry

        if resource.type == 'plaintext'
          resource.password == entry.digest
        else
          entry.authenticated?(resource.password)
        end
      end

      def htpasswd_create(new_resource)
        require_htauth
        pf = HTAuth::PasswdFile.new(new_resource.file, HTAuth::File::CREATE)
        pf.add(new_resource.user, new_resource.password, new_resource.type)
        publish(new_resource, pf.contents)
      end

      def htpasswd_add(new_resource)
        pf = existing_passwd_file(new_resource)
        set_passwd_user(pf, new_resource)
        publish(new_resource, pf.contents)
      end

      def htpasswd_delete(new_resource)
        pf = existing_passwd_file(new_resource)
        if new_resource.protect_last_user && passwd_entries(pf).none? { |entry| entry.user != new_resource.user }
          raise ArgumentError, 'Refusing to remove the final htpasswd account'
        end

        pf.delete(new_resource.user)
        publish(new_resource, pf.contents)
      end

      def htpasswd_update(resource)
        file = existing_passwd_file(resource)
        raise ArgumentError, 'The htpasswd account does not exist' unless file&.fetch(resource.user)

        set_passwd_user(file, resource)
        publish(resource, file.contents)
      end

      def set_passwd_user(file, resource)
        # HTAuth changes an existing plaintext entry to crypt when updating it.
        file.delete(resource.user) if resource.type == 'plaintext' && file.fetch(resource.user)
        file.add_or_update(resource.user, resource.password, resource.type)
      end

      def user_entry(resource)
        existing_passwd_file(resource)&.fetch(resource.user)
      end

      def existing_passwd_file(resource)
        return unless destination_stat(resource)

        require_htauth
        file = HTAuth::PasswdFile.new(resource.file)
        passwd_entries(file)
        file
      end

      def passwd_entries(file)
        file.contents.each_line.with_object([]) do |line, entries|
          next if line.strip.empty? || line.start_with?('#')

          entries << HTAuth::PasswdEntry.from_line(line)
        end
      end

      def require_htauth
        require 'htauth'
      rescue LoadError
        raise "Missing gem 'htauth'. The htpasswd resource installs it before managing files."
      end
    end
  end
end
