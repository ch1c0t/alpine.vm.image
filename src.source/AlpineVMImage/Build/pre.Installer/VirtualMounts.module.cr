private def virtual_mounts
  %w(proc dev sys).each do |name|
    target = File.join(@root, name)
    FileUtils.mkdir_p(target)
    source = name == "proc" ? "none" : "/#{name}"
    args = name == "proc" ? ["-t", "proc", source, target] :
      ["--bind", source, target]
    System::Command.run!("mount", args, @log)
    @virtual_mounted << target
  end
  FileUtils.cp("/etc/resolv.conf", File.join(@root, "etc/resolv.conf"))
end

private def unmount_virtual
  @virtual_mounted.reverse_each do |path|
    System::Command.run!("umount", [path], @log)
  end
end
