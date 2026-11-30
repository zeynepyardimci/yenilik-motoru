# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "triz/cell_status"

class TestCellStatus < Minitest::Test
  def test_verified_cell
    cell = CellStatus.new(principles: [1, 10, 15], status: :verified)

    assert cell.verified?
    assert cell.applicable?
    assert cell.has_principles?
    assert_equal [1, 10, 15], cell.principles
    assert_nil cell.display_message
  end

  def test_empty_verified_cell
    cell = CellStatus.new(principles: [], status: :empty_verified)

    assert cell.empty_verified?
    assert cell.applicable?
    refute cell.has_principles?
    assert_empty cell.principles
    refute_nil cell.display_message
  end

  def test_unverified_cell
    cell = CellStatus.new(principles: [], status: :unverified)

    assert cell.unverified?
    assert cell.applicable?
    refute cell.has_principles?
    assert_empty cell.principles
    refute_nil cell.display_message
  end

  def test_not_applicable_diagonal_cell
    cell = CellStatus.new(principles: [], status: :not_applicable)

    assert cell.not_applicable?
    refute cell.applicable?
    refute cell.has_principles?
    assert_empty cell.principles
    refute_nil cell.display_message
  end

  def test_invalid_status_raises_argument_error
    assert_raises(ArgumentError) do
      CellStatus.new(principles: [], status: :invalid)
    end
  end
end
