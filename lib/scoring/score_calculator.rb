# frozen_string_literal: true

# Calculates user score based on Decision API model probabilities and outcome states.
# Uses Standard Competition Ranking for tied probabilities and excludes non-success stages.
class ScoreCalculator
  STAGE_WEIGHT = 30 # Maximum penalty across 3 stages
  MAX_SCORE = 100

  LEVELS = [
    { range: (95..100), level: "Yenilikçi Mühendis", badge: "🏆 TRIZ Master" },
    { range: (85..94),  level: "Uzman Çözümcü",    badge: "🥇 Innovation Explorer" },
    { range: (70..84),  level: "Gelişen Analist",   badge: "🥈 Problem Solver" },
    { range: (50..69),  level: "Çırak Mühendis",    badge: "🥉 Apprentice" },
    { range: (0..49),   level: "Keşifçi",           badge: "🔰 Beginner" }
  ].freeze

  PenaltyResult = Struct.new(
    :user_choice,
    :model_choice,
    :rank,
    :penalty,
    :probabilities,
    :confidence,
    :scorable,
    :excluded_reason,
    keyword_init: true
  )

  # Calculates penalty for a single decision stage.
  # If outcome is not :success, stage is excluded from scoring (scorable: false).
  def self.calculate_stage_penalty(user_choice:, outcome:)
    user_str = user_choice.to_s

    unless outcome&.success?
      reason = outcome ? (outcome.message || outcome.status.to_s) : "Model kararı bulunamadı"
      return PenaltyResult.new(
        user_choice: user_str,
        model_choice: outcome&.result&.selected_option,
        rank: nil,
        penalty: 0,
        probabilities: outcome&.result&.probabilities || {},
        confidence: outcome&.result&.confidence,
        scorable: false,
        excluded_reason: reason
      )
    end

    result = outcome.result
    probabilities = result.probabilities || {}
    user_prob = probabilities[user_str].to_f

    # Standard Competition Ranking: rank = (count of options with strictly higher probability) + 1
    strictly_higher_count = probabilities.values.count { |p| p.to_f > user_prob + 1e-6 }
    rank = strictly_higher_count + 1

    penalty = penalty_for_rank(rank)

    PenaltyResult.new(
      user_choice: user_str,
      model_choice: result.selected_option,
      rank: rank,
      penalty: penalty,
      probabilities: probabilities,
      confidence: result.confidence,
      scorable: true,
      excluded_reason: nil
    )
  end

  # Calculates overall score across all completed stages.
  # Normalizes penalty if 1 or 2 stages are scorable out of 3.
  def self.calculate_total(stage_penalties:)
    scorable_stages = stage_penalties.select(&:scorable)
    total_stages = stage_penalties.size
    scorable_count = scorable_stages.size

    if scorable_count.zero?
      return {
        total_stages: total_stages,
        scorable_count: 0,
        raw_penalty: 0,
        normalized_penalty: 0,
        total_score: nil,
        level: "Değerlendirilemedi",
        badge: "Yok",
        message: "Puanlama yapılamadı (tüm aşamalar API hatası veya belirsizlik nedeniyle hariç tutuldu)"
      }
    end

    raw_penalty = scorable_stages.sum(&:penalty)

    # Normalize penalty to 3-stage baseline (max 30 penalty)
    normalized_penalty = if scorable_count == 3
                           raw_penalty
                         else
                           (raw_penalty * (3.0 / scorable_count)).round
                         end

    total_score = [MAX_SCORE - normalized_penalty, 0].max
    meta = determine_level_and_badge(total_score)

    {
      total_stages: total_stages,
      scorable_count: scorable_count,
      raw_penalty: raw_penalty,
      normalized_penalty: normalized_penalty,
      total_score: total_score,
      level: meta[:level],
      badge: meta[:badge],
      message: scorable_count < 3 ? "#{total_stages - scorable_count} aşama puanlama dışı tutularak normalleştirildi" : nil
    }
  end

  def self.penalty_for_rank(rank)
    case rank
    when 1 then 0
    when 2 then 2
    when 3 then 5
    else 10
    end
  end

  def self.determine_level_and_badge(score)
    return { level: "Değerlendirilemedi", badge: "Yok" } if score.nil?

    clamped = score.clamp(0, 100)
    match = LEVELS.find { |l| l[:range].include?(clamped) }
    match || { level: "Keşifçi", badge: "🔰 Beginner" }
  end
end
