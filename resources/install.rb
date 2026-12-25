# frozen_string_literal: true

require 'digest'
require 'rubygems/dependency_installer'
require 'rubygems/package'

provides :htpasswd_install
unified_mode true
default_action :install

property :gem_version, String, callbacks: {
  'must be an exact version' => ->(value) { Gem::Version.correct?(value) },
}
property :gem_source, String
property :gem_file, String
property :gem_checksum, String, callbacks: {
  'must be a SHA-256 checksum' => ->(value) { value.match?(/\A[0-9a-fA-F]{64}\z/) },
}
property :install_build_tools, [true, false], default: true

action :install do
  if new_resource.gem_file && new_resource.gem_source
    raise ArgumentError, 'Specify either gem_file or gem_source'
  end
  if new_resource.gem_file.nil? != new_resource.gem_checksum.nil?
    raise ArgumentError, 'gem_file and gem_checksum must be specified together'
  end

  if new_resource.gem_file
    path = new_resource.gem_file
    expected = new_resource.gem_checksum.downcase
    raise ArgumentError, 'gem_file must be an absolute path' unless path.start_with?('/')
    raise ArgumentError, 'HTAuth gem checksum mismatch' unless Digest::SHA256.file(path).hexdigest == expected

    specification = Gem::Package.new(path).spec
    unless specification.name == 'htauth' && (!new_resource.gem_version || specification.version.to_s == new_resource.gem_version)
      raise ArgumentError, 'Local gem must contain the selected HTAuth version'
    end
  end

  build_essential 'htpasswd gem dependencies' if new_resource.install_build_tools

  if specification
    if Gem::Specification.find_all_by_name('htauth', specification.version.to_s).empty?
      converge_by("install local HTAuth gem #{specification.version}") do
        Gem::DependencyInstaller.new(domain: :local).install(path)
        Gem::Specification.reset
      end
    end
  else
    chef_gem 'htauth' do
      compile_time false
      version new_resource.gem_version if new_resource.gem_version
      if new_resource.gem_source
        source new_resource.gem_source
        include_default_source false
      end
      action :install
    end
  end
end
