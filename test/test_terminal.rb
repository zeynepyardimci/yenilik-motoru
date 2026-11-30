# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "stringio"
require "cli/terminal"

class TestTerminal < Minitest::Test
  def test_color_formatting_and_no_color_environment
    out = StringIO.new
    term = Terminal.new(input: StringIO.new, output: out)

    # When NO_COLOR is not active and output is mocked
    colored = term.color(:green, "Başarılı")
    assert_includes colored, "Başarılı"

    # Test with NO_COLOR set
    begin
      ENV["NO_COLOR"] = "1"
      no_color_term = Terminal.new(input: StringIO.new, output: out)
      plain = no_color_term.color(:green, "Başarılı")
      assert_equal "Başarılı", plain
    ensure
      ENV.delete("NO_COLOR")
    end
  end

  def test_prompt_text_rejects_empty_input_until_valid
    # First empty line, second whitespace, third valid text
    input = StringIO.new("\n   \nElektrikli araç batarya optimizasyonu\n")
    out = StringIO.new
    term = Terminal.new(input: input, output: out)

    result = term.prompt_text("Problem:")
    assert_equal "Elektrikli araç batarya optimizasyonu", result
    assert_includes out.string, "Giriş boş olamaz"
  end

  def test_prompt_choice_rejects_invalid_numbers_until_valid
    # Input sequence: "abc", "99", "2"
    input = StringIO.new("abc\n99\n2\n")
    out = StringIO.new
    term = Terminal.new(input: input, output: out)

    options = [
      { id: "opt_a", label: "Performans" },
      { id: "opt_b", label: "Güvenilirlik" },
      { id: "opt_c", label: "Bakım" }
    ]

    selected_id = term.prompt_choice("Seçim yapın:", options)
    assert_equal "opt_b", selected_id
    assert_includes out.string, "Geçersiz seçim!"
    assert_includes out.string, "Seçildi: Güvenilirlik"
  end

  def test_prompt_choice_handles_hash_options
    input = StringIO.new("1\n")
    out = StringIO.new
    term = Terminal.new(input: input, output: out)

    opts_hash = { "perf" => "Performans", "sec" => "Güvenlik" }
    selected = term.prompt_choice("Test:", opts_hash)
    assert_equal "perf", selected
  end
end
