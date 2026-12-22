def self.run!(name, args, log : IO, input : String? = nil)
  status = if input
    Process.run(name, args, input: IO::Memory.new(input),
      output: log, error: log)
  else
    Process.run(name, args, output: log, error: log)
  end
  unless status.success?
    raise Exception.new("#{name} exited with #{status.exit_code}")
  end
end

def self.capture!(name, args) : String
  output = IO::Memory.new
  status = Process.run(name, args, output: output, error: STDERR)
  unless status.success?
    raise Exception.new("#{name} exited with #{status.exit_code}")
  end
  output.to_s.strip
end
