# frozen_string_literal: true

lib_dir = File.exist?(File.join(Dir.pwd, "lib")) ? File.join(Dir.pwd, "lib") : File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib_dir) unless $LOAD_PATH.include?(lib_dir)

require "application"

if __FILE__ == $PROGRAM_NAME
  app = Application.new
  app.run
end
