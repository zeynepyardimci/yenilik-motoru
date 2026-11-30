# frozen_string_literal: true

require "json"
require_relative "cell_status"
require_relative "parameter"

# Deterministic 39x39 TRIZ Contradiction Matrix backed by JSON data files.
class ContradictionMatrix
  VALID_PARAMETER_RANGE = (1..39).freeze

  attr_reader :metadata

  def initialize(data_dir: default_data_dir)
    @data_dir = data_dir
    @parameters = load_parameters
    @principles = load_principles
    matrix_data = load_json("triz_matrix.json")
    @metadata = matrix_data.fetch("metadata", {})
    @cells = matrix_data.fetch("cells")
  end

  # Looks up the contradiction cell for an improving and worsening parameter pair.
  # Diagonal lookups (improving_id == worsening_id) return :not_applicable.
  def lookup(improving_id, worsening_id)
    imp = validate_parameter_id!(improving_id)
    wor = validate_parameter_id!(worsening_id)

    return CellStatus.new(principles: [], status: :not_applicable) if imp == wor

    cell_data = @cells["#{imp},#{wor}"]
    return CellStatus.new(principles: [], status: :unverified) if cell_data.nil?

    CellStatus.new(
      principles: cell_data.fetch("principles"),
      status: cell_data.fetch("status").to_sym
    )
  end

  def parameter(id)
    validated_id = validate_parameter_id!(id)
    @parameters.fetch(validated_id)
  end

  def parameter_name(id)
    param = parameter(id)
    "#{param.name_tr} (#{param.name_en})"
  end

  def all_parameters
    @parameters.values.sort_by(&:id)
  end

  def principle(id)
    @principles.fetch(Integer(id))
  rescue KeyError, ArgumentError, TypeError
    raise ArgumentError, "Invalid TRIZ principle ID: #{id.inspect}"
  end

  def all_principles
    @principles.values.sort_by { |p| p.fetch("id") }
  end

  def cell_counts
    counts = Hash.new(0)
    @cells.each_value do |cell|
      counts[cell.fetch("status").to_sym] += 1
    end
    counts[:total] = @cells.size
    counts
  end

  private

  def validate_parameter_id!(id)
    int_id = Integer(id)
    unless VALID_PARAMETER_RANGE.include?(int_id)
      raise ArgumentError, "TRIZ parameter ID must be between 1 and 39, got: #{id.inspect}"
    end

    int_id
  rescue ArgumentError, TypeError
    raise ArgumentError, "Invalid TRIZ parameter ID: #{id.inspect}"
  end

  def load_parameters
    data = load_json("triz_parameters.json")
    data.fetch("parameters").each_with_object({}) do |row, hash|
      param = Parameter.new(
        id: row.fetch("id"),
        name_en: row.fetch("name_en"),
        name_tr: row.fetch("name_tr"),
        classic_description: row.fetch("classic_description"),
        software_mapping: row.fetch("software_mapping"),
        software_examples: row.fetch("software_examples", [])
      )
      hash[param.id] = param
    end
  end

  def load_principles
    data = load_json("triz_principles.json")
    data.fetch("principles").each_with_object({}) do |row, hash|
      hash[Integer(row.fetch("id"))] = row
    end
  end

  def load_json(filename)
    path = File.join(@data_dir, filename)
    JSON.parse(File.read(path, encoding: "UTF-8"))
  end

  def default_data_dir
    cwd_data = File.join(Dir.pwd, "lib", "data")
    return cwd_data if File.directory?(cwd_data)

    File.expand_path("../data", __dir__)
  end
end
