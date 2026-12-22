private def enable_configured_services
  @config.alpine.services.each do |level, names|
    enable(level, names)
  end
  enable("boot", ["consolefont"]) if @config.alpine.console_font
end

private def enable(level, names)
  names.each do |name|
    init = File.join(@root, "etc/init.d", name)
    raise Exception.new("OpenRC service is missing: #{name}") unless
      File.file?(init)
    link = File.join(@root, "etc/runlevels", level, name)
    FileUtils.mkdir_p(File.dirname(link))
    File.symlink("/etc/init.d/#{name}", link) unless
      File.symlink?(link) || File.exists?(link)
  end
end
