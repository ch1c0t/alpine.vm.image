private def run_container(output : String) : Nil
  iso = @config.iso.not_nil!
  args = ["run", "--rm", "--volume", "#{@run_dir}:/workspace"]
  args += ["--volume", "#{output}:/output", "--workdir", "/workspace"]
  args += [iso.container_image, "sh", "/workspace/build.sh"]
  Host::Command.run!("docker", args, @log)
end

private def write_build_script : Nil
  path = File.join(@run_dir, "build.sh")
  File.write(path, build_script)
  File.chmod(path, 0o755)
end

private def build_script : String
  iso = @config.iso.not_nil!
  repositories = repository_arguments
  String.build do |io|
    io << "#!/bin/sh\nset -eu\n"
    io << "apk add --no-cache alpine-sdk alpine-conf git "
    io << "grub-efi mtools squashfs-tools syslinux xorriso\n"
    io << "abuild-keygen -a -i -n\n"
    io << "git clone --depth 1 --branch '#{iso.aports_branch}' "
    io << "'#{iso.aports_repository}' aports\n"
    io << "cp mkimg.alpinevmimage.sh aports/scripts/\n"
    io << "cp genapkovl-alpinevmimage.sh aports/scripts/\n"
    io << "mkdir -p work\ncd aports\n"
    io << "export SOURCE_DATE_EPOCH=\"$(git log -1 --format=%ct)\"\n"
    io << "./scripts/mkimage.sh --tag '#{iso.tag}' "
    io << "--outdir /output --workdir /workspace/work "
    io << "--arch '#{@config.alpine.arch}' #{repositories} "
    io << "--profile alpinevmimage"
    io << " --checksum" if iso.checksum
    io << "\n"
  end
end

private def repository_arguments : String
  base = "#{@config.alpine.mirror}/#{@config.alpine.branch}"
  "--repository '#{base}/main' --repository '#{base}/community'"
end
