private def validate_services! : Nil
  invalid = alpine.services.any? do |level, names|
    !level.matches?(/\A[a-zA-Z0-9_-]+\z/) ||
      names.any? { |name| !name.matches?(/\A[a-zA-Z0-9_-]+\z/) }
  end
  raise ArgumentError.new("invalid OpenRC services") if invalid
end

private def validate_font! : Nil
  if font = alpine.console_font
    raise ArgumentError.new("invalid console font") unless
      font.matches?(/\A[a-zA-Z0-9_-]+\z/)
  end
end
