# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "decision/probability_validator"

class TestProbabilityValidator < Minitest::Test
  OPTIONS = %w[performance scalability reliability other].freeze

  def test_valid_distribution_passes
    probs = { "performance" => 0.70, "scalability" => 0.15, "reliability" => 0.10, "other" => 0.05 }
    assert ProbabilityValidator.validate!(probs, OPTIONS)
    assert ProbabilityValidator.valid_distribution?(probs, OPTIONS)
  end

  def test_sum_not_equal_to_one_is_rejected
    probs = { "performance" => 0.50, "scalability" => 0.10, "reliability" => 0.10, "other" => 0.05 }
    assert_raises(ProbabilityValidator::ValidationError) do
      ProbabilityValidator.validate!(probs, OPTIONS)
    end
    refute ProbabilityValidator.valid_distribution?(probs, OPTIONS)
  end

  def test_negative_probability_is_rejected
    probs = { "performance" => 0.85, "scalability" => -0.05, "reliability" => 0.15, "other" => 0.05 }
    assert_raises(ProbabilityValidator::ValidationError) do
      ProbabilityValidator.validate!(probs, OPTIONS)
    end
  end

  def test_out_of_range_probability_is_rejected
    probs = { "performance" => 1.05, "scalability" => 0.0, "reliability" => 0.0, "other" => 0.0 }
    assert_raises(ProbabilityValidator::ValidationError) do
      ProbabilityValidator.validate!(probs, OPTIONS)
    end
  end

  def test_nan_and_infinity_are_rejected
    nan_probs = { "performance" => Float::NAN, "scalability" => 0.5, "reliability" => 0.3, "other" => 0.2 }
    inf_probs = { "performance" => Float::INFINITY, "scalability" => 0.5, "reliability" => 0.3, "other" => 0.2 }

    assert_raises(ProbabilityValidator::ValidationError) { ProbabilityValidator.validate!(nan_probs, OPTIONS) }
    assert_raises(ProbabilityValidator::ValidationError) { ProbabilityValidator.validate!(inf_probs, OPTIONS) }
  end

  def test_missing_or_extra_options_are_rejected
    missing = { "performance" => 0.80, "scalability" => 0.20 }
    extra = { "performance" => 0.60, "scalability" => 0.15, "reliability" => 0.10, "other" => 0.05, "unknown" => 0.10 }

    assert_raises(ProbabilityValidator::ValidationError) { ProbabilityValidator.validate!(missing, OPTIONS) }
    assert_raises(ProbabilityValidator::ValidationError) { ProbabilityValidator.validate!(extra, OPTIONS) }
  end

  def test_duplicate_expected_options_are_rejected
    probs = { "performance" => 0.5, "other" => 0.5 }
    assert_raises(ProbabilityValidator::ValidationError) do
      ProbabilityValidator.validate!(probs, %w[performance performance other])
    end
  end

  def test_confidence_validation_and_threshold_evaluation
    assert_equal 0.82, ProbabilityValidator.validate_confidence!(0.82)
    assert_raises(ProbabilityValidator::SchemaError) { ProbabilityValidator.validate_confidence!(nil) }
    assert_raises(ProbabilityValidator::SchemaError) { ProbabilityValidator.validate_confidence!(Float::NAN) }
    assert_raises(ProbabilityValidator::SchemaError) { ProbabilityValidator.validate_confidence!(1.2) }

    high = { "performance" => 0.75, "scalability" => 0.15, "reliability" => 0.05, "other" => 0.05 }
    flat = { "performance" => 0.28, "scalability" => 0.26, "reliability" => 0.25, "other" => 0.21 }

    assert_equal :ok, ProbabilityValidator.evaluate_thresholds(probabilities: high, confidence: 0.70)
    assert_equal :low_confidence, ProbabilityValidator.evaluate_thresholds(probabilities: high, confidence: 0.55)
    assert_equal :low_confidence, ProbabilityValidator.evaluate_thresholds(probabilities: flat, confidence: 0.70)
  end
end
