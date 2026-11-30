# frozen_string_literal: true

require "json"
require_relative "decision_outcome"
require_relative "probability_validator"

# Normalizes provider-specific Decision API payloads into a unified DecisionOutcome.
class ResponseNormalizer
  DecisionResult = Struct.new(
    :status,
    :selected_option,
    :probabilities,
    :confidence,
    :latency_ms,
    :provider,
    :model,
    :raw_response,
    keyword_init: true
  )

  def self.normalize_typesafe(raw_body, expected_options:, question_key: "decision", latency_ms: nil, model: nil)
    normalize_choice_response(
      raw_body,
      provider: "typesafe",
      expected_options: expected_options,
      question_key: question_key,
      latency_ms: latency_ms,
      default_model: model
    )
  end

  def self.normalize_openrouter(raw_body, expected_options:, question_key: "decision", latency_ms: nil, model: nil)
    normalize_choice_response(
      raw_body,
      provider: "openrouter",
      expected_options: expected_options,
      question_key: question_key,
      latency_ms: latency_ms,
      default_model: model
    )
  end

  # Normalize a Gemini Decisions API response.
  # Response structure matches TypeSafe/OpenRouter: answers.decision.{choice,probabilities,confidence}.
  # Auth header differs (x-goog-api-key) but response schema is identical to other providers.
  def self.normalize_gemini(raw_body, expected_options:, question_key: "decision", latency_ms: nil, model: nil)
    normalize_choice_response(
      raw_body,
      provider: "gemini",
      expected_options: expected_options,
      question_key: question_key,
      latency_ms: latency_ms,
      default_model: model
    )
  end

  def self.normalize_choice_response(raw_body, provider:, expected_options:, question_key:, latency_ms:, default_model:)
    if raw_body.nil? || raw_body.to_s.strip.empty?
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :json_parse,
        message: "#{provider}: Empty response body",
        latency_ms: latency_ms
      )
    end

    parsed = JSON.parse(raw_body)
    unless parsed.is_a?(Hash)
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :schema_mismatch,
        message: "#{provider}: Root JSON payload must be an object",
        latency_ms: latency_ms
      )
    end

    answers = parsed["answers"]
    unless answers.is_a?(Hash) && answers[question_key].is_a?(Hash)
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :schema_mismatch,
        message: "#{provider}: Missing 'answers.#{question_key}' object",
        latency_ms: latency_ms
      )
    end

    answer = answers[question_key]
    if answer.key?("type") && answer["type"] != "choice"
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :schema_mismatch,
        message: "#{provider}: Expected choice answer type, got #{answer['type'].inspect}",
        latency_ms: latency_ms
      )
    end

    raw_probs = answer["probabilities"]
    ProbabilityValidator.validate!(raw_probs, expected_options)
    probabilities = raw_probs.transform_keys(&:to_s).transform_values(&:to_f)

    confidence = ProbabilityValidator.validate_confidence!(answer["confidence"])

    selected_option = answer["choice"]&.to_s
    unless selected_option && probabilities.key?(selected_option)
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :schema_mismatch,
        message: "#{provider}: Missing or unrecognized 'choice' field: #{selected_option.inspect}",
        latency_ms: latency_ms
      )
    end

    status = classify_status(selected_option: selected_option, probabilities: probabilities, confidence: confidence)
    result = DecisionResult.new(
      status: status,
      selected_option: selected_option,
      probabilities: probabilities,
      confidence: confidence,
      latency_ms: latency_ms,
      provider: provider,
      model: parsed["model"] || default_model,
      raw_response: raw_body
    )

    DecisionOutcome.new(
      status: status,
      result: result,
      message: status_message(status, confidence),
      latency_ms: latency_ms
    )
  rescue JSON::ParserError => e
    DecisionOutcome.new(
      status: :api_error,
      error_type: :json_parse,
      message: "#{provider}: Invalid JSON (#{e.message})",
      latency_ms: latency_ms
    )
  rescue ProbabilityValidator::ValidationError => e
    DecisionOutcome.new(
      status: :api_error,
      error_type: :invalid_probabilities,
      message: "#{provider}: #{e.message}",
      latency_ms: latency_ms
    )
  rescue ProbabilityValidator::SchemaError => e
    DecisionOutcome.new(
      status: :api_error,
      error_type: :schema_mismatch,
      message: "#{provider}: #{e.message}",
      latency_ms: latency_ms
    )
  end
  private_class_method :normalize_choice_response

  def self.classify_status(selected_option:, probabilities:, confidence:)
    return :none_selected if selected_option == "none"
    return :other_selected if selected_option == "other"

    threshold_result = ProbabilityValidator.evaluate_thresholds(
      probabilities: probabilities,
      confidence: confidence
    )
    return :low_confidence if threshold_result == :low_confidence

    :success
  end
  private_class_method :classify_status

  def self.status_message(status, confidence)
    case status
    when :success
      nil
    when :other_selected
      "Model mevcut seçenekler arasında uygun bir kategori bulamadı; 'Diğer' (OTHER) seçildi."
    when :none_selected
      "Model hiçbir seçeneği uygun bulmadı (NONE). İnsan değerlendirmesine geçildi."
    when :low_confidence
      "Model yeterli güvenle karar veremedi (confidence: #{(confidence * 100).round(1)}%). İnsan değerlendirmesine geçildi."
    end
  end
  private_class_method :status_message
end
