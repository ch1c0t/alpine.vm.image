def close(log)
  if path = @boot
    Host::Command.run!("umount", [path], log)
  end
  Host::Command.run!("umount", [@root], log)
end
