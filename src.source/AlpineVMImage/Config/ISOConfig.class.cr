include YAML::Serializable

property tag : String = "v3.25.1"
property output_dir : String = "~/Downloads/ISOs"
property filename : String = "alpine-custom.iso"
property profile : String = "virt"
property aports_repository : String =
  "https://gitlab.alpinelinux.org/alpine/aports.git"
property aports_branch : String = "3.25-stable"
property container_image : String = "alpine:3.25"
property checksum : Bool = true

def initialize
  @tag = "v3.25.1"
  @output_dir = "~/Downloads/ISOs"
  @filename = "alpine-custom.iso"
  @profile = "virt"
  @aports_repository =
    "https://gitlab.alpinelinux.org/alpine/aports.git"
  @aports_branch = "3.25-stable"
  @container_image = "alpine:3.25"
  @checksum = true
end

def validate!
  raise ArgumentError.new("ISO output directory is empty") if
    output_dir.strip.empty?
  raise ArgumentError.new("invalid ISO filename") unless
    filename.matches?(/\A[A-Za-z0-9_.-]+\.iso\z/)
  raise ArgumentError.new("only the virt profile is supported") unless
    profile == "virt"
  raise ArgumentError.new("invalid Alpine release tag") unless
    tag.matches?(/\Av?[A-Za-z0-9._-]+\z/)
  raise ArgumentError.new("invalid aports branch") unless
    aports_branch.matches?(/\A[A-Za-z0-9._-]+\z/)
  raise ArgumentError.new("invalid aports repository") unless
    aports_repository.matches?(/\Ahttps:\/\/[A-Za-z0-9._:\/-]+\z/)
  raise ArgumentError.new("invalid container image") unless
    container_image.matches?(/\A[A-Za-z0-9][A-Za-z0-9._\/:@-]*\z/)
end
