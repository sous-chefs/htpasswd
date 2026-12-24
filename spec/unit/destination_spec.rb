# frozen_string_literal: true

require 'tmpdir'
require_relative '../../libraries/helpers'

describe 'htpasswd destination' do
  subject(:helper) { Object.new.extend(Htpasswd::Cookbook::Helpers) }

  let(:resource_type) { Struct.new(:file, :owner, :group, :mode, :require_existing) }

  around do |example|
    Dir.mktmpdir do |directory|
      @path = File.join(directory, 'passwords')
      example.run
    end
  end

  let(:resource) { resource_type.new(@path, nil, nil, '0640', false) }

  it 'publishes complete content with the requested mode from creation' do
    helper.send(:publish, resource, "test:fixture\n")
    expect(File.stat(@path).mode & 0o777).to eq(0o640)
    expect(File.read(@path)).to eq("test:fixture\n")
  end

  it 'preserves the old file when publication fails' do
    File.write(@path, 'previous')
    allow(File).to receive(:rename).and_raise(Errno::EIO)
    expect { helper.send(:publish, resource, 'replacement') }.to raise_error(Errno::EIO)
    expect(File.read(@path)).to eq('previous')
    expect(Dir.children(File.dirname(@path))).to eq(['passwords'])
  end

  it 'rejects symlinks and directories' do
    File.symlink(File.join(File.dirname(@path), 'missing'), @path)
    expect { helper.send(:destination_stat, resource) }.to raise_error(ArgumentError, /regular file/)
    File.unlink(@path)
    Dir.mkdir(@path)
    expect { helper.send(:destination_stat, resource) }.to raise_error(ArgumentError, /regular file/)
  end

  it 'requires a pre-existing file when requested' do
    resource.require_existing = true
    expect { helper.send(:destination_stat, resource) }.to raise_error(Errno::ENOENT)
  end
end
