include Packages
include Profile
include Overlay
include OverlayHeader
include OverlayWorld
include OverlayServices
include GuestAgent

def initialize(@config : Config)
end

def write(directory : String) : Nil
  profile = File.join(directory, "mkimg.alpinevmimage.sh")
  overlay = File.join(directory, "genapkovl-alpinevmimage.sh")
  File.write(profile, profile_script)
  File.write(overlay, overlay_script)
  File.chmod(profile, 0o755)
  File.chmod(overlay, 0o755)
end
