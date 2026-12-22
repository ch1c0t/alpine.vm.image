def build(path : String) : Nil
  config = Config.from_yaml(File.read(path))
  config.validate!
  run_dir = Host::RunDirectory.new(config.state_dir)
  FileUtils.cp(path, File.join(run_dir.path, "config.yml"))
  report = File.join(run_dir.path, "report.json")
  File.write(report, {"status" => "running"}.to_json)
  puts run_dir.path
  STDOUT.flush
  begin
    File.open(File.join(run_dir.path, "build.log"), "w") do |log|
      if config.iso
        ISOBuilder.new(config, run_dir.path, log).run
      else
        AlpineVMImage::Build::Runner.new(config, run_dir.path, log).run
      end
    end
    File.write(report, {"status" => "success"}.to_json)
    puts "Build completed."
  rescue error
    message = error.message || error.to_s
    File.write(report, {"status" => "failed", "error" => message}.to_json)
    raise error
  end
end
