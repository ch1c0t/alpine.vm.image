private def build_script(install_tools : Bool) : String
  iso = @config.iso.not_nil!
  repositories = repository_arguments
  String.build do |io|
    io << "#!/bin/sh\nset -eu\n"
    io << "BUILD_DIR=\"$1\"\n"
    io << "OUTPUT_DIR=\"$2\"\n"
    io << "export HOME=\"$BUILD_DIR/home\"\n"
    io << "export ABUILD_USERDIR=\"$HOME/.abuild\"\n"
    io << "export ABUILD_USERCONF=\"$ABUILD_USERDIR/abuild.conf\"\n"
    io << "mkdir -p \"$ABUILD_USERDIR\"\n"
    io << "chmod 700 \"$ABUILD_USERDIR\"\n"
    if install_tools
      io << "apk add --no-cache alpine-sdk alpine-conf git "
      io << "grub-efi mtools squashfs-tools syslinux xorriso\n"
    end
    io << "abuild-keygen -a -n\n"
    io << ". \"$ABUILD_USERCONF\"\n"
    io << "chmod 600 \"$PACKAGER_PRIVKEY\"\n"
    io << "export PACKAGER_PRIVKEY\n"
    io << "git clone --depth 1 --branch '#{iso.aports_branch}' "
    io << "'#{iso.aports_repository}' \"$BUILD_DIR/aports\"\n"
    io << "cp \"$BUILD_DIR/mkimg.alpinevmimage.sh\" "
    io << "\"$BUILD_DIR/aports/scripts/\"\n"
    io << "cp \"$BUILD_DIR/genapkovl-alpinevmimage.sh\" "
    io << "\"$BUILD_DIR/aports/scripts/\"\n"
    io << "mkdir -p \"$BUILD_DIR/work\"\n"
    io << "cd \"$BUILD_DIR/aports\"\n"
    io << "export SOURCE_DATE_EPOCH=\"$(git log -1 --format=%ct)\"\n"
    io << "./scripts/mkimage.sh --tag '#{iso.tag}' "
    io << "--outdir \"$OUTPUT_DIR\" "
    io << "--workdir \"$BUILD_DIR/work\" "
    io << "--arch '#{@config.alpine.arch}' #{repositories} "
    io << "--profile alpinevmimage"
    io << " --checksum" if iso.checksum
    io << "\n"
  end
end
