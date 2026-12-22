private def bios
  path = File.join(@root, "etc/update-extlinux.conf")
  data = File.read(path)
  data = data.gsub(/^#?\s*root=.*/, "root=UUID=#{@uuid}")
  data = data.gsub(/^#?\s*default=.*/, "default=#{@config.alpine.kernel}")
  File.write(path, data)
  System::Command.run!("chroot",
    [@root, "extlinux", "--install", "/boot"], @log)
  System::Command.run!("chroot", [@root, "update-extlinux"], @log)
end
