# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "json"
require "decision/openrouter_client"

class TestOpenRouterClient < Minitest::Test
  OPTIONS = {
    "performance" => "Performans problemi",
    "scalability" => "Ölçeklenebilirlik problemi",
    "other" => "Diğer"
  }.freeze

  def test_default_model_alias_is_tilde_typesafe_jev_latest
    client = OpenRouterClient.new(api_key: "test-or-key", http_client: FakeHTTP.new)
    assert_equal "~typesafe/jev-latest", client.model
  end

  def test_successful_openrouter_api_call_and_endpoint
    body = JSON.generate(
      model: "typesafe/jev-1.14",
      answers: {
        decision: {
          type: "choice",
          choice: "scalability",
          probabilities: { performance: 0.15, scalability: 0.80, other: 0.05 },
          confidence: 0.86
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client = OpenRouterClient.new(api_key: "sk-or-test-123", model: "typesafe/jev-1.14", http_client: fake_http)

    outcome = client.decide(context: "Trafik artınca sistem yavaşlıyor", options: OPTIONS)

    assert outcome.success?
    assert_equal "scalability", outcome.result.selected_option
    assert_equal "openrouter", outcome.result.provider
    assert_equal "typesafe/jev-1.14", outcome.result.model
    assert_operator outcome.latency_ms, :>=, 0.0

    req = fake_http.captured_requests.first
    assert_equal "/api/alpha/decisions", req[:path]
    assert_equal "Bearer sk-or-test-123", req[:headers]["authorization"].first
  end

  def test_missing_api_key_and_secret_masking
    secret = "sk-or-super-secret-xyz"
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "429", body: "rate limited"))
    client = OpenRouterClient.new(api_key: secret, http_client: fake_http)

    refute_includes client.inspect, secret
    outcome = client.decide(context: "Test", options: OPTIONS)
    assert outcome.api_error?
    assert_equal :http_error, outcome.error_type
    refute_includes outcome.message, secret

    missing_client = OpenRouterClient.new(api_key: nil, http_client: FakeHTTP.new)
    missing_outcome = missing_client.decide(context: "Test", options: OPTIONS)
    assert missing_outcome.api_error?
    assert_includes missing_outcome.message, "OPENROUTER_API_KEY"
  end

  def test_openrouter_handles_other_low_confidence_and_invalid_json
    other_body = JSON.generate(
      model: "~typesafe/jev-latest",
      answers: {
        decision: {
          type: "choice",
          choice: "other",
          probabilities: { performance: 0.10, scalability: 0.10, other: 0.80 },
          confidence: 0.82
        }
      }
    )
    other_client = OpenRouterClient.new(
      api_key: "test-key",
      http_client: FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: other_body))
    )
    assert other_client.decide(context: "Test", options: OPTIONS).other_selected?

    bad_json_client = OpenRouterClient.new(
      api_key: "test-key",
      http_client: FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: "not-json"))
    )
    bad_outcome = bad_json_client.decide(context: "Test", options: OPTIONS)
    assert bad_outcome.api_error?
    assert_equal :json_parse, bad_outcome.error_type
  end
end
