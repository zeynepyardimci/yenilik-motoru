# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "triz/contradiction_matrix"
require "triz/solution_mapper"

class TestContradictionMatrix < Minitest::Test
  def setup
    @matrix = ContradictionMatrix.new
    @mapper = SolutionMapper.new
  end

  def test_all_39_parameters_present_and_sequential
    params = @matrix.all_parameters
    assert_equal 39, params.size
    assert_equal (1..39).to_a, params.map(&:id)

    params.each do |param|
      assert_kind_of Parameter, param
      refute_empty param.name_en
      refute_empty param.name_tr
      refute_empty param.classic_description
      refute_empty param.software_mapping
    end
  end

  def test_all_40_principles_present_and_sequential
    principles = @matrix.all_principles
    assert_equal 40, principles.size
    assert_equal (1..40).to_a, principles.map { |p| p.fetch("id") }

    principles.each do |principle|
      refute_empty principle.fetch("name_en")
      refute_empty principle.fetch("name_tr")
      refute_empty principle.fetch("classic_description")
      refute_empty principle.fetch("software_mapping")
    end
  end

  def test_matrix_has_complete_1521_cells_with_consistent_status_counts
    counts = @matrix.cell_counts
    assert_equal 1521, counts[:total]
    assert_equal 39, counts[:not_applicable]
    assert_equal 1219, counts[:verified]
    assert_equal 234, counts[:empty_verified]
    assert_equal 29, counts[:unverified]
    assert_equal counts[:total], counts[:verified] + counts[:empty_verified] + counts[:unverified] + counts[:not_applicable]
  end

  def test_metadata_documents_verification_level_honestly
    assert_equal "cross_checked_three_copies", @matrix.metadata.fetch("verification_level")
    assert_equal false, @matrix.metadata.fetch("book_verified")
    assert_equal 29, @matrix.metadata.fetch("disputed_cells").size
  end

  def test_audited_cells_match_source_csv_exactly
    cell_1_2 = @matrix.lookup(1, 2)
    assert cell_1_2.empty_verified?
    assert_empty cell_1_2.principles

    assert_equal [2, 8, 15, 38], @matrix.lookup(1, 9).principles
    assert_equal [8, 10, 18, 37], @matrix.lookup(1, 10).principles
    assert_equal [11, 35, 27, 28], @matrix.lookup(9, 27).principles
    assert_equal [10, 28, 4, 34], @matrix.lookup(9, 36).principles
    assert_equal [35, 1, 13, 11], @matrix.lookup(34, 36).principles
    assert_equal [15, 24, 10], @matrix.lookup(38, 36).principles
  end

  def test_improving_and_worsening_direction_is_preserved
    assert_equal [10, 28, 4, 34], @matrix.lookup(9, 36).principles
    assert_equal [34, 10, 28], @matrix.lookup(36, 9).principles

    assert_equal [15, 24, 10], @matrix.lookup(38, 36).principles
    assert_equal [15, 1, 24], @matrix.lookup(36, 38).principles

    assert_equal [11, 35, 27, 28], @matrix.lookup(9, 27).principles
    assert_equal [21, 35, 11, 28], @matrix.lookup(27, 9).principles
  end

  def test_verified_cell_returns_deterministic_results
    first = @matrix.lookup(9, 36)
    second = @matrix.lookup(9, 36)

    assert first.verified?
    assert first.has_principles?
    assert_equal first.principles, second.principles
    assert_equal first.status, second.status
  end

  def test_empty_verified_cell_is_distinct_from_unverified_disputed_cell
    empty_cell = @matrix.lookup(25, 9)
    assert empty_cell.empty_verified?
    refute empty_cell.unverified?
    assert empty_cell.applicable?
    refute empty_cell.has_principles?
    assert_empty empty_cell.principles

    disputed_cell = @matrix.lookup(9, 1)
    assert disputed_cell.unverified?
    refute disputed_cell.empty_verified?
    assert disputed_cell.applicable?
    refute disputed_cell.has_principles?
    assert_empty disputed_cell.principles
  end

  def test_all_verified_principle_ids_are_within_1_to_40
    (1..39).each do |i|
      (1..39).each do |j|
        cell = @matrix.lookup(i, j)
        next unless cell.verified?

        refute_empty cell.principles, "Verified cell (#{i},#{j}) should not be empty"
        cell.principles.each do |pid|
          assert_includes 1..40, pid, "Invalid principle ID #{pid} in cell (#{i},#{j})"
        end
      end
    end
  end

  def test_diagonal_cells_are_not_applicable
    (1..39).each do |id|
      cell = @matrix.lookup(id, id)
      assert cell.not_applicable?, "Expected diagonal (#{id},#{id}) to be not_applicable"
      refute cell.applicable?
      assert_empty cell.principles
    end
  end

  def test_invalid_parameter_ids_raise_argument_error
    [0, 40, -5, "invalid", nil].each do |bad_id|
      assert_raises(ArgumentError) { @matrix.lookup(bad_id, 9) }
      assert_raises(ArgumentError) { @matrix.lookup(9, bad_id) }
      assert_raises(ArgumentError) { @matrix.parameter(bad_id) }
    end
  end

  def test_solution_mapper_separates_classical_and_software_mappings
    classical = @mapper.classical_principles([10, 28])
    software = @mapper.map_to_software([10, 28])

    assert_equal 2, classical.size
    assert_equal "Preliminary action", classical.first.fetch(:name_en)
    refute classical.first.key?(:software_mapping)

    assert_equal 2, software.fetch(:principle_mappings).size
    refute_empty software.fetch(:catalog_solutions)
  end

  def test_solution_mapper_builds_at_least_five_strong_candidates_plus_other
    verified_cell = @matrix.lookup(9, 36)
    candidates = @mapper.build_candidates(verified_cell)
    assert_operator candidates.size, :>=, 6
    assert_equal "other", candidates.last.fetch("id")

    disputed_cell = @matrix.lookup(9, 1)
    fallback_candidates = @mapper.build_candidates(disputed_cell)
    assert_operator fallback_candidates.size, :>=, 6
    assert_equal "other", fallback_candidates.last.fetch("id")
  end
end
