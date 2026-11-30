# frozen_string_literal: true

require "json"
require_relative "cli/terminal"
require_relative "cli/scoreboard"
require_relative "decision/decision_client"
require_relative "scoring/score_calculator"
require_relative "triz/contradiction_matrix"
require_relative "triz/solution_mapper"

# Orchestrates the 4-step Yenilik Motoru engineering innovation workflow.
class Application
  attr_reader :history, :terminal, :decision_client, :matrix, :mapper

  def initialize(decision_client: nil,
                 terminal: Terminal.new,
                 matrix: ContradictionMatrix.new,
                 mapper: SolutionMapper.new,
                 data_dir: default_data_dir)
    @terminal = terminal
    @matrix = matrix
    @mapper = mapper
    @data_dir = data_dir
    @history = []
    @decision_client = decision_client || init_default_client
    load_catalog
  end

  def run
    @terminal.display_header

    loop do
      @terminal.puts("\n" + ("=" * 40))
      @terminal.puts(@terminal.color(:bold, "ANA MENÜ"))
      @terminal.puts("=" * 40)
      @terminal.puts("  [1] Yeni analiz başlat")
      @terminal.puts("  [2] Önceki analizleri görüntüle (#{@history.size} analiz)")
      @terminal.puts("  [3] Çıkış")

      choice = @terminal.prompt_text("\nSeçiminiz (1-3):")
      case choice
      when "1"
        run_analysis_flow
      when "2"
        show_history
      when "3", nil
        @terminal.puts("\nYenilik Motoru kapatılıyor. Başarılar dileriz!")
        break
      else
        @terminal.puts(@terminal.color(:red, "Geçersiz seçim. Lütfen 1, 2 veya 3 girin."))
      end
    end
  end

  def run_analysis_flow
    analysis_id = @history.size + 1
    @terminal.puts("\n" + ("=" * 50))
    @terminal.puts(@terminal.color(:cyan, @terminal.color(:bold, ">>> YENİ ANALİZ BAŞLATILDI (##{analysis_id}) <<<")))
    @terminal.puts("=" * 50)

    # -------------------------------------------------------------------------
    # ADIM 1: Problem / Niyet Girişi
    # -------------------------------------------------------------------------
    @terminal.puts("\n" + @terminal.color(:bold, "ADIM 1 – Problem / Niyet Girişi"))
    @terminal.puts("Çözmek istediğin mühendislik problemini veya iyileştirmek istediğin sistemi tanımla.")
    @terminal.puts(@terminal.color(:dim, "Örnek: 'Bir yazılım sisteminin yanıt süresini iyileştirmek istiyorum.'"))

    context = @terminal.prompt_text("Problem Niyeti:")
    return if context.nil?

    # -------------------------------------------------------------------------
    # ADIM 2: İyileştirilecek Parametre / Problem Seçimi
    # -------------------------------------------------------------------------
    @terminal.puts("\n" + @terminal.color(:bold, "ADIM 2 – İyileştirilecek Problem / Parametre Seçimi"))
    problem_options_map = @improving_problems.to_h { |p| [p["id"], p["label"]] }

    # Kullanıcı seçimi
    user_problem_id = @terminal.prompt_choice(
      "Bu niyet hangi mühendislik alanını/parametresini iyileştirmeyi hedefliyor?",
      @improving_problems
    )
    return if user_problem_id.nil?

    user_problem_obj = @improving_problems.find { |p| p["id"] == user_problem_id }
    user_problem_label = user_problem_obj ? user_problem_obj["label"] : user_problem_id

    # Model seçimi (kullanıcıya gösterilmez!)
    model_problem_outcome = @decision_client.decide(
      context: context,
      options: problem_options_map,
      instructions: "Verilen mühendislik problemi niyetine göre iyileştirilmek istenen en uygun kategoriyi seç."
    )

    # -------------------------------------------------------------------------
    # ADIM 3: Çelişki Seçimi
    # -------------------------------------------------------------------------
    @terminal.puts("\n" + @terminal.color(:bold, "ADIM 3 – Çelişki / Kötüleşen Parametre Seçimi"))
    @terminal.puts("Bu problem çözülürken hangi mühendislik özelliği olumsuz etkilenebilir?")
    contradiction_options_map = @worsening_contradictions.to_h { |c| [c["id"], c["label"]] }

    user_contradiction_id = @terminal.prompt_choice(
      "Olası olumsuz etki / çelişki nedir?",
      @worsening_contradictions
    )
    return if user_contradiction_id.nil?

    user_contradiction_obj = @worsening_contradictions.find { |c| c["id"] == user_contradiction_id }
    user_contradiction_label = user_contradiction_obj ? user_contradiction_obj["label"] : user_contradiction_id

    # Model çelişki kararı (kullanıcıya gösterilmez!)
    contradiction_context = "#{context}\nİyileştirilmek istenen ana parametre: #{user_problem_label}"
    model_contradiction_outcome = @decision_client.decide(
      context: contradiction_context,
      options: contradiction_options_map,
      instructions: "Bu iyileştirme gerçekleştirilirken kötüleşmesi veya çelişki oluşturması en muhtemel parametreyi seç."
    )

    # TRIZ Matris sorgusu
    imp_triz_id = user_problem_obj ? user_problem_obj["triz_parameter_id"] : nil
    wor_triz_id = user_contradiction_obj ? user_contradiction_obj["triz_parameter_id"] : nil

    cell_status = if imp_triz_id && wor_triz_id
                    @matrix.lookup(imp_triz_id, wor_triz_id)
                  else
                    CellStatus.new(principles: [], status: :unverified)
                  end

    # -------------------------------------------------------------------------
    # ADIM 4: TRIZ Çözümü ve Çözüm Seçimi
    # -------------------------------------------------------------------------
    @terminal.puts("\n" + @terminal.color(:bold, "ADIM 4 – TRIZ Çözümü ve Çözüm Adayı Seçimi"))
    display_triz_analysis(cell_status, imp_triz_id, wor_triz_id)

    solution_candidates = @mapper.build_candidates(cell_status)
    solution_options_map = solution_candidates.to_h { |s| [s["id"], s["label"]] }

    user_solution_id = @terminal.prompt_choice(
      "TRIZ analizine göre uygulanacak en uygun yazılım mühendisliği çözümünü seçin:",
      solution_candidates
    )
    return if user_solution_id.nil?

    user_solution_obj = solution_candidates.find { |s| s["id"] == user_solution_id }
    user_solution_label = user_solution_obj ? user_solution_obj["label"] : user_solution_id

    # Model çözüm kararı (kullanıcıya gösterilmez!)
    solution_context = "#{context}\nİyileştirilen: #{user_problem_label}\nÇelişki: #{user_contradiction_label}"
    model_solution_outcome = @decision_client.decide(
      context: solution_context,
      options: solution_options_map,
      instructions: "Verilen çelişki ve TRIZ analizine göre en uygun yazılım mühendisliği çözüm adayını seç."
    )

    # -------------------------------------------------------------------------
    # PUANLAMA VE KARNE OLUŞTURMA
    # -------------------------------------------------------------------------
    stage_problem_res = ScoreCalculator.calculate_stage_penalty(
      user_choice: user_problem_id,
      outcome: model_problem_outcome
    )
    stage_contradiction_res = ScoreCalculator.calculate_stage_penalty(
      user_choice: user_contradiction_id,
      outcome: model_contradiction_outcome
    )
    stage_solution_res = ScoreCalculator.calculate_stage_penalty(
      user_choice: user_solution_id,
      outcome: model_solution_outcome
    )

    stage_penalties = [stage_problem_res, stage_contradiction_res, stage_solution_res]
    total_score = ScoreCalculator.calculate_total(stage_penalties: stage_penalties)

    record = {
      id: analysis_id,
      context: context,
      stages: {
        problem: {
          user_id: user_problem_id,
          user_label: user_problem_label,
          model_label: problem_options_map[stage_problem_res.model_choice],
          label_map: problem_options_map,
          outcome: model_problem_outcome,
          penalty_result: stage_problem_res
        },
        contradiction: {
          user_id: user_contradiction_id,
          user_label: user_contradiction_label,
          model_label: contradiction_options_map[stage_contradiction_res.model_choice],
          label_map: contradiction_options_map,
          outcome: model_contradiction_outcome,
          penalty_result: stage_contradiction_res
        },
        solution: {
          user_id: user_solution_id,
          user_label: user_solution_label,
          model_label: solution_options_map[stage_solution_res.model_choice],
          label_map: solution_options_map,
          outcome: model_solution_outcome,
          penalty_result: stage_solution_res
        }
      },
      triz_analysis: {
        improving_id: imp_triz_id,
        worsening_id: wor_triz_id,
        cell_status: cell_status.status,
        principles: @mapper.classical_principles(cell_status.principles)
      },
      timings: {
        problem: model_problem_outcome&.latency_ms,
        contradiction: model_contradiction_outcome&.latency_ms,
        solution: model_solution_outcome&.latency_ms
      },
      score: total_score
    }

    @history << record

    # Karne gösterimi
    scoreboard = Scoreboard.new(terminal: @terminal)
    @terminal.puts("\n" + scoreboard.render(record))
    @terminal.wait_for_enter
  end

  def show_history
    if @history.empty?
      @terminal.puts(@terminal.color(:yellow, "\nHenüz tamamlanmış bir analiz bulunmamaktadır."))
      return
    end

    scoreboard = Scoreboard.new(terminal: @terminal)
    @terminal.puts("\n" + scoreboard.render_session_summary(@history))
  end

  private

  def display_triz_analysis(cell_status, imp_id, wor_id)
    if cell_status.not_applicable?
      @terminal.puts(@terminal.color(:dim, "⚠️ Aynı parametrelerin kendisiyle çelişkisi uygulanamaz (diyagonal hücre)."))
    elsif cell_status.empty_verified?
      @terminal.puts(@terminal.color(:yellow, "ℹ️ Bu çelişki çifti için Altshuller matrisinde doğrulanmış prensip hücresi boştur."))
    elsif cell_status.unverified?
      @terminal.puts(@terminal.color(:dim, "ℹ️ Bu çelişki çifti kaynaklarda doğrulanmamıştır; genel yazılım çözüm adayları sunulmaktadır."))
    elsif cell_status.verified?
      principles = @mapper.classical_principles(cell_status.principles)
      @terminal.puts(@terminal.color(:green, "✓ TRIZ Matrisinden #{principles.size} yenilik prensibi belirlendi:"))
      principles.each do |p|
        @terminal.puts("  • No #{p[:id]}: #{@terminal.color(:bold, p[:name_tr])} (#{p[:name_en]})")
      end
    end
    @terminal.puts
  end

  def load_catalog
    problems_path = File.join(@data_dir, "engineering_problems.json")
    data = JSON.parse(File.read(problems_path, encoding: "UTF-8"))
    @improving_problems = data.fetch("improving_problems")
    @worsening_contradictions = data.fetch("worsening_contradictions")
  end

  def init_default_client
    DecisionClient.from_env
  rescue StandardError => e
    # If environment variables are missing or misconfigured, DecisionClient will produce clean api_error outcomes
    # rather than failing on boot.
    require_relative "decision/typesafe_client"
    TypeSafeClient.new(api_key: nil)
  end

  def default_data_dir
    cwd_data = File.join(Dir.pwd, "lib", "data")
    return cwd_data if File.directory?(cwd_data)

    File.expand_path("data", __dir__)
  end
end
