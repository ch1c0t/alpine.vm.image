include YAML::Serializable
include Validate

property tag : String = "v3.25.1"
property output_dir : String = "~/Downloads/ISOs"
property filename : String = "alpine-custom.iso"
property profile : String = "virt"
property aports_repository : String =
  "https://gitlab.alpinelinux.org/alpine/aports.git"
property aports_branch : String = "3.25-stable"
property container_image : String = "alpine:3.25"
property runtime : String = "auto"
property checksum : Bool = true
