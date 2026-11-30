# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "scoring/score_calculator"
require "decision/decision_outcome"
require "decision/response_normalizer"

class TestScoreCalculator < Minitest::Test
  def make_success_outcome(choice, probs, confidence = 0.85)
    result = ResponseNormalizer::DecisionResult.new(
      status: :success,
      selected_option: choice,
      probabilities: probs,
      confidence: confidence,
      latency_ms: 100.0,
      provider: "typesafe",
      model: "jev-latest",
      raw_response: "{}"
    )
    DecisionOutcome.new(status: :success, result: result)
  end

  def test_rank_penalties_and_standard_competition_ranking
    probs = { "opt1" => 0.50, "opt2" => 0.25, "opt3" => 0.15, "opt4" => 0.10 }
    outcome = make_success_outcome("opt1", probs)

    # 1st rank -> 0 penalty
    res1 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt1", outcome: outcome)
    assert res1.scorable
    assert_equal 1, res1.rank
    assert_equal 0, res1.penalty

    # 2nd rank -> 2 penalty
    res2 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt2", outcome: outcome)
    assert_equal 2, res2.rank
    assert_equal 2, res2.penalty

    # 3rd rank -> 5 penalty
    res3 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt3", outcome: outcome)
    assert_equal 3, res3.rank
    assert_equal 5, res3.penalty

    # 4th rank -> 10 penalty
    res4 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt4", outcome: outcome)
    assert_equal 4, res4.rank
    assert_equal 10, res4.penalty
  end

  def test_tied_probabilities_share_best_rank_and_do_not_penalize_user
    # Tied for 1st rank
    tied_probs = { "opt1" => 0.40, "opt2" => 0.40, "opt3" => 0.15, "opt4" => 0.05 }
    outcome = make_success_outcome("opt1", tied_probs)

    res1 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt1", outcome: outcome)
    res2 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt2", outcome: outcome)
    res3 = ScoreCalculator.calculate_stage_penalty(user_choice: "opt3", outcome: outcome)

    assert_equal 1, res1.rank
    assert_equal 0, res1.penalty

    assert_equal 1, res2.rank
    assert_equal 0, res2.penalty

    # 3rd option receives rank 3 (since 2 options were tied at rank 1)
    assert_equal 3, res3.rank
    assert_equal 5, res3.penalty
  end

  def test_excluded_from_scoring_for_non_success_outcomes
    api_error = DecisionOutcome.new(status: :api_error, error_type: :timeout, message: "Timeout")
    res_err = ScoreCalculator.calculate_stage_penalty(user_choice: "opt1", outcome: api_error)
    refute res_err.scorable
    assert_nil res_err.rank
    assert_equal 0, res_err.penalty
    assert_equal "Timeout", res_err.excluded_reason

    other_outcome = DecisionOutcome.new(status: :other_selected, message: "Other chosen")
    res_other = ScoreCalculator.calculate_stage_penalty(user_choice: "opt1", outcome: other_outcome)
    refute res_other.scorable
    assert_equal 0, res_other.penalty

    low_conf = DecisionOutcome.new(status: :low_confidence, message: "Low confidence")
    res_low = ScoreCalculator.calculate_stage_penalty(user_choice: "opt1", outcome: low_conf)
    refute res_low.scorable
    assert_equal 0, res_low.penalty
  end

  def test_total_calculation_with_three_scorable_stages
    s1 = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 0)
    s2 = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 2)
    s3 = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 2)

    total = ScoreCalculator.calculate_total(stage_penalties: [s1, s2, s3])
    assert_equal 3, total[:scorable_count]
    assert_equal 4, total[:raw_penalty]
    assert_equal 4, total[:normalized_penalty]
    assert_equal 96, total[:total_score]
    assert_equal "Yenilikçi Mühendis", total[:level]
    assert_equal "🏆 TRIZ Master", total[:badge]
  end

  def test_total_calculation_normalization_for_partial_scorable_stages
    # 2 scorable stages (raw penalty: 2 -> normalized: 2 * 3 / 2 = 3)
    s1 = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 2)
    s2 = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 0)
    s3 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)

    total = ScoreCalculator.calculate_total(stage_penalties: [s1, s2, s3])
    assert_equal 2, total[:scorable_count]
    assert_equal 2, total[:raw_penalty]
    assert_equal 3, total[:normalized_penalty]
    assert_equal 97, total[:total_score]
    refute_nil total[:message]

    # 1 scorable stage (raw penalty: 5 -> normalized: 5 * 3 / 1 = 15)
    s_single = ScoreCalculator::PenaltyResult.new(scorable: true, penalty: 5)
    s_err1 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)
    s_err2 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)

    total_single = ScoreCalculator.calculate_total(stage_penalties: [s_single, s_err1, s_err2])
    assert_equal 1, total_single[:scorable_count]
    assert_equal 5, total_single[:raw_penalty]
    assert_equal 15, total_single[:normalized_penalty]
    assert_equal 85, total_single[:total_score]
    assert_equal "Uzman Çözümcü", total_single[:level]
    assert_equal "🥇 Innovation Explorer", total_single[:badge]
  end

  def test_zero_scorable_stages_returns_unscored
    s1 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)
    s2 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)
    s3 = ScoreCalculator::PenaltyResult.new(scorable: false, penalty: 0)

    total = ScoreCalculator.calculate_total(stage_penalties: [s1, s2, s3])
    assert_equal 0, total[:scorable_count]
    assert_nil total[:total_score]
    assert_equal "Değerlendirilemedi", total[:level]
    assert_equal "Yok", total[:badge]
  end

  def test_level_and_badge_boundaries
    assert_equal "🏆 TRIZ Master", ScoreCalculator.determine_level_and_badge(100)[:badge]
    assert_equal "🏆 TRIZ Master", ScoreCalculator.determine_level_and_badge(95)[:badge]
    assert_equal "🥇 Innovation Explorer", ScoreCalculator.determine_level_and_badge(94)[:badge]
    assert_equal "🥇 Innovation Explorer", ScoreCalculator.determine_level_and_badge(85)[:badge]
    assert_equal "🥈 Problem Solver", ScoreCalculator.determine_level_and_badge(84)[:badge]
    assert_equal "🥈 Problem Solver", ScoreCalculator.determine_level_and_badge(70)[:badge]
    assert_equal "🥉 Apprentice", ScoreCalculator.determine_level_and_badge(69)[:badge]
    assert_equal "🥉 Apprentice", ScoreCalculator.determine_level_and_badge(50)[:badge]
    assert_equal "🔰 Beginner", ScoreCalculator.determine_level_and_badge(49)[:badge]
    assert_equal "🔰 Beginner", ScoreCalculator.determine_level_and_badge(0)[:badge]
  end

  def test_floating_point_tolerance_standard_competition_ranking
    # Tolerance threshold: 1e-6 (0.000001)
    # Case: A = 0.4000000, B = 0.4000005 (diff = 0.0000005 < 1e-6), C = 0.2000000
    probs = {
      "opt_a" => 0.4000000,
      "opt_b" => 0.4000005,
      "opt_c" => 0.2000000
    }
    outcome = make_success_outcome("opt_b", probs)

    res_a = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_a", outcome: outcome)
    res_b = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_b", outcome: outcome)
    res_c = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_c", outcome: outcome)

    # A and B share rank 1 because difference (0.0000005) <= 1e-6
    assert_equal 1, res_a.rank, "Option A should be rank 1 within tolerance"
    assert_equal 0, res_a.penalty
    assert_equal 1, res_b.rank, "Option B should be rank 1 within tolerance"
    assert_equal 0, res_b.penalty

    # C should be rank 3 because exactly two options have strictly higher probability (> 0.2 + 1e-6)
    assert_equal 3, res_c.rank, "Option C should be rank 3 (two options tied at rank 1)"
    assert_equal 5, res_c.penalty
  end

  def test_floating_point_tolerance_exceeding_threshold_breaks_tie
    # Case where difference strictly exceeds 1e-6:
    # X = 0.4000000, Y = 0.4000015 (diff = 0.0000015 > 1e-6)
    probs = {
      "opt_x" => 0.4000000,
      "opt_y" => 0.4000015,
      "opt_z" => 0.1999985
    }
    outcome = make_success_outcome("opt_y", probs)

    res_y = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_y", outcome: outcome)
    res_x = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_x", outcome: outcome)
    res_z = ScoreCalculator.calculate_stage_penalty(user_choice: "opt_z", outcome: outcome)

    # Y is strictly higher than X by > 1e-6, so Y is rank 1, X is rank 2, Z is rank 3
    assert_equal 1, res_y.rank
    assert_equal 0, res_y.penalty
    assert_equal 2, res_x.rank
    assert_equal 2, res_x.penalty
    assert_equal 3, res_z.rank
    assert_equal 5, res_z.penalty
  end
end
