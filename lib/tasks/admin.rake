namespace :admin do
  desc "Create an administrator: bin/rails admin:create EMAIL=you@example.com PASSWORD=secret"
  task create: :environment do
    administrator = Administrator.new(email: ENV.fetch("EMAIL"), password: ENV.fetch("PASSWORD"))
    if administrator.save
      puts "Created administrator #{administrator.email}"
    else
      abort administrator.errors.full_messages.to_sentence
    end
  end
end
