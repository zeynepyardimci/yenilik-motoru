# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "stringio"
require "cli/scoreboard"
require "cli/terminal"
require "scoring/score_calculator"

class TestScoreboard < Minitest::Test
  def setup
    @terminal = Terminal.new(input: StringIO.new, output: StringIO.new)
    @scoreboard = Scoreboard.new(terminal: @terminal)
  end

  def test_renders_full_scorecard_with_all_sections
    record = {
      id: 1,
      context: "Web uygulaması yanıt süresi yüksek",
      stages: {
        problem: {
          user_label: "Performans",
          model_label: "Performans",
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "performance",
            model_choice: "performance",
            rank: 1,
            penalty: 0,
            probabilities: { "performance" => 0.80, "scalability" => 0.20 },
            confidence: 0.85,
            scorable: true
          )
        },
        contradiction: {
          user_label: "Sistem karmaşıklığı",
          model_label: "Bellek ve kaynak tüketimi",
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "complexity",
            model_choice: "memory_cost",
            rank: 2,
            penalty: 2,
            probabilities: { "memory_cost" => 0.60, "complexity" => 0.30, "other" => 0.10 },
            confidence: 0.75,
            scorable: true
          )
        },
        solution: {
          user_label: "Önbellekleme (Caching)",
          model_label: "Önbellekleme (Caching)",
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "caching",
            model_choice: "caching",
            rank: 1,
            penalty: 0,
            probabilities: { "caching" => 0.70, "async_queue" => 0.20, "other" => 0.10 },
            confidence: 0.80,
            scorable: true
          )
        }
      },
      triz_analysis: {
        improving_id: 9,
        worsening_id: 36,
        cell_status: :verified,
        principles: [
          { id: 10, name_tr: "Önceden eylem", name_en: "Preliminary action", classic_description: "Do it beforehand." }
        ]
      },
      timings: { problem: 120.5, contradiction: 140.2, solution: 110.1 },
      score: {
        total_stages: 3,
        scorable_count: 3,
        raw_penalty: 2,
        normalized_penalty: 2,
        total_score: 98,
        level: "Yenilikçi Mühendis",
        badge: "🏆 TRIZ Master",
        message: nil
      }
    }

    rendered = @scoreboard.render(record)

    assert_includes rendered, "YENİLİK MOTORU KARNESİ"
    assert_includes rendered, "Web uygulaması yanıt süresi yüksek"
    assert_includes rendered, "Performans"
    assert_includes rendered, "1. tercih (Ceza: 0 puan)"
    assert_includes rendered, "Doğrulanmış (verified)"
    assert_includes rendered, "Önceden eylem"
    assert_includes rendered, "370.8 ms" # total timing
    assert_includes rendered, "~10.000 ms" # System 2 reference
    assert_includes rendered, "98 / 100"
    assert_includes rendered, "🏆 TRIZ Master"
  end

  def test_renders_scorecard_with_excluded_stage_and_cell_statuses
    record = {
      id: 2,
      context: "Veritabanı bağlantı havuzu tükeniyor",
      stages: {
        problem: {
          user_label: "Güvenilirlik",
          model_label: nil,
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "reliability",
            model_choice: nil,
            rank: nil,
            penalty: 0,
            probabilities: {},
            confidence: nil,
            scorable: false,
            excluded_reason: "API Hatası: timeout"
          )
        },
        contradiction: {
          user_label: "Sistem karmaşıklığı",
          model_label: "Sistem karmaşıklığı",
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "complexity",
            model_choice: "complexity",
            rank: 1,
            penalty: 0,
            probabilities: { "complexity" => 0.85, "other" => 0.15 },
            confidence: 0.90,
            scorable: true
          )
        },
        solution: {
          user_label: "Circuit Breaker",
          model_label: "Circuit Breaker",
          penalty_result: ScoreCalculator::PenaltyResult.new(
            user_choice: "circuit_breaker",
            model_choice: "circuit_breaker",
            rank: 1,
            penalty: 0,
            probabilities: { "circuit_breaker" => 0.80, "other" => 0.20 },
            confidence: 0.85,
            scorable: true
          )
        }
      },
      triz_analysis: {
        improving_id: 25,
        worsening_id: 9,
        cell_status: :empty_verified,
        principles: []
      },
      timings: { problem: 1000.0, contradiction: 150.0, solution: 130.0 },
      score: {
        total_stages: 3,
        scorable_count: 2,
        raw_penalty: 0,
        normalized_penalty: 0,
        total_score: 100,
        level: "Yenilikçi Mühendis",
        badge: "🏆 TRIZ Master",
        message: "1 aşama puanlama dışı tutularak normalleştirildi"
      }
    }

    rendered = @scoreboard.render(record)

    assert_includes rendered, "API Hatası: timeout"
    assert_includes rendered, "Bu aşama puanlama dışı bırakıldı"
    assert_includes rendered, "Doğrulanmış Boş (empty_verified)"
    assert_includes rendered, "1 aşama puanlama dışı tutularak normalleştirildi"
  end

  def test_renders_session_summary_for_multiple_analyses
    history = [
      { id: 1, context: "Problem A", score: { total_score: 96, badge: "🏆 TRIZ Master" } },
      { id: 2, context: "Problem B", score: { total_score: 84, badge: "🥈 Problem Solver" } }
    ]

    summary = @scoreboard.render_session_summary(history)

    assert_includes summary, "OTURUM ÖZETİ"
    assert_includes summary, "Tamamlanan Analiz Sayısı : 2"
    assert_includes summary, "Ortalama Puan            : 90.0 / 100"
    assert_includes summary, "#1 | Problem A | 96 Puan"
    assert_includes summary, "#2 | Problem B | 84 Puan"
  end
end
