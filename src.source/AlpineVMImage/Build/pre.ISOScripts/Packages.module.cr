def guest_agent? : Bool
  @config.alpine.services.values.any? do |names|
    names.includes?("qemu-guest-agent")
  end
end

def packages : Array(String)
  values = @config.alpine.packages.dup
  if guest_agent?
    values.concat(["qemu-guest-agent", "qemu-guest-agent-openrc"])
  end
  values.uniq
end
