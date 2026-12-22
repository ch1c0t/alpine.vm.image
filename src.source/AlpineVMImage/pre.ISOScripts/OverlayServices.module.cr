private def overlay_services(io)
  services = {
    "sysinit"  => %w(devfs dmesg mdev hwdrivers modloop),
    "boot"     => %w(hwclock modules sysctl hostname bootmisc syslog),
    "shutdown" => %w(mount-ro killprocs savecache),
  }
  services.each do |level, names|
    names.each { |name| io << "rc_add #{name} #{level}\n" }
  end
  @config.alpine.services.each do |level, names|
    names.each { |name| io << "rc_add #{name} #{level}\n" }
  end
end
