# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "timeout"
require "uri"
require_relative "decision_outcome"

# Provider-agnostic Decision API interface and shared HTTP/latency execution helpers.
class DecisionClient
  DEFAULT_PROVIDER = "typesafe"
  DEFAULT_TIMEOUT_SECONDS = 10

  def self.from_env(env: ENV, http_client: Net::HTTP)
    provider = env.fetch("DECISION_PROVIDER", DEFAULT_PROVIDER).to_s.strip.downcase
    timeout = Integer(env.fetch("DECISION_TIMEOUT", DEFAULT_TIMEOUT_SECONDS))

    case provider
    when "typesafe"
      require_relative "typesafe_client"
      TypeSafeClient.new(
        api_key: fetch_optional_env(env, "JEV_API_KEY"),
        model: env.fetch("JEV_MODEL", TypeSafeClient::DEFAULT_MODEL),
        timeout: timeout,
        http_client: http_client
      )
    when "openrouter"
      require_relative "openrouter_client"
      OpenRouterClient.new(
        api_key: fetch_optional_env(env, "OPENROUTER_API_KEY"),
        model: env.fetch("OPENROUTER_MODEL", OpenRouterClient::DEFAULT_MODEL),
        timeout: timeout,
        http_client: http_client
      )
    when "gemini"
      require_relative "gemini_client"
      GeminiClient.new(
        api_key: fetch_optional_env(env, "GEMINI_API_KEY"),
        model: env.fetch("GEMINI_MODEL", GeminiClient::DEFAULT_MODEL),
        timeout: timeout,
        http_client: http_client
      )
    else
      raise ArgumentError, "Unsupported DECISION_PROVIDER: #{provider.inspect}. Expected 'typesafe', 'openrouter', or 'gemini'."
    end
  end

  def self.fetch_optional_env(env, key)
    value = env.fetch(key)
    stripped = value.to_s.strip
    stripped.empty? ? nil : stripped
  rescue KeyError
    nil
  end
  private_class_method :fetch_optional_env

  def decide(context:, options:, instructions:)
    raise NotImplementedError, "#{self.class} must implement #decide"
  end

  def provider_name
    raise NotImplementedError, "#{self.class} must implement #provider_name"
  end

  protected

  def build_choice_payload(model:, context:, options:, instructions:)
    criteria = options.each_with_object({}) do |(key, description), hash|
      hash[key.to_s] = description.to_s
    end

    {
      model: model,
      state: context.to_s,
      questions: {
        decision: {
          type: "choice",
          instructions: instructions.to_s,
          criteria: criteria
        }
      }
    }
  end

  def execute_decision_request(uri:, api_key:, missing_key_name:, payload:, expected_options:)
    started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    if api_key.nil? || api_key.to_s.strip.empty?
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :http_error,
        message: "#{provider_name}: Missing API key (#{missing_key_name} is not set)",
        latency_ms: elapsed_ms_since(started_at)
      )
    end

    response = post_json(uri: uri, api_key: api_key, payload: payload)
    latency_ms = elapsed_ms_since(started_at)

    http_code = response.code.to_i
    unless http_code.between?(200, 299)
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :http_error,
        message: format_http_error(http_code),
        latency_ms: latency_ms
      )
    end

    normalize_response(response.body, expected_options: expected_options, latency_ms: latency_ms)
  rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error
    DecisionOutcome.new(
      status: :api_error,
      error_type: :timeout,
      message: "#{provider_name}: Request timed out after #{@timeout}s",
      latency_ms: elapsed_ms_since(started_at)
    )
  rescue SocketError, IOError, OpenSSL::SSL::SSLError, SystemCallError => e
    DecisionOutcome.new(
      status: :api_error,
      error_type: :network_error,
      message: "#{provider_name}: Network error (#{e.class})",
      latency_ms: elapsed_ms_since(started_at)
    )
  end

  def post_json(uri:, api_key:, payload:)
    request = Net::HTTP::Post.new(uri)
    request["Authorization"] = "Bearer #{api_key}"
    request["Content-Type"] = "application/json"
    request["Accept"] = "application/json"
    request.body = JSON.generate(payload)

    @http_client.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: @timeout,
      read_timeout: @timeout
    ) do |http|
      http.request(request)
    end
  end

  def elapsed_ms_since(started_at)
    ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at) * 1000.0).round(2)
  end

  def format_http_error(code)
    case code
    when 400
      "#{provider_name}: Bad Request (HTTP 400)"
    when 401, 403
      "#{provider_name}: Authentication/authorization failed (HTTP #{code})"
    when 429
      "#{provider_name}: Rate limit exceeded (HTTP 429)"
    when 500..599
      "#{provider_name}: Server error (HTTP #{code})"
    else
      "#{provider_name}: Unexpected HTTP status #{code}"
    end
  end
end
