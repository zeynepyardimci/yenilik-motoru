# frozen_string_literal: true

# 4-state cell model for the 39x39 TRIZ contradiction matrix.
# Distinguishes verified cells, verified empty cells, unverified cells, and diagonal N/A cells.
class CellStatus
  STATUSES = %i[verified empty_verified unverified not_applicable].freeze

  attr_reader :status, :principles

  def initialize(principles:, status:)
    status_sym = status&.to_sym
    raise ArgumentError, "Invalid cell status: #{status.inspect}" unless STATUSES.include?(status_sym)

    @status = status_sym
    @principles = Array(principles).dup.freeze
  end

  def verified?
    @status == :verified
  end

  def empty_verified?
    @status == :empty_verified
  end

  def unverified?
    @status == :unverified
  end

  def not_applicable?
    @status == :not_applicable
  end

  def applicable?
    !not_applicable?
  end

  def has_principles?
    verified? && !@principles.empty?
  end

  def display_message
    case @status
    when :verified
      nil
    when :empty_verified
      "Bu parametre çifti için Altshuller'in orijinal matrisinde tanımlı çözüm prensibi bulunmamaktadır."
    when :unverified
      "Bu parametre çifti henüz doğrulanamamıştır. Uydurma prensip üretilmemiştir."
    when :not_applicable
      "Aynı parametrenin kendisiyle çelişkisi tanımsızdır (diyagonal hücre)."
    end
  end
end
