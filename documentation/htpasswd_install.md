# htpasswd_install

Install HTAuth in Chef Ruby without managing any password files. Use
`gem_version` for an exact version or `gem_source` for an exclusive internal
RubyGems source. For offline installation, supply an absolute `gem_file` and
its `gem_checksum` (SHA-256). Install runtime dependencies in Chef Ruby before
using the local gem. Set `install_build_tools false` when the image already
has the build tools or only uses staged binaries.

After preparing the runtime, set `manage_htauth false` on account resources
to use the installed gem.
