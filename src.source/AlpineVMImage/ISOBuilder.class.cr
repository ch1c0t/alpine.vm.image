include Container
include BuildScript
include RepositoryArguments
include Output
include Runtime
include Native

def initialize(
  @config : Config,
  @run_dir : String,
  @log : IO
)
end

def run : Nil
  runtime = selected_runtime
  output = Host::Paths.expand(@config.iso.not_nil!.output_dir)
  FileUtils.mkdir_p(output)
  ISOScripts.new(@config).write(@run_dir)
  write_build_script(runtime == "docker")
  runtime == "docker" ? run_container(output) : run_native(output)
  verify_output(output)
end

private def write_build_script(install_tools : Bool) : Nil
  path = File.join(@run_dir, "build.sh")
  File.write(path, build_script(install_tools))
  File.chmod(path, 0o755)
end
