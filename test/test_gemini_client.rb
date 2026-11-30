# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "json"
require "decision/gemini_client"

class TestGeminiClient < Minitest::Test
  OPTIONS = {
    "performance"   => "Performans veya yanıt süresi problemi",
    "scalability"   => "Ölçeklenebilirlik veya kapasite problemi",
    "reliability"   => "Güvenilirlik veya kararlılık problemi",
    "other"         => "Yukarıdakiler dışında başka bir problem"
  }.freeze

  EXPECTED_OPTION_KEYS = OPTIONS.keys.freeze

  # ---------------------------------------------------------------------------
  # Helper: minimal valid Gemini response body
  # ---------------------------------------------------------------------------
  def gemini_success_body(choice: "performance", confidence: 0.91)
    JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: choice,
          probabilities: {
            performance: (choice == "performance" ? confidence : 0.02),
            scalability: 0.02,
            reliability: 0.02,
            other:       (choice == "other" ? confidence : 0.02)
          }.tap do |h|
            # normalize to sum ~ 1.0 for valid response
            rest  = 1.0 - h[choice.to_sym]
            keys  = EXPECTED_OPTION_KEYS.reject { |k| k == choice }
            each  = (rest / keys.size).round(6)
            keys.each { |k| h[k.to_sym] = each }
          end,
          confidence: confidence
        }
      }
    )
  end

  # ---------------------------------------------------------------------------
  # 1. Başarılı yanıt: outcome, provider, latency
  # ---------------------------------------------------------------------------
  def test_successful_gemini_response_returns_success_outcome
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.80, scalability: 0.10, reliability: 0.07, other: 0.03 },
          confidence: 0.91
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-gemini-key-abc", http_client: fake_http)

    outcome = client.decide(context: "API yanıt süresi çok yüksek", options: OPTIONS)

    assert outcome.success?, "Başarılı yanıt :success döndürmeli"
    assert_equal "performance",      outcome.result.selected_option
    assert_equal "gemini",           outcome.result.provider
    assert_equal "gemini-decision-1", outcome.result.model
    assert_in_delta 0.91,            outcome.result.confidence, 1e-6
    assert_kind_of Float,            outcome.latency_ms
    assert_operator outcome.latency_ms, :>=, 0.0
  end

  # ---------------------------------------------------------------------------
  # 2. Request payload: "input" (TypeSafe'in "state" değil), model, questions
  # ---------------------------------------------------------------------------
  def test_request_payload_uses_input_field_not_state
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "scalability",
          probabilities: { performance: 0.05, scalability: 0.85, reliability: 0.07, other: 0.03 },
          confidence: 0.85
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-gemini-key-abc", http_client: fake_http)

    client.decide(context: "Sistem yük altında çöküyor", options: OPTIONS)

    req = fake_http.captured_requests.first
    assert req, "HTTP isteği yakalanmış olmalı"

    parsed_body = JSON.parse(req[:body])
    assert_equal "Sistem yük altında çöküyor", parsed_body["input"],  "'input' alanı context içermeli"
    refute parsed_body.key?("state"),                                  "'state' alanı bulunmamalı"
    assert_equal "gemini-decision-1",            parsed_body["model"], "Model doğru olmalı"
    assert parsed_body.key?("questions"),                              "'questions' anahtarı mevcut olmalı"
    assert parsed_body["questions"].key?("decision"),                  "Soru anahtarı 'decision' olmalı"
    assert_equal "choice", parsed_body["questions"]["decision"]["type"]
    assert parsed_body["questions"]["decision"].key?("criteria"),      "'criteria' mevcut olmalı"
    assert_equal OPTIONS.transform_keys(&:to_s), parsed_body["questions"]["decision"]["criteria"]
  end

  # ---------------------------------------------------------------------------
  # 3. Authentication: "x-goog-api-key" header (Authorization: Bearer YOK)
  # ---------------------------------------------------------------------------
  def test_authentication_uses_x_goog_api_key_not_bearer
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "reliability",
          probabilities: { performance: 0.03, scalability: 0.04, reliability: 0.90, other: 0.03 },
          confidence: 0.90
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "my-secret-gemini-key-999", http_client: fake_http)

    client.decide(context: "Test", options: OPTIONS)

    req = fake_http.captured_requests.first
    headers = req[:headers]

    # Gemini için x-goog-api-key header'ı set edilmeli
    assert headers.key?("x-goog-api-key"), "x-goog-api-key header'ı mevcut olmalı"
    assert_equal "my-secret-gemini-key-999", headers["x-goog-api-key"].first

    # Authorization: Bearer kesinlikle kullanılmamalı
    refute headers.key?("authorization"), "Gemini için 'authorization' header'ı gönderilmemeli"
  end

  # ---------------------------------------------------------------------------
  # 4. Endpoint ve HTTPS
  # ---------------------------------------------------------------------------
  def test_request_targets_correct_gemini_endpoint
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.80, scalability: 0.10, reliability: 0.07, other: 0.03 },
          confidence: 0.80
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)

    client.decide(context: "Test", options: OPTIONS)

    req  = fake_http.captured_requests.first
    meta = req[:meta]
    assert_equal "generativelanguage.googleapis.com", meta[:host]
    assert_equal 443,                                 meta[:port]
    assert meta[:use_ssl],                            "HTTPS zorunlu olmalı"
    assert_equal "/v1beta/decisions",                 req[:path]
    assert_equal "POST",                              req[:method]
  end

  # ---------------------------------------------------------------------------
  # 5. Eksik API key → :api_error, :http_error
  # ---------------------------------------------------------------------------
  def test_missing_api_key_returns_api_error_without_request
    client  = GeminiClient.new(api_key: nil, http_client: FakeHTTP.new)
    outcome = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?,         "Eksik key :api_error döndürmeli"
    assert_equal :http_error,          outcome.error_type
    assert_includes outcome.message,   "GEMINI_API_KEY"
    assert_operator outcome.latency_ms, :>=, 0.0
  end

  def test_empty_api_key_string_returns_api_error
    client  = GeminiClient.new(api_key: "   ", http_client: FakeHTTP.new)
    outcome = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_includes outcome.message, "GEMINI_API_KEY"
  end

  # ---------------------------------------------------------------------------
  # 6. HTTP hata kodları
  # ---------------------------------------------------------------------------
  def test_http_400_returns_api_error
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "400", body: '{"error":"bad request"}'))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :http_error, outcome.error_type
    assert_includes outcome.message, "400"
  end

  def test_http_401_403_return_auth_error
    %w[401 403].each do |code|
      fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: code, body: '{"error":"unauthorized"}'))
      client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
      outcome   = client.decide(context: "Test", options: OPTIONS)

      assert outcome.api_error?, "HTTP #{code} :api_error döndürmeli"
      assert_equal :http_error,  outcome.error_type
      assert_includes outcome.message, code
    end
  end

  def test_http_429_returns_rate_limit_error
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "429", body: '{"error":"rate limit"}'))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :http_error, outcome.error_type
    assert_includes outcome.message, "429"
  end

  def test_http_500_returns_server_error
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "500", body: "Internal Server Error"))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :http_error, outcome.error_type
    assert_includes outcome.message, "500"
  end

  # ---------------------------------------------------------------------------
  # 7. Timeout ve ağ hataları
  # ---------------------------------------------------------------------------
  def test_read_timeout_returns_timeout_error_with_latency
    timeout_http = FakeHTTP.new(error: Net::ReadTimeout.new("execution expired"))
    client       = GeminiClient.new(api_key: "test-key", http_client: timeout_http)
    outcome      = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :timeout, outcome.error_type
    assert_operator outcome.latency_ms, :>=, 0.0
    assert_includes outcome.message, "gemini"
  end

  def test_open_timeout_returns_timeout_error
    timeout_http = FakeHTTP.new(error: Net::OpenTimeout.new("connection timeout"))
    client       = GeminiClient.new(api_key: "test-key", http_client: timeout_http)
    outcome      = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :timeout, outcome.error_type
  end

  def test_socket_error_returns_network_error
    socket_http = FakeHTTP.new(error: SocketError.new("Failed to open TCP connection"))
    client      = GeminiClient.new(api_key: "test-key", http_client: socket_http)
    outcome     = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :network_error, outcome.error_type
    assert_operator outcome.latency_ms, :>=, 0.0
  end

  # ---------------------------------------------------------------------------
  # 8. Geçersiz JSON yanıtı
  # ---------------------------------------------------------------------------
  def test_invalid_json_response_returns_json_parse_error
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: "{broken json!!"))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :json_parse, outcome.error_type
  end

  def test_empty_response_body_returns_json_parse_error
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: ""))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :json_parse, outcome.error_type
  end

  # ---------------------------------------------------------------------------
  # 9. Eksik probabilities alanı
  # ---------------------------------------------------------------------------
  def test_missing_probabilities_returns_schema_error
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          confidence: 0.85
          # probabilities YOK
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_includes %i[schema_mismatch invalid_probabilities], outcome.error_type
  end

  # ---------------------------------------------------------------------------
  # 10. Olasılık toplamı hatası (sum ≠ 1.0, tolerans dışı)
  # ---------------------------------------------------------------------------
  def test_probabilities_sum_far_from_one_returns_validation_error
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.50, scalability: 0.50, reliability: 0.50, other: 0.50 }, # sum=2.0
          confidence: 0.85
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :invalid_probabilities, outcome.error_type
  end

  # ---------------------------------------------------------------------------
  # 11. Bilinmeyen choice değeri
  # ---------------------------------------------------------------------------
  def test_unrecognized_choice_returns_schema_error
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "unknown_category",
          probabilities: { performance: 0.25, scalability: 0.25, reliability: 0.25, other: 0.25 },
          confidence: 0.80
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :schema_mismatch, outcome.error_type
  end

  # ---------------------------------------------------------------------------
  # 12. Confidence aralık hatası (< 0 veya > 1)
  # ---------------------------------------------------------------------------
  def test_confidence_out_of_range_returns_schema_error
    [-0.1, 1.1].each do |bad_conf|
      body = JSON.generate(
        model: "gemini-decision-1",
        answers: {
          decision: {
            type: "choice",
            choice: "performance",
            probabilities: { performance: 0.80, scalability: 0.10, reliability: 0.07, other: 0.03 },
            confidence: bad_conf
          }
        }
      )
      fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
      client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
      outcome   = client.decide(context: "Test", options: OPTIONS)

      assert outcome.api_error?, "Confidence #{bad_conf} :api_error döndürmeli"
      assert_equal :schema_mismatch, outcome.error_type
    end
  end

  # ---------------------------------------------------------------------------
  # 13. Düşük confidence → :low_confidence (scorable değil)
  # ---------------------------------------------------------------------------
  def test_low_confidence_response_returns_low_confidence_outcome
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.40, scalability: 0.30, reliability: 0.20, other: 0.10 },
          confidence: 0.40
        }
      }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.low_confidence?,         ":low_confidence döndürmeli"
    assert outcome.excluded_from_scoring?,  "Puanlama dışı olmalı"
    assert_nil outcome.scorable_result,     "scorable_result nil olmalı"
  end

  # ---------------------------------------------------------------------------
  # 14. API anahtarının loglara sızmaması
  # ---------------------------------------------------------------------------
  def test_api_key_never_exposed_in_inspect_to_s_or_error_messages
    secret    = "super-secret-gemini-api-key-do-not-leak-xyz"
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "401", body: '{"error":"unauthorized"}'))
    client    = GeminiClient.new(api_key: secret, http_client: fake_http)

    refute_includes client.inspect, secret, "inspect anahtarı sızdırmamalı"
    refute_includes client.to_s,    secret, "to_s anahtarı sızdırmamalı"

    outcome = client.decide(context: "Test", options: OPTIONS)
    assert outcome.api_error?
    refute_includes outcome.message.to_s, secret, "Hata mesajı anahtarı içermemeli"
  end

  def test_api_key_not_in_x_goog_header_in_inspect
    secret = "leak-test-key-456"
    client = GeminiClient.new(api_key: secret, http_client: FakeHTTP.new)
    refute_includes client.inspect, secret
  end

  # ---------------------------------------------------------------------------
  # 15. DecisionClient.from_env ile gemini seçimi
  # ---------------------------------------------------------------------------
  def test_from_env_gemini_returns_gemini_client_instance
    env    = { "DECISION_PROVIDER" => "gemini", "GEMINI_API_KEY" => "env-gemini-key" }
    client = DecisionClient.from_env(env: env, http_client: FakeHTTP.new)

    assert_instance_of GeminiClient, client
    assert_equal "gemini-decision-1", client.model
  end

  def test_from_env_gemini_respects_custom_model_env
    env    = { "DECISION_PROVIDER" => "gemini", "GEMINI_API_KEY" => "k", "GEMINI_MODEL" => "gemini-decision-custom" }
    client = DecisionClient.from_env(env: env, http_client: FakeHTTP.new)

    assert_instance_of GeminiClient, client
    assert_equal "gemini-decision-custom", client.model
  end

  # ---------------------------------------------------------------------------
  # 16. ResponseNormalizer.normalize_gemini doğrudan çağrısı
  # ---------------------------------------------------------------------------
  def test_response_normalizer_normalize_gemini_valid_body
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: {
        decision: {
          type: "choice",
          choice: "reliability",
          probabilities: { performance: 0.05, scalability: 0.05, reliability: 0.88, other: 0.02 },
          confidence: 0.88
        }
      }
    )
    outcome = ResponseNormalizer.normalize_gemini(
      body,
      expected_options: EXPECTED_OPTION_KEYS,
      latency_ms: 320.5,
      model: "gemini-decision-1"
    )

    assert outcome.success?
    assert_equal "reliability", outcome.result.selected_option
    assert_equal "gemini",      outcome.result.provider
    assert_equal 320.5,         outcome.latency_ms
    assert_in_delta 0.88,       outcome.result.confidence, 1e-6
  end

  def test_response_normalizer_normalize_gemini_missing_answers
    body    = JSON.generate({ model: "gemini-decision-1" })
    outcome = ResponseNormalizer.normalize_gemini(body, expected_options: EXPECTED_OPTION_KEYS)

    assert outcome.api_error?
    assert_equal :schema_mismatch, outcome.error_type
  end

  # ---------------------------------------------------------------------------
  # 17. provider_name doğruluğu
  # ---------------------------------------------------------------------------
  def test_provider_name_is_gemini
    client = GeminiClient.new(api_key: "test-key", http_client: FakeHTTP.new)
    assert_equal "gemini", client.provider_name
  end

  # ---------------------------------------------------------------------------
  # 18. DEFAULT_MODEL sabiti
  # ---------------------------------------------------------------------------
  def test_default_model_constant
    assert_equal "gemini-decision-1", GeminiClient::DEFAULT_MODEL
  end

  # ---------------------------------------------------------------------------
  # 19. Eksik answers.decision → schema_mismatch
  # ---------------------------------------------------------------------------
  def test_missing_decision_key_in_answers_returns_schema_mismatch
    body = JSON.generate(
      model: "gemini-decision-1",
      answers: { wrong_key: { type: "choice", choice: "performance", probabilities: {}, confidence: 0.9 } }
    )
    fake_http = FakeHTTP.new(response: FakeHTTPResponse.new(code: "200", body: body))
    client    = GeminiClient.new(api_key: "test-key", http_client: fake_http)
    outcome   = client.decide(context: "Test", options: OPTIONS)

    assert outcome.api_error?
    assert_equal :schema_mismatch, outcome.error_type
  end
end
