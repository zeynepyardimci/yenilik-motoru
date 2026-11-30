# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "stringio"
require "application"
require "decision/decision_outcome"
require "decision/response_normalizer"

# Stub DecisionClient for controlled, deterministic application tests.
class FakeAppDecisionClient
  attr_accessor :force_error, :call_log

  def initialize(default_choice: nil, force_error: false)
    @default_choice = default_choice
    @force_error = force_error
    @call_log = []
  end

  def decide(context:, options:, instructions:)
    @call_log << { context: context, options: options, instructions: instructions }

    if @force_error
      return DecisionOutcome.new(
        status: :api_error,
        error_type: :http_error,
        message: "Simulated API error",
        latency_ms: 50.0
      )
    end

    keys = options.keys.map(&:to_s)
    chosen = @default_choice && keys.include?(@default_choice) ? @default_choice : keys.first

    # Distribute probabilities: chosen gets 0.70, others share 0.30
    other_keys = keys - [chosen]
    probs = { chosen => 0.70 }
    if other_keys.any?
      share = (0.30 / other_keys.size).round(4)
      other_keys.each { |k| probs[k] = share }
      # Adjust rounding difference to exact 1.0
      diff = 1.0 - probs.values.sum
      probs[chosen] = (probs[chosen] + diff).round(4)
    end

    result = ResponseNormalizer::DecisionResult.new(
      status: :success,
      selected_option: chosen,
      probabilities: probs,
      confidence: 0.85,
      latency_ms: 120.0,
      provider: "fake",
      model: "fake-jev",
      raw_response: "{}"
    )

    DecisionOutcome.new(status: :success, result: result, latency_ms: 120.0)
  end
end

class TestApplication < Minitest::Test
  def build_app(input_script, fake_client = FakeAppDecisionClient.new)
    input = StringIO.new(input_script)
    output = StringIO.new
    terminal = Terminal.new(input: input, output: output)
    app = Application.new(decision_client: fake_client, terminal: terminal)
    [app, output, fake_client]
  end

  def test_full_four_step_analysis_flow_and_scorecard
    # Script:
    # 1: Start new analysis
    # Problem text: "Web sunucusu gecikme süresi yüksek"
    # Step 2 (Problem): Choose 1 (Performans)
    # Step 3 (Contradiction): Choose 1 (Sistem karmaşıklığı)
    # Step 4 (Solution): Choose 1 (Önbellekleme)
    # Enter to continue from scoreboard
    # 3: Exit
    script = [
      "1",
      "Web sunucusu gecikme süresi yüksek",
      "1",
      "1",
      "1",
      "",
      "3"
    ].join("\n") + "\n"

    app, output, client = build_app(script)
    app.run

    out_str = output.string
    assert_includes out_str, "ADIM 1 – Problem / Niyet Girişi"
    assert_includes out_str, "ADIM 2 – İyileştirilecek Problem / Parametre Seçimi"
    assert_includes out_str, "ADIM 3 – Çelişki / Kötüleşen Parametre Seçimi"
    assert_includes out_str, "ADIM 4 – TRIZ Çözümü ve Çözüm Adayı Seçimi"
    assert_includes out_str, "YENİLİK MOTORU KARNESİ"
    assert_includes out_str, "🏆 TRIZ Master"

    assert_equal 1, app.history.size
    record = app.history.first
    assert_equal "Web sunucusu gecikme süresi yüksek", record[:context]
    assert_equal 3, client.call_log.size
  end

  def test_rejects_empty_problem_input_and_invalid_choices
    # Script:
    # 1: Start analysis
    # Empty problem, then whitespace, then valid problem
    # Step 2: Invalid number "99", non-numeric "abc", then "1"
    # Step 3: Choose "1"
    # Step 4: Choose "1"
    # Enter
    # 3: Exit
    script = [
      "1",
      "",
      "   ",
      "API bellek darboğazı",
      "99",
      "abc",
      "1",
      "1",
      "1",
      "",
      "3"
    ].join("\n") + "\n"

    app, output, = build_app(script)
    app.run

    out_str = output.string
    assert_includes out_str, "Giriş boş olamaz"
    assert_includes out_str, "Geçersiz seçim!"
    assert_equal 1, app.history.size
  end

  def test_model_decision_is_independent_and_not_shown_before_user_choice
    client = FakeAppDecisionClient.new(default_choice: "reliability")
    # User selects 1 (performance), while model selects "reliability"
    script = [
      "1",
      "Yüksek trafikli ödeme sistemi",
      "1", # performance
      "1", # complexity
      "1", # caching
      "",
      "3"
    ].join("\n") + "\n"

    app, output, = build_app(script, client)
    app.run

    record = app.history.first
    prob_stage = record[:stages][:problem]

    # User choice is recorded independently from model choice
    assert_equal "performance", prob_stage[:user_id]
    assert_equal "reliability", prob_stage[:penalty_result].model_choice

    # Model answer was hidden during Step 2 prompt
    out_str = output.string
    step2_idx = out_str.index("ADIM 2")
    step3_idx = out_str.index("ADIM 3")
    step2_output = out_str[step2_idx...step3_idx]

    # In Step 2 prompt area, model outcome or probabilities should not appear
    refute_includes step2_output, "Model Seçimi"
    refute_includes step2_output, "Model Güveni"
  end

  def test_api_error_does_not_break_flow_and_excludes_stage_from_scoring
    error_client = FakeAppDecisionClient.new(force_error: true)
    script = [
      "1",
      "Mobil uygulama çökme sorunu",
      "1",
      "1",
      "1",
      "",
      "3"
    ].join("\n") + "\n"

    app, output, = build_app(script, error_client)
    app.run

    out_str = output.string
    assert_includes out_str, "YENİLİK MOTORU KARNESİ"
    assert_includes out_str, "Puanlama yapılamadı"

    record = app.history.first
    score = record[:score]
    assert_equal 0, score[:scorable_count]
    assert_nil score[:total_score]
    assert_equal "Değerlendirilemedi", score[:level]
  end

  def test_triz_matrix_cell_statuses_handled_correctly
    # Test verified cell (9, 36) -> Performance (triz 9) vs Complexity (triz 36)
    script1 = [
      "1",
      "Algoritma optimizasyonu",
      "1", # performance (triz 9)
      "1", # complexity (triz 36)
      "1",
      "",
      "3"
    ].join("\n") + "\n"

    app1, output1, = build_app(script1)
    app1.run
    assert_includes output1.string, "TRIZ Matrisinden"
    assert_includes output1.string, "Önceden eylem"

    # Test empty_verified cell (25, 9)
    # Note: We can verify via unit mapping or app execution
    rec = app1.history.first
    assert_equal :verified, rec[:triz_analysis][:cell_status]
  end

  def test_multiple_analysis_rounds_persisted_in_session
    script = [
      "1", # round 1
      "Analiz Bir - Veritabanı sorgu yavaşlığı",
      "1",
      "1",
      "1",
      "",
      "1", # round 2
      "Analiz İki - Mikroservis dağıtım karmaşıklığı",
      "2",
      "2",
      "2",
      "",
      "2", # show history
      "3"  # exit
    ].join("\n") + "\n"

    app, output, = build_app(script)
    app.run

    assert_equal 2, app.history.size
    assert_equal 1, app.history[0][:id]
    assert_equal 2, app.history[1][:id]

    out_str = output.string
    assert_includes out_str, "OTURUM ÖZETİ"
    assert_includes out_str, "Tamamlanan Analiz Sayısı : 2"
    assert_includes out_str, "#1 | Analiz Bir - Veritabanı"
    assert_includes out_str, "#2 | Analiz İki - Mikroservis"
  end

  def test_show_history_when_empty
    script = ["2", "3"].join("\n") + "\n"
    app, output, = build_app(script)
    app.run

    assert_includes output.string, "Henüz tamamlanmış bir analiz bulunmamaktadır."
  end
end
