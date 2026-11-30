# frozen_string_literal: true

require_relative "decision_client"
require_relative "response_normalizer"

# Client for TypeSafe Jev System One Decision API (POST /v1/systemone).
class TypeSafeClient < DecisionClient
  ENDPOINT_URL = "https://api.typesafe.ai/v1/systemone"
  DEFAULT_MODEL = "jev-latest"

  attr_reader :model, :timeout

  def initialize(api_key: ENV.fetch("JEV_API_KEY", nil),
                 model: ENV.fetch("JEV_MODEL", DEFAULT_MODEL),
                 timeout: Integer(ENV.fetch("DECISION_TIMEOUT", DEFAULT_TIMEOUT_SECONDS)),
                 http_client: Net::HTTP)
    @api_key = api_key
    @model = model
    @timeout = timeout
    @http_client = http_client
    @uri = URI.parse(ENDPOINT_URL)
  end

  def provider_name
    "typesafe"
  end

  def decide(context:, options:, instructions: "Select the single best matching category.")
    payload = build_choice_payload(
      model: @model,
      context: context,
      options: options,
      instructions: instructions
    )

    execute_decision_request(
      uri: @uri,
      api_key: @api_key,
      missing_key_name: "JEV_API_KEY",
      payload: payload,
      expected_options: options.keys.map(&:to_s)
    )
  end

  def inspect
    "#<#{self.class} model=#{@model.inspect} timeout=#{@timeout} api_key=[FILTERED]>"
  end
  alias to_s inspect

  protected

  def normalize_response(raw_body, expected_options:, latency_ms:)
    ResponseNormalizer.normalize_typesafe(
      raw_body,
      expected_options: expected_options,
      latency_ms: latency_ms,
      model: @model
    )
  end
end
