# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "json"
require "decision/typesafe_client"

class TestTypeSafeClient < Minitest::Test
  OPTIONS = {
    "performance" => "Performans problemi",
    "scalability" => "Ölçeklenebilirlik problemi",
    "other" => "Diğer"
  }.freeze

  def test_successful_typesafe_api_call_and_latency_measurement
    body = JSON.generate(
      model: "jev-latest",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.80, scalability: 0.15, other: 0.05 },
          confidence: 0.88
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client = TypeSafeClient.new(api_key: "secret-jev-key-123", http_client: fake_http)

    outcome = client.decide(context: "API yanıt süresi çok yüksek", options: OPTIONS)

    assert outcome.success?
    assert_equal "performance", outcome.result.selected_option
    assert_equal "typesafe", outcome.result.provider
    assert_kind_of Float, outcome.latency_ms
    assert_operator outcome.latency_ms, :>=, 0.0

    req = fake_http.captured_requests.first
    assert_equal "/v1/systemone", req[:path]
    assert_equal "Bearer secret-jev-key-123", req[:headers]["authorization"].first
  end

  def test_missing_api_key_returns_api_error_without_leaking
    client = TypeSafeClient.new(api_key: nil, http_client: FakeHTTP.new)
    outcome = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :http_error, outcome.error_type
    assert_operator outcome.latency_ms, :>=, 0.0
    assert_includes outcome.message, "JEV_API_KEY"
  end

  def test_api_key_is_never_exposed_in_inspect_or_error_messages
    secret = "super-secret-jev-token-999"
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "401", body: '{"error":"unauthorized"}'))
    client = TypeSafeClient.new(api_key: secret, http_client: fake_http)

    refute_includes client.inspect, secret
    refute_includes client.to_s, secret

    outcome = client.decide(context: "Test", options: OPTIONS)
    assert outcome.api_error?
    refute_includes outcome.message, secret
  end

  def test_http_error_codes_return_api_error
    %w[400 401 403 429 500 503].each do |status_code|
      fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: status_code, body: "error"))
      client = TypeSafeClient.new(api_key: "test-key", http_client: fake_http)

      outcome = client.decide(context: "Test", options: OPTIONS)
      assert outcome.api_error?, "Expected HTTP #{status_code} to return :api_error"
      assert_equal :http_error, outcome.error_type
      assert_operator outcome.latency_ms, :>=, 0.0
    end
  end

  def test_timeout_and_network_errors_return_api_error_with_latency
    timeout_http = FakeHTTP.new(error: Net::ReadTimeout.new("execution expired"))
    timeout_client = TypeSafeClient.new(api_key: "test-key", http_client: timeout_http)
    timeout_outcome = timeout_client.decide(context: "Test", options: OPTIONS)

    assert timeout_outcome.api_error?
    assert_equal :timeout, timeout_outcome.error_type
    assert_operator timeout_outcome.latency_ms, :>=, 0.0

    socket_http = FakeHTTP.new(error: SocketError.new("Failed to open TCP connection"))
    socket_client = TypeSafeClient.new(api_key: "test-key", http_client: socket_http)
    socket_outcome = socket_client.decide(context: "Test", options: OPTIONS)

    assert socket_outcome.api_error?
    assert_equal :network_error, socket_outcome.error_type
    assert_operator socket_outcome.latency_ms, :>=, 0.0
  end
end
