class CLI
  def self.run(args : Array(String) = ARGV.dup)
    unless args.size == 1
      STDERR.puts "Usage: alpine.vm.image config.yml"
      exit 1
    end
    config = Config.from_yaml(File.read(args[0]))
    config.validate!
    run_dir = System::RunDirectory.new(config.state_dir)
    FileUtils.cp(args[0], File.join(run_dir.path, "config.yml"))
    log_path = File.join(run_dir.path, "build.log")
    File.open(log_path, "w") do |log|
      Build::Runner.new(config, run_dir.path, log).run
    end
    File.write(File.join(run_dir.path, "report.json"),
      "{\"status\":\"success\"}\n")
    puts run_dir.path
  rescue ex
    STDERR.puts "alpine.vm.image: #{ex.message}"
    exit 1
  end
end
