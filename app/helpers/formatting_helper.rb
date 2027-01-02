module FormattingHelper
  # 90 → "1:30", 3725 → "1:02:05"
  def clock(seconds)
    return if seconds.nil?

    minutes, seconds = seconds.to_i.divmod(60)
    return format("%d:%02d", minutes, seconds) if minutes < 60

    format("%d:%02d:%02d", *minutes.divmod(60), seconds)
  end

  # 57.5 → "57.5", 60.0 → "60", assistance of 27 kg → "−27"
  def weight(kilos)
    number_with_precision(kilos, precision: 2, strip_insignificant_zeros: true).sub("-", "−") if kilos
  end

  # "Today", "Tomorrow", "Wed 16 Dec"; the year only when it's far enough away to be ambiguous
  def day(date)
    return if date.nil?

    date = date.in_time_zone.to_date
    distance = (date - Date.current).to_i
    return "Today" if distance.zero?
    return "Tomorrow" if distance == 1

    date.strftime((distance.abs > 180) ? "%a %-d %b %Y" : "%a %-d %b")
  end

  # "8 × 60 kg", "8 reps", "0:45"; without units "8 × 60", "8"
  def target(reps: nil, seconds: nil, weight: nil, units: true)
    amount = seconds ? clock(seconds) : reps&.to_s
    return amount if amount.nil?
    return "#{amount} × #{weight(weight)}#{" kg" if units}" if weight

    (units && !seconds) ? "#{amount} #{"rep".pluralize(reps)}" : amount
  end
end
