# frozen_string_literal: true

require_relative "terminal"

# Formats and renders the gamified innovation scorecards in the terminal.
class Scoreboard
  def initialize(terminal: Terminal.new)
    @terminal = terminal
  end

  def render(analysis)
    lines = []
    lines << "=" * 54
    lines << @terminal.color(:cyan, @terminal.color(:bold, "           YENİLİK MOTORU KARNESİ"))
    lines << "=" * 54
    lines << "Analiz No      : ##{analysis[:id]}"
    lines << "Problem Niyeti : #{@terminal.color(:bold, truncate(analysis[:context], 60))}"
    lines << "-" * 54

    # Stage 1: Problem Selection
    lines << @terminal.color(:yellow, @terminal.color(:bold, "1. PROBLEM / PARAMETRE SEÇİMİ"))
    lines.concat(format_stage_comparison(analysis[:stages][:problem]))
    lines << ""

    # Stage 2: Contradiction Selection
    lines << @terminal.color(:yellow, @terminal.color(:bold, "2. ÇELİŞKİ / KÖTÜLEŞEN PARAMETRE"))
    lines.concat(format_stage_comparison(analysis[:stages][:contradiction]))
    lines << ""

    # Stage 3: TRIZ Solution Selection
    lines << @terminal.color(:yellow, @terminal.color(:bold, "3. TRIZ ÇÖZÜM ADAYI SEÇİMİ"))
    lines.concat(format_stage_comparison(analysis[:stages][:solution]))
    lines << "-" * 54

    # TRIZ Matrix & Principles Summary
    lines << @terminal.color(:magenta, @terminal.color(:bold, "TRIZ MATRİS VE ÇÖZÜM ANALİZİ"))
    matrix_info = analysis[:triz_analysis]
    if matrix_info
      lines << "Matris Hücresi : (#{matrix_info[:improving_id]}, #{matrix_info[:worsening_id]})"
      lines << "Hücre Statüsü  : #{format_cell_status(matrix_info[:cell_status])}"
      if matrix_info[:principles] && !matrix_info[:principles].empty?
        lines << "Önerilen Klasik TRIZ Prensipleri:"
        matrix_info[:principles].each do |p|
          lines << "  • No #{p[:id]}: #{@terminal.color(:bold, p[:name_tr])} (#{p[:name_en]})"
          lines << "    #{p[:classic_description]}"
        end
      end
    end
    lines << "-" * 54

    # Performance & System 1 vs System 2 Comparison
    timings = analysis[:timings] || {}
    total_latency = timings.values.compact.sum.round(2)
    lines << @terminal.color(:cyan, @terminal.color(:bold, "PERFORMANS VE GECİKME ÖLÇÜMÜ (System 1)"))
    lines << "  Problem Kararı   : #{format_ms(timings[:problem])}"
    lines << "  Çelişki Kararı   : #{format_ms(timings[:contradiction])}"
    lines << "  Çözüm Kararı     : #{format_ms(timings[:solution])}"
    lines << "  Toplam System 1  : #{@terminal.color(:bold, "#{total_latency} ms")}"
    lines << ""
    lines << @terminal.color(:dim, "  System 2 Referansı (Ders Demosu) : ~10.000 ms (~10 saniye, serbest metin)")
    lines << @terminal.color(:dim, "  System 1 Avantajı                : Hızlı, kapalı seçenek, deterministik olasılık")
    lines << "-" * 54

    # Scoring & Gamification Summary
    score = analysis[:score]
    lines << @terminal.color(:bold, "PUANLAMA VE OYUNLAŞTIRMA ÖZETİ")
    lines << "Puanlanan Aşama   : #{score[:scorable_count]} / #{score[:total_stages]}"
    if score[:total_score].nil?
      lines << @terminal.color(:red, "Toplam Puan       : Değerlendirilemedi (Tüm aşamalar hariç tutuldu)")
    else
      lines << "Ham Ceza Puanı    : #{score[:raw_penalty]}"
      lines << "Normalleştirilmiş : #{score[:normalized_penalty]} ceza" if score[:scorable_count] < 3
      lines << "Toplam Puan       : #{@terminal.color(:green, @terminal.color(:bold, "#{score[:total_score]} / 100"))}"
      lines << "Seviye            : #{@terminal.color(:bold, score[:level])}"
      lines << "Kazanılan Rozet   : #{@terminal.color(:yellow, @terminal.color(:bold, score[:badge]))}"
    end

    if score[:message]
      lines << @terminal.color(:yellow, "⚠️ Not: #{score[:message]}")
    end

    lines << "=" * 54
    lines.join("\n")
  end

  def render_session_summary(session_history)
    lines = []
    lines << "=" * 54
    lines << @terminal.color(:cyan, @terminal.color(:bold, "OTURUM ÖZETİ (Tüm Analizler)"))
    lines << "=" * 54
    lines << "Tamamlanan Analiz Sayısı : #{session_history.size}"

    scorable_scores = session_history.filter_map { |a| a.dig(:score, :total_score) }
    if scorable_scores.empty?
      lines << "Ortalama Puan            : -"
    else
      avg = (scorable_scores.sum.to_f / scorable_scores.size).round(1)
      lines << "Ortalama Puan            : #{@terminal.color(:bold, "#{avg} / 100")}"
    end

    lines << "-" * 54
    session_history.each do |a|
      sc = a[:score]
      pts = sc[:total_score] ? "#{sc[:total_score]} Puan (#{sc[:badge]})" : "Puanlanamadı"
      lines << "##{a[:id]} | #{truncate(a[:context], 28)} | #{pts}"
    end
    lines << "=" * 54
    lines.join("\n")
  end

  private

  def format_stage_comparison(stage_data)
    return ["  (Veri bulunamadı)"] unless stage_data

    penalty_res = stage_data[:penalty_result]
    lines = []

    lines << "  Senin Seçimin : #{@terminal.color(:bold, stage_data[:user_label] || penalty_res.user_choice)}"

    if penalty_res.scorable
      lines << "  Model Seçimi  : #{@terminal.color(:bold, stage_data[:model_label] || penalty_res.model_choice)}"
      lines << "  Model Güveni  : %#{((penalty_res.confidence || 0.0) * 100).round(1)}"
      lines << "  Sıralama      : #{penalty_res.rank}. tercih (Ceza: #{penalty_res.penalty} puan)"
      lines << "  Olasılıklar   : #{format_probabilities(penalty_res.probabilities, stage_data[:label_map])}"
    else
      lines << "  Model Durumu  : #{@terminal.color(:yellow, penalty_res.excluded_reason || 'Puanlama dışı')}"
      lines << "  Sonuç         : #{@terminal.color(:dim, '⊘ Bu aşama puanlama dışı bırakıldı')}"
    end

    lines
  end

  def format_probabilities(probs, label_map = nil)
    return "-" if probs.nil? || probs.empty?

    sorted = probs.sort_by { |_, p| -p.to_f }
    sorted.map do |k, p|
      lbl = label_map ? (label_map[k] || k) : k
      "#{lbl}: %#{((p || 0.0) * 100).round(1)}"
    end.join(" | ")
  end

  def format_cell_status(status)
    case status&.to_sym
    when :verified
      @terminal.color(:green, "Doğrulanmış (verified)")
    when :empty_verified
      @terminal.color(:yellow, "Doğrulanmış Boş (empty_verified)")
    when :not_applicable
      @terminal.color(:dim, "Uygulanamaz (not_applicable - diyagonal)")
    when :unverified
      @terminal.color(:red, "Doğrulanmamış (unverified)")
    else
      status.to_s
    end
  end

  def format_ms(val)
    val ? "#{val.round(2)} ms" : "-"
  end

  def truncate(text, max_len)
    str = text.to_s.strip
    str.length > max_len ? "#{str[0...max_len - 3]}..." : str
  end
end
