# frozen_string_literal: true

# Represents a single TRIZ engineering parameter with both classical and software-engineering mappings.
class Parameter
  attr_reader :id, :name_en, :name_tr, :classic_description, :software_mapping, :software_examples

  def initialize(id:, name_en:, name_tr:, classic_description:, software_mapping:, software_examples: [])
    @id = Integer(id)
    @name_en = name_en.to_s
    @name_tr = name_tr.to_s
    @classic_description = classic_description.to_s
    @software_mapping = software_mapping.to_s
    @software_examples = Array(software_examples).map(&:to_s).freeze
  end

  def to_h
    {
      id: @id,
      name_en: @name_en,
      name_tr: @name_tr,
      classic_description: @classic_description,
      software_mapping: @software_mapping,
      software_examples: @software_examples
    }
  end
end
