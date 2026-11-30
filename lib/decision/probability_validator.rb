# frozen_string_literal: true

# Validates probability distributions and application-level confidence thresholds.
class ProbabilityValidator
  class ValidationError < StandardError; end
  class SchemaError < StandardError; end

  # Application design thresholds (not API-mandated requirements)
  CONFIDENCE_THRESHOLD = 0.60
  MAX_PROBABILITY_THRESHOLD = 0.30
  SUM_TOLERANCE = 0.01

  def self.validate!(probabilities, expected_options)
    raise ValidationError, "Probabilities must be a Hash" unless probabilities.is_a?(Hash)
    raise ValidationError, "Probabilities cannot be empty" if probabilities.empty?

    expected = Array(expected_options).map(&:to_s)
    raise ValidationError, "Expected options cannot be empty" if expected.empty?
    if expected.uniq.size != expected.size
      raise ValidationError, "Expected options contain duplicates"
    end

    actual_keys = probabilities.keys.map(&:to_s)
    if actual_keys.uniq.size != actual_keys.size
      raise ValidationError, "Duplicate option keys in probabilities"
    end

    missing = expected - actual_keys
    extra = actual_keys - expected
    unless missing.empty? && extra.empty?
      raise ValidationError, "Option mismatch (missing: #{missing.inspect}, extra: #{extra.inspect})"
    end

    sum = 0.0
    probabilities.each do |key, val|
      unless val.is_a?(Numeric) && val.finite?
        raise ValidationError, "Probability for '#{key}' must be a finite number"
      end

      float_val = val.to_f
      if float_val.negative? || float_val > 1.0
        raise ValidationError, "Probability for '#{key}' out of [0, 1] range: #{float_val}"
      end

      sum += float_val
    end

    unless (sum - 1.0).abs <= SUM_TOLERANCE
      raise ValidationError, "Probability sum must be ~1.0, got #{sum.round(6)}"
    end

    true
  end

  def self.validate_confidence!(confidence)
    unless confidence.is_a?(Numeric) && confidence.finite?
      raise SchemaError, "Required 'confidence' field is missing or not a finite number"
    end

    float_conf = confidence.to_f
    if float_conf.negative? || float_conf > 1.0
      raise SchemaError, "Confidence value out of [0, 1] range: #{float_conf}"
    end

    float_conf
  end

  def self.valid_distribution?(probabilities, expected_options)
    validate!(probabilities, expected_options)
  rescue ValidationError
    false
  end

  def self.evaluate_thresholds(probabilities:, confidence:,
                               confidence_threshold: CONFIDENCE_THRESHOLD,
                               max_probability_threshold: MAX_PROBABILITY_THRESHOLD)
    max_prob = probabilities.values.max.to_f
    if confidence < confidence_threshold || max_prob < max_probability_threshold
      :low_confidence
    else
      :ok
    end
  end
end
