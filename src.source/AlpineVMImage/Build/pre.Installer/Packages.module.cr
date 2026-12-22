private def apk_add(packages)
  args = ["--no-progress", "add", "--root", @root]
  args += ["--arch", @config.alpine.arch]
  System::Command.run!(@config.apk, args + packages, @log)
end

private def packages
  apk_add(["--initdb", "--update-cache", "alpine-base"])
  apk_add(["linux-#{@config.alpine.kernel}", "mkinitfs"])
  apk_add(["e2fsprogs"]) if @config.image.rootfs == "ext4"
  apk_add(["dosfstools"]) if @config.image.boot_mode == "UEFI"
  apk_add(["syslinux"]) if @config.image.boot_mode == "BIOS"
  apk_add(@config.alpine.packages) unless @config.alpine.packages.empty?
end
