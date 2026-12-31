source 'https://rubygems.org'

gemspec

# Optional server dependencies; gem consumers only install the SDK dependencies.
group :mcp do
  gem 'mcp', '~> 1.15'
  gem 'puma', '~> 8.2'
  gem 'rack', '~> 3.2'
end

# The MCP transport spec runs a fake Lunch Money API on WEBrick.
group :test do
  gem 'webrick', '~> 1.9'
end
