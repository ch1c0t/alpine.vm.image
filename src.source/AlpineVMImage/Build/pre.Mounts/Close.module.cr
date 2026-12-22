def close(log)
  if path = @boot
    System::Command.run!("umount", [path], log)
  end
  System::Command.run!("umount", [@root], log)
end
