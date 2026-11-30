# frozen_string_literal: true

require_relative "decision_client"
require_relative "response_normalizer"

# Client for Google Gemini Decisions API (POST /v1beta/decisions).
# Authentication: x-goog-api-key header (NOT Authorization: Bearer).
# Input field: "input" (TypeSafe uses "state").
class GeminiClient < DecisionClient
  ENDPOINT_URL  = "https://generativelanguage.googleapis.com/v1beta/decisions"
  DEFAULT_MODEL = "gemini-decision-1"

  attr_reader :model, :timeout

  def initialize(api_key: ENV.fetch("GEMINI_API_KEY", nil),
                 model: ENV.fetch("GEMINI_MODEL", DEFAULT_MODEL),
                 timeout: Integer(ENV.fetch("DECISION_TIMEOUT", DEFAULT_TIMEOUT_SECONDS)),
                 http_client: Net::HTTP)
    @api_key    = api_key
    @model      = model
    @timeout    = timeout
    @http_client = http_client
    @uri        = URI.parse(ENDPOINT_URL)
  end

  def provider_name
    "gemini"
  end

  def decide(context:, options:, instructions: "Select the single best matching category.")
    payload = build_gemini_payload(
      model: @model,
      context: context,
      options: options,
      instructions: instructions
    )

    execute_decision_request(
      uri: @uri,
      api_key: @api_key,
      missing_key_name: "GEMINI_API_KEY",
      payload: payload,
      expected_options: options.keys.map(&:to_s)
    )
  end

  def inspect
    "#<#{self.class} model=#{@model.inspect} timeout=#{@timeout} api_key=[FILTERED]>"
  end
  alias to_s inspect

  protected

  # Gemini uses "input" (not "state") as the context field.
  def build_gemini_payload(model:, context:, options:, instructions:)
    criteria = options.each_with_object({}) do |(key, description), hash|
      hash[key.to_s] = description.to_s
    end

    {
      model: model,
      input: context.to_s,
      questions: {
        decision: {
          type: "choice",
          instructions: instructions.to_s,
          criteria: criteria
        }
      }
    }
  end

  # Gemini uses "x-goog-api-key" header, not "Authorization: Bearer".
  def post_json(uri:, api_key:, payload:)
    request = Net::HTTP::Post.new(uri)
    request["x-goog-api-key"] = api_key
    request["Content-Type"]   = "application/json"
    request["Accept"]         = "application/json"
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

  def normalize_response(raw_body, expected_options:, latency_ms:)
    ResponseNormalizer.normalize_gemini(
      raw_body,
      expected_options: expected_options,
      latency_ms: latency_ms,
      model: @model
    )
  end
end
