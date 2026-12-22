require_relative "../../scripts/ci/qemu_guest_agent"

RSpec.describe QEMUGuestAgent do
  let(:config) { YAML.safe_load_file("ci/qemu-guest-agent.yml") }
  let(:image) { config.fetch("images").fetch("bios") }

  it "captures serial output when running headless" do
    args = described_class.qemu_command(
      config, image, "agent.sock", "vars.fd", "serial.log"
    )
    expect(args).to include("-serial", "file:serial.log")
    expect(args).to include("-display", "none")
  end

  it "enables a display when video recording is requested" do
    args = described_class.qemu_command(
      config, image, "agent.sock", "vars.fd", "serial.log", video: true
    )
    expect(args).to include("-display", "gtk,gl=off")
  end
end
