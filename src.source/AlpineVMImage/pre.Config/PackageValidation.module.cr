private def validate_packages! : Nil
  raise ArgumentError.new("APK command is empty") if apk.strip.empty?
  raise ArgumentError.new("invalid package name") if
    alpine.packages.any? { |name| name.strip.empty? }
end
