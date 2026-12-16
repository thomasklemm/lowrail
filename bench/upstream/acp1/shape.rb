# frozen_string_literal: true

class Arel::Collectors::Composite
  def initialize(left, right)
    @left = left
    @right = right
    @retryable = nil
    @preparable = nil
  end
end
