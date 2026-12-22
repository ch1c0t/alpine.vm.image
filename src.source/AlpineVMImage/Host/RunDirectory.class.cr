getter path : String

def initialize(base : String)
  root = Paths.expand(base)
  FileUtils.mkdir_p(root)
  stamp = Time.utc.to_s("%Y%m%d-%H%M%S")
  @path = File.join(root, "#{stamp}-#{Process.pid}")
  suffix = 0
  while Dir.exists?(@path)
    suffix += 1
    @path = File.join(root, "#{stamp}-#{Process.pid}-#{suffix}")
  end
  Dir.mkdir(@path)
  latest = File.join(root, "latest")
  File.delete(latest) if File.symlink?(latest)
  File.symlink(@path, latest)
end
