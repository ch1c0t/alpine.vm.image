private def bios
  path = File.join(@root, "etc/update-extlinux.conf")
  data = File.read(path)
  data = data.lines.map do |line|
    case line
    when /^#?\s*root=/
      "root=UUID=#{@uuid}\n"
    when /^#?\s*default=/
      "default=#{@config.alpine.kernel}\n"
    else
      "#{line}\n"
    end
  end.join
  File.write(path, serial_console(data))
  Host::Command.run!("chroot",
    [@root, "extlinux", "--install", "/boot"], @log)
  Host::Command.run!("chroot", [@root, "update-extlinux"], @log)
  install_gpt_mbr if @config.image.partition
end

private def install_gpt_mbr
  source = File.join(@root, "usr/share/syslinux/gptmbr.bin")
  args = ["if=#{source}", "of=#{@device}", "bs=440", "count=1"]
  args << "conv=notrunc"
  Host::Command.run!("dd", args, @log)
  Host::Command.run!("sync", [] of String, @log)
end
