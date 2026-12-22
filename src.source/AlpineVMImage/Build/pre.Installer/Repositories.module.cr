private def repositories
  dir = File.join(@root, "etc/apk")
  keys = File.join(dir, "keys")
  FileUtils.mkdir_p(keys)
  source = System::Paths.expand(@config.keys_dir)
  files = Dir.glob(File.join(source, "*"))
  if files.empty?
    raise System::Error.new("No APK keys in #{source}")
  end
  files.each { |key| FileUtils.cp(key, keys) }
  path = File.join(dir, "repositories")
  if source = @config.alpine.repositories_file
    FileUtils.cp(source, path)
  else
    base = "#{@config.alpine.mirror}/#{@config.alpine.branch}"
    text = "#{base}/main\n"
    text += "#{base}/community\n"
    File.write(path, text)
  end
end
