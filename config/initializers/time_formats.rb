Time::DATE_FORMATS[:email_sent] = lambda do |time|
  time.strftime(time.year == Time.current.year ? "%b %-d, %-l:%M %p" : "%b %-d, %Y, %-l:%M %p")
end
Date::DATE_FORMATS[:short_date] = lambda do |date|
  date.strftime(date.year == Date.current.year ? "%b %-d" : "%b %-d, %Y")
end
