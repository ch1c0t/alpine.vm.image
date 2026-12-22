extend Validate
extend Build

def self.run(args : Array(String) = ARGV.dup) : Nil
  if args.size == 2 && args[0] == "validate"
    validate(args[1])
  elsif args.size == 1
    build(args[0])
  else
    STDERR.puts "Usage: alpine.vm.image [validate] CONFIG.yml"
    exit 1
  end
rescue error
  STDERR.puts "alpine.vm.image: #{error.message}"
  exit 1
end
