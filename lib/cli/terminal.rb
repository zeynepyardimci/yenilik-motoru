# frozen_string_literal: true

# Terminal user interface handling ANSI color rendering, prompts, and formatted outputs.
class Terminal
  ANSI_CODES = {
    reset: "\e[0m",
    bold: "\e[1m",
    dim: "\e[2m",
    red: "\e[31m",
    green: "\e[32m",
    yellow: "\e[33m",
    blue: "\e[34m",
    magenta: "\e[35m",
    cyan: "\e[36m",
    white: "\e[37m"
  }.freeze

  attr_reader :input, :output

  def initialize(input: $stdin, output: $stdout)
    @input = input
    @output = output
    @no_color = ENV.key?("NO_COLOR") || !output_tty?
  end

  def output_tty?
    @output.respond_to?(:tty?) && @output.tty?
  end

  def color(name, text)
    return text.to_s if @no_color

    code = ANSI_CODES[name.to_sym] || ""
    "#{code}#{text}#{ANSI_CODES[:reset]}"
  end

  def print(text)
    @output.print(text)
  end

  def puts(text = "")
    @output.puts(text)
  end

  def display_header
    puts "=" * 50
    puts color(:cyan, color(:bold, "YENİLİK MOTORU"))
    puts color(:cyan, "Software Engineering Innovation Engine")
    puts "=" * 50
    puts color(:dim, "System 1 (Decision API) + TRIZ + Human Judgment")
    puts
  end

  def prompt_text(prompt, allow_empty: false)
    loop do
      @output.print("#{color(:yellow, prompt)} ")
      line = @input.gets&.strip

      if line.nil?
        return nil
      elsif line.empty? && !allow_empty
        puts color(:red, "Giriş boş olamaz. Lütfen bir metin girin.")
      else
        return line
      end
    end
  end

  # Prompts user to select from a list of options.
  # options can be an Array of Hashes, Array of Strings, or Hash of id => label.
  def prompt_choice(prompt_msg, options)
    list = normalize_options(options)
    raise ArgumentError, "Options cannot be empty" if list.empty?

    puts color(:yellow, prompt_msg)
    list.each_with_index do |opt, idx|
      num = color(:bold, "[#{idx + 1}]")
      label = opt[:label] || opt[:id]
      desc = opt[:desc] ? " - #{color(:dim, opt[:desc])}" : ""
      puts "  #{num} #{label}#{desc}"
    end

    loop do
      @output.print("\n#{color(:yellow, 'Seçiminiz')} (1-#{list.size}): ")
      raw = @input.gets&.strip
      return nil if raw.nil?

      if raw =~ /^\d+$/
        num = raw.to_i
        if num.between?(1, list.size)
          chosen = list[num - 1]
          puts "Seçildi: #{color(:green, chosen[:label] || chosen[:id])}\n"
          return chosen[:id]
        end
      end

      puts color(:red, "Geçersiz seçim! Lütfen 1 ile #{list.size} arasında bir numara girin.")
    end
  end

  def wait_for_enter(msg = "Devam etmek için Enter'a basın...")
    @output.print("\n#{color(:dim, msg)}")
    @input.gets
    puts
  end

  private

  def normalize_options(options)
    case options
    when Array
      options.map do |item|
        if item.is_a?(Hash)
          {
            id: item[:id] || item["id"],
            label: item[:label] || item["label"] || item[:name_tr] || item["name_tr"],
            desc: item[:description] || item["description"]
          }
        else
          { id: item.to_s, label: item.to_s, desc: nil }
        end
      end
    when Hash
      options.map do |k, v|
        { id: k.to_s, label: v.to_s, desc: nil }
      end
    else
      []
    end
  end
end
