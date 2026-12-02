desc "Email newly published posts to owners (a Fly scheduled machine runs this hourly)"
task send_posts: :environment do
  SendPostsJob.perform_now
end
