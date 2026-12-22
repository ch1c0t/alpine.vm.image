def validate_iso!
  config = iso
  return unless config
  config.validate!
  invalid = alpine.packages.any? do |name|
    !name.matches?(/\A[A-Za-z0-9][A-Za-z0-9._+@=<>~-]*\z/)
  end
  raise ArgumentError.new("invalid ISO package name") if invalid
  raise ArgumentError.new("Alpine mirror must use HTTPS") unless
    alpine.mirror.matches?(/\Ahttps:\/\/[A-Za-z0-9._:\/-]+\z/)
  raise ArgumentError.new("invalid Alpine repository branch") unless
    alpine.branch.matches?(/\A[A-Za-z0-9._-]+\z/)
end
