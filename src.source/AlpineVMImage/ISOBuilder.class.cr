include Container
include BuildScript
include RepositoryArguments
include Output

def initialize(
  @config : Config,
  @run_dir : String,
  @log : IO
)
end

def run : Nil
  iso = @config.iso.not_nil!
  output = Host::Paths.expand(iso.output_dir)
  FileUtils.mkdir_p(output)
  ISOScripts.new(@config).write(@run_dir)
  write_build_script
  run_container(output)
  verify_output(output)
end
