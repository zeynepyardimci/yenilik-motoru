# frozen_string_literal: true

# 5-state outcome model for Decision API calls.
# Separates valid decisions from OTHER, NONE, low-confidence, and API error states.
class DecisionOutcome
  STATUSES = %i[success other_selected none_selected low_confidence api_error].freeze
  ERROR_TYPES = %i[
    timeout
    http_error
    json_parse
    invalid_probabilities
    schema_mismatch
    network_error
  ].freeze

  attr_reader :status, :result, :error_type, :message, :latency_ms

  def initialize(status:, result: nil, error_type: nil, message: nil, latency_ms: nil)
    status_sym = status&.to_sym
    raise ArgumentError, "Invalid outcome status: #{status.inspect}" unless STATUSES.include?(status_sym)

    if error_type && !ERROR_TYPES.include?(error_type.to_sym)
      raise ArgumentError, "Invalid error_type: #{error_type.inspect}"
    end

    @status = status_sym
    @result = result
    @error_type = error_type&.to_sym
    @message = message
    @latency_ms = latency_ms
  end

  def success?
    @status == :success
  end

  def other_selected?
    @status == :other_selected
  end

  def none_selected?
    @status == :none_selected
  end

  def low_confidence?
    @status == :low_confidence
  end

  def api_error?
    @status == :api_error
  end

  def excluded_from_scoring?
    !success?
  end

  def scorable_result
    success? ? @result : nil
  end
end
