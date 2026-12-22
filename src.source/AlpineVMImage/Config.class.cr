include YAML::Serializable
include Validate

property image : ImageConfig = ImageConfig.new
property alpine : AlpineConfig = AlpineConfig.new
property apk : String = "apk"
property keys_dir : String = "/etc/apk/keys"
property state_dir : String = "~/.local/state/alpine.vm.image/runs"

def initialize
  @image = ImageConfig.new
  @alpine = AlpineConfig.new
  @apk = "apk"
  @keys_dir = "/etc/apk/keys"
  @state_dir = "~/.local/state/alpine.vm.image/runs"
end
