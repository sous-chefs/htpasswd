# frozen_string_literal: true

require 'spec_helper'

describe 'htpasswd_install' do
  platform 'ubuntu'
  step_into :htpasswd_install

  context 'with a pinned version and an exclusive mirror' do
    recipe do
      htpasswd_install 'htauth' do
        gem_version '3.0.0'
        gem_source 'https://gems.example.invalid'
        install_build_tools false
      end
    end

    it do
      is_expected.to install_chef_gem('htauth').with(
        version: '3.0.0', source: 'https://gems.example.invalid', include_default_source: false
      )
    end

    it { is_expected.not_to install_build_essential('htpasswd gem dependencies') }
  end

  context 'with a local gem' do
    recipe do
      htpasswd_install 'htauth' do
        gem_file File.expand_path(__FILE__)
        gem_checksum 'a' * 64
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /checksum mismatch/) }
  end

  context 'with conflicting sources' do
    recipe do
      htpasswd_install 'htauth' do
        gem_source 'https://gems.example.invalid'
        gem_file '/tmp/htauth.gem'
        gem_checksum 'a' * 64
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /either gem_file or gem_source/) }
  end
end
