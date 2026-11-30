# frozen_string_literal: true

lib_dir = File.exist?(File.join(Dir.pwd, "lib")) ? File.join(Dir.pwd, "lib") : File.expand_path("../lib", __dir__)
$LOAD_PATH.unshift(lib_dir) unless $LOAD_PATH.include?(lib_dir)

require "minitest/autorun"

# Lightweight stub HTTP response for offline Decision API tests (no monkey patching).
FakeHTTPResponse = Struct.new(:code, :body, keyword_init: true)

# Lightweight stub HTTP client injected into DecisionClient subclasses for offline tests.
class FakeHTTP
  attr_reader :captured_requests

  def initialize(response: nil, error: nil)
    @response = response
    @error = error
    @captured_requests = []
  end

  def start(host, port, use_ssl:, open_timeout:, read_timeout:)
    raise @error if @error

    http_session = Session.new(@response, @captured_requests, host, port, use_ssl, open_timeout, read_timeout)
    yield http_session
  end

  class Session
    def initialize(response, captured_requests, host, port, use_ssl, open_timeout, read_timeout)
      @response = response
      @captured_requests = captured_requests
      @connection_meta = {
        host: host,
        port: port,
        use_ssl: use_ssl,
        open_timeout: open_timeout,
        read_timeout: read_timeout
      }
    end

    def request(req)
      @captured_requests << {
        meta: @connection_meta,
        path: req.path,
        method: req.method,
        headers: req.to_hash,
        body: req.body
      }
      @response
    end
  end
end
