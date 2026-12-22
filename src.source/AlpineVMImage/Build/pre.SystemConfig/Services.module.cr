private def services
  %w(sysinit boot shutdown).each do |name|
    FileUtils.mkdir_p(File.join(@root, "etc/runlevels", name))
  end
  add("sysinit", %w(devfs dmesg mdev hwdrivers))
  add("boot", %w(modules hwclock swap hostname sysctl bootmisc syslog))
  add("shutdown", %w(killprocs savecache mount-ro))
  seed = File.join(@root, "etc/init.d/seedrng")
  add("boot", %w(seedrng)) if File.exists?(seed)
  enable_configured_services
end

private def add(level, names)
  names.each do |name|
    init = File.join(@root, "etc/init.d", name)
    next unless File.exists?(init)
    link = File.join(@root, "etc/runlevels", level, name)
    File.symlink("/etc/init.d/#{name}", link) unless File.exists?(link)
  end
end
