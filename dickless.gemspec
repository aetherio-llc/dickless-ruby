Gem::Specification.new do |s|
  s.name        = "dickless"
  s.version     = "0.1.0"
  s.summary     = "Official Ruby SDK for the dickless.io API platform"
  s.description = "Ruby client for the dickless.io unified API platform — content moderation, PII redaction, AI gateway, prompt sanitization, URL shortening, and more."
  s.authors     = ["Aetherio LLC"]
  s.email       = "hello@aetherio.co"
  s.homepage    = "https://github.com/aetherio-llc/dickless-ruby"
  s.license     = "MIT"
  s.required_ruby_version = ">= 3.0"
  s.files       = Dir["lib/**/*", "README.md", "LICENSE"]
  s.add_dependency "json", "~> 2.0"
end
