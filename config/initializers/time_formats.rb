Time::DATE_FORMATS[:email_sent] = lambda do |time|
  time.strftime(time.year == Time.current.year ? "%b %-d, %-l:%M %p" : "%b %-d, %Y, %-l:%M %p")
end
