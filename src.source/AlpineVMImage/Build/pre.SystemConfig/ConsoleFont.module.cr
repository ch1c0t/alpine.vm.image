private def console_font
  return unless font = @config.alpine.console_font
  source = File.join(@root,
    "usr/share/consolefonts/#{font}.psf.gz")
  raise Exception.new("Console font is missing: #{source}") unless
    File.file?(source)
  config = File.join(@root, "etc/conf.d/consolefont")
  FileUtils.mkdir_p(File.dirname(config))
  File.write(config, "consolefont=\"#{font}\"\n")
end
