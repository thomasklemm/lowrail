# frozen_string_literal: true

# Time#advance as on the branch side of the comparison, loaded after boot (time_ab.rb).
class Time
  def advance(options)
    options = options.dup
    unless options[:weeks].nil?
      options[:weeks], partial_weeks = options[:weeks].divmod(1)
      options[:days] = options.fetch(:days, 0) + 7 * partial_weeks
    end

    unless options[:days].nil?
      options[:days], partial_days = options[:days].divmod(1)
      options[:hours] = options.fetch(:hours, 0) + 24 * partial_days
    end

    if utc? && !options[:years] && !options[:months]
      days = (options[:weeks] || 0) * 7 + (options[:days] || 0)
      time_advanced_by_date = ::Time.at_without_coercion(to_i + days * 86400, nsec, :nsec).utc if days.is_a?(Integer)
    end

    # Adding seconds changes the clock time across a leap second.
    if !time_advanced_by_date || time_advanced_by_date.sec != sec
      d = to_date.gregorian.advance(options)
      time_advanced_by_date = change(year: d.year, month: d.month, day: d.day)
    end

    seconds_to_advance = \
      options.fetch(:seconds, 0) +
      options.fetch(:minutes, 0) * 60 +
      options.fetch(:hours, 0) * 3600

    if seconds_to_advance.zero?
      time_advanced_by_date
    else
      time_advanced_by_date.since(seconds_to_advance)
    end
  end
end
