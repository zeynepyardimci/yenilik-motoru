# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "decision/decision_outcome"

class TestDecisionOutcome < Minitest::Test
  def test_success_outcome
    dummy_result = { selected_option: "performance" }
    outcome = DecisionOutcome.new(status: :success, result: dummy_result)

    assert outcome.success?
    refute outcome.excluded_from_scoring?
    assert_equal dummy_result, outcome.scorable_result
  end

  def test_other_selected_outcome
    outcome = DecisionOutcome.new(status: :other_selected, message: "Other selected")

    assert outcome.other_selected?
    assert outcome.excluded_from_scoring?
    assert_nil outcome.scorable_result
  end

  def test_none_selected_outcome
    outcome = DecisionOutcome.new(status: :none_selected, message: "None selected")

    assert outcome.none_selected?
    assert outcome.excluded_from_scoring?
    assert_nil outcome.scorable_result
  end

  def test_low_confidence_outcome
    outcome = DecisionOutcome.new(status: :low_confidence, message: "Low confidence")

    assert outcome.low_confidence?
    assert outcome.excluded_from_scoring?
    assert_nil outcome.scorable_result
  end

  def test_api_error_outcome_with_error_type
    outcome = DecisionOutcome.new(
      status: :api_error,
      error_type: :timeout,
      message: "Request timed out"
    )

    assert outcome.api_error?
    assert_equal :timeout, outcome.error_type
    assert outcome.excluded_from_scoring?
    assert_nil outcome.scorable_result
  end

  def test_invalid_status_raises_argument_error
    assert_raises(ArgumentError) do
      DecisionOutcome.new(status: :unknown_status)
    end
  end

  def test_invalid_error_type_raises_argument_error
    assert_raises(ArgumentError) do
      DecisionOutcome.new(status: :api_error, error_type: :bogus_error)
    end
  end
end
