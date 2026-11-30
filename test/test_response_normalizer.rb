# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "json"
require "decision/response_normalizer"

class TestResponseNormalizer < Minitest::Test
  OPTIONS = %w[performance scalability reliability other].freeze

  def test_normalizes_valid_typesafe_response
    body = JSON.generate(
      model: "jev-latest",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.75, scalability: 0.15, reliability: 0.05, other: 0.05 },
          confidence: 0.85
        }
      }
    )

    outcome = ResponseNormalizer.normalize_typesafe(body, expected_options: OPTIONS, latency_ms: 142.5)
    assert outcome.success?
    assert_equal "performance", outcome.result.selected_option
    assert_equal 0.85, outcome.result.confidence
    assert_equal "typesafe", outcome.result.provider
    assert_equal 142.5, outcome.latency_ms
  end

  def test_separates_other_selected_and_none_selected
    other_body = JSON.generate(
      model: "typesafe/jev-1.14",
      answers: {
        decision: {
          type: "choice",
          choice: "other",
          probabilities: { performance: 0.10, scalability: 0.10, reliability: 0.05, other: 0.75 },
          confidence: 0.80
        }
      }
    )
    other_outcome = ResponseNormalizer.normalize_openrouter(other_body, expected_options: OPTIONS)
    assert other_outcome.other_selected?
    refute other_outcome.none_selected?
    assert other_outcome.excluded_from_scoring?

    none_options = %w[performance scalability none]
    none_body = JSON.generate(
      model: "alt-decision-v1",
      answers: {
        decision: {
          type: "choice",
          choice: "none",
          probabilities: { performance: 0.10, scalability: 0.10, none: 0.80 },
          confidence: 0.85
        }
      }
    )
    none_outcome = ResponseNormalizer.normalize_typesafe(none_body, expected_options: none_options)
    assert none_outcome.none_selected?
    refute none_outcome.other_selected?
    assert none_outcome.excluded_from_scoring?
  end

  def test_low_confidence_outcome_when_below_threshold
    body = JSON.generate(
      model: "jev-latest",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.50, scalability: 0.30, reliability: 0.15, other: 0.05 },
          confidence: 0.45
        }
      }
    )

    outcome = ResponseNormalizer.normalize_typesafe(body, expected_options: OPTIONS)
    assert outcome.low_confidence?
    assert outcome.excluded_from_scoring?
    assert_nil outcome.scorable_result
  end

  def test_missing_confidence_triggers_schema_mismatch
    body = JSON.generate(
      model: "jev-latest",
      answers: {
        decision: {
          type: "choice",
          choice: "performance",
          probabilities: { performance: 0.75, scalability: 0.15, reliability: 0.05, other: 0.05 }
        }
      }
    )

    outcome = ResponseNormalizer.normalize_openrouter(body, expected_options: OPTIONS)
    assert outcome.api_error?
    assert_equal :schema_mismatch, outcome.error_type
  end

  def test_invalid_json_and_unexpected_schema_return_api_error
    bad_json = ResponseNormalizer.normalize_typesafe("{broken json", expected_options: OPTIONS)
    assert bad_json.api_error?
    assert_equal :json_parse, bad_json.error_type

    empty_body = ResponseNormalizer.normalize_openrouter("", expected_options: OPTIONS)
    assert empty_body.api_error?
    assert_equal :json_parse, empty_body.error_type

    wrong_schema = ResponseNormalizer.normalize_typesafe(JSON.generate({ choices: [] }), expected_options: OPTIONS)
    assert wrong_schema.api_error?
    assert_equal :schema_mismatch, wrong_schema.error_type
  end
end
