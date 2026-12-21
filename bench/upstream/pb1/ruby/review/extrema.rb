# frozen_string_literal: true

0.upto(6) do |n|
  [0, 1, 2].repeated_permutation(n) do |values|
    h = values.each_with_index.to_h { |v, k| [k, v] }
    both = h.minmax_by { |k, v| v }
    p [values, h.sum { |k, v| v }, h.find_index { |k, v| v == 1 }, h.find_index([1, 2]),
       h.min_by { |k, v| v }, h.max_by { |k, v| v }, both, both[0].equal?(both[1]),
       h.each.reject { |k, v| v == 1 }, h.min_by(2) { |k, v| v }, h.max_by(2) { |k, v| v }]
  end
end
