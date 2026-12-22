include ImageValidation
include PackageValidation
include ServicesValidation
include ISOValidation

def validate!
  validate_image!
  validate_packages!
  validate_services!
  validate_font!
  validate_iso!
  self
end
