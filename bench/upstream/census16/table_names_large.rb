# frozen_string_literal: true

# table_names.rb at 1 MB; one warmup call, N = 0 and 2, `ir` worker only.
$table_names_sizes = [1_048_576]
load File.join(__dir__, "table_names.rb")
