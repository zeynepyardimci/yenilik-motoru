# frozen_string_literal: true

require "json"

# Maps classical TRIZ inventive principles to distinct software-engineering solution candidates.
class SolutionMapper
  MINIMUM_STRONG_CANDIDATES = 5

  def initialize(data_dir: default_data_dir)
    @data_dir = data_dir
    @principles = load_principles
    @solutions = load_solutions
  end

  # Returns classical TRIZ principle metadata separate from software mappings.
  def classical_principles(principle_ids)
    Array(principle_ids).filter_map do |id|
      row = @principles[Integer(id)]
      next unless row

      {
        id: row.fetch("id"),
        name_en: row.fetch("name_en"),
        name_tr: row.fetch("name_tr"),
        classic_description: row.fetch("classic_description")
      }
    end
  end

  # Returns software-engineering mappings and matching catalog solutions for the given principle IDs.
  def map_to_software(principle_ids)
    ids = Array(principle_ids).map { |id| Integer(id) }
    matched_solutions = @solutions.select do |sol|
      sol_ids = sol.fetch("principle_ids", [])
      sol.fetch("id") != "other" && !(sol_ids & ids).empty?
    end

    principle_mappings = ids.filter_map do |id|
      row = @principles[id]
      next unless row

      {
        principle_id: id,
        software_mapping: row.fetch("software_mapping"),
        software_solutions: row.fetch("software_solutions", [])
      }
    end

    {
      principle_mappings: principle_mappings,
      catalog_solutions: matched_solutions
    }
  end

  # Builds at least 5 strong software solution candidates plus "other" for CLI/API decision step.
  # Never invents TRIZ principles for unverified, empty_verified, or not_applicable cells.
  def build_candidates(cell_status)
    non_other = @solutions.reject { |sol| sol.fetch("id") == "other" }
    other_option = @solutions.find { |sol| sol.fetch("id") == "other" }

    selected = []
    if cell_status&.has_principles?
      mapped = map_to_software(cell_status.principles).fetch(:catalog_solutions)
      selected.concat(mapped)
    end

    non_other.each do |sol|
      break if selected.size >= MINIMUM_STRONG_CANDIDATES
      next if selected.any? { |item| item.fetch("id") == sol.fetch("id") }

      selected << sol
    end

    selected << other_option if other_option
    selected
  end

  private

  def load_principles
    data = load_json("triz_principles.json")
    data.fetch("principles").each_with_object({}) do |row, hash|
      hash[Integer(row.fetch("id"))] = row
    end
  end

  def load_solutions
    load_json("software_solutions.json").fetch("solutions")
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
