#!/usr/bin/env ruby

require "fileutils"
require "json"
require "securerandom"
require "socket"
require "timeout"
require "tmpdir"
require "yaml"

def qemu_command(config, image, socket, vars)
  qemu = config.fetch("qemu")
  command = [qemu.fetch("binary"), "-machine", qemu.fetch("machine")]
  command += ["-m", qemu.fetch("memory"), "-smp", qemu.fetch("cpus").to_s]
  command += %w(-display none -monitor none -serial none -no-reboot)
  command += ["-boot", "order=c"]
  command += firmware_args(qemu, image, vars)
  drive = "file=#{image.fetch("path")},format=#{qemu.fetch("image_format")}"
  command += ["-drive", "#{drive},if=#{image.fetch("disk_interface")}"]
  command += ["-chardev", "socket,path=#{socket},server=on,wait=off,id=qga0"]
  command += ["-device", "virtio-serial-pci"]
  port = config.fetch("guest_agent").fetch("port")
  command += ["-device", "virtserialport,chardev=qga0,name=#{port}"]
  command
end

def firmware_args(qemu, image, vars)
  return [] unless image.fetch("firmware") == "uefi"
  firmware = qemu.fetch("uefi_firmware")
  code = firmware.fetch("code")
  template = firmware.fetch("vars")
  raise "Missing UEFI firmware: #{code}" unless File.file?(code)
  raise "Missing UEFI variables: #{template}" unless File.file?(template)
  FileUtils.cp(template, vars)
  args = ["-drive", "if=pflash,format=raw,unit=0,readonly=on,file=#{code}"]
  args + ["-drive", "if=pflash,format=raw,unit=1,file=#{vars}"]
end

def read_sync(socket, id, timeout)
  buffer = +"".b
  synced = false
  Timeout.timeout(timeout) do
    loop do
      chunk = socket.readpartial(4096)
      unless synced
        marker = chunk.index("\xff".b)
        next unless marker
        chunk = chunk.byteslice(marker + 1, chunk.bytesize - marker - 1)
        synced = true
      end
      buffer << chunk
      newline = buffer.index("\n".b)
      next unless newline
      line = buffer.byteslice(0, newline)
      buffer = buffer.byteslice(newline + 1, buffer.bytesize - newline - 1)
      response = JSON.parse(line)
      return if response["return"] == id
    end
  end
end

def guest_ping(socket, agent, timeout)
  id = SecureRandom.random_number(2**62)
  socket.write("\xff".b)
  request = {"execute" => agent.fetch("sync_command"),
             "arguments" => {"id" => id}}
  socket.write(JSON.generate(request) + "\n")
  read_sync(socket, id, timeout)
  socket.write(JSON.generate("execute" => agent.fetch("command")) + "\n")
  raw = Timeout.timeout(timeout) { socket.gets }
  raise "Guest agent closed the connection" unless raw
  response = JSON.parse(raw)
  raise "Guest agent returned an error: #{response["error"]}" if response["error"]
  raise "Guest agent returned no result" unless response.key?("return")
end

def wait_for_agent(path, pid, config)
  qemu = config.fetch("qemu")
  agent = config.fetch("guest_agent")
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) +
    qemu.fetch("boot_timeout_seconds")
  last_error = nil
  while Process.clock_gettime(Process::CLOCK_MONOTONIC) < deadline
    if Process.waitpid(pid, Process::WNOHANG)
      raise "QEMU exited before guest-ping succeeded"
    end
    begin
      UNIXSocket.open(path) do |socket|
        socket.binmode
        guest_ping(socket, agent, qemu.fetch("response_timeout_seconds"))
      end
      return
    rescue Errno::ENOENT, Errno::ECONNREFUSED, Errno::ECONNRESET,
           Errno::EPIPE, EOFError, Timeout::Error, JSON::ParserError => error
      last_error = error
    end
    sleep qemu.fetch("retry_interval_seconds")
  end
  raise "guest-ping timed out: #{last_error || "no response"}"
end

def stop_qemu(pid, timeout)
  Process.kill("TERM", -pid)
  Timeout.timeout(timeout) { Process.wait(pid) }
rescue Errno::ESRCH, Errno::ECHILD
  nil
rescue Timeout::Error
  Process.kill("KILL", -pid) rescue nil
  Process.wait(pid) rescue nil
end

config_path, scenario = ARGV
abort "Usage: test-guest-agent.rb CONFIG.yml SCENARIO" unless scenario
config = YAML.safe_load_file(config_path, aliases: false)
image = config.fetch("images").fetch(scenario)
abort "Image not found: #{image.fetch("path")}" unless File.file?(image.fetch("path"))

log_path = "ci-artifacts/qemu-guest-agent/#{scenario}.log"
FileUtils.mkdir_p(File.dirname(log_path))
Dir.mktmpdir("qga-test") do |directory|
  socket = File.join(directory, "qga.sock")
  vars = File.join(directory, "OVMF_VARS.fd")
  command = qemu_command(config, image, socket, vars)
  puts "Booting #{image.fetch("path")} with QEMU"
  File.open(log_path, "w") do |log|
    pid = Process.spawn(*command, out: log, err: log, pgroup: true)
    begin
      wait_for_agent(socket, pid, config)
      puts "QEMU guest agent responded to guest-ping"
    ensure
      stop_qemu(pid, config.fetch("qemu").fetch("shutdown_timeout_seconds"))
    end
  end
end
