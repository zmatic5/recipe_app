require "net/http"
require "uri"
require "fileutils"

namespace :images do
  desc "Downloads recipe images"
  task fetch: :environment do
    storage_dir = Rails.root.join("public", "recipe_images")
    FileUtils.mkdir_p(storage_dir)

    recipes_to_process = Recipe.where.not(image_url: nil)
    total_count = recipes_to_process.count

    if total_count.zero?
      puts "No new images to process."
      exit
    end

    puts "Found #{total_count} images to process. Starting download..."

    success_count = 0
    failure_count = 0
    skipped_count = 0

    recipes_to_process.find_each do |recipe|
      begin
        parameterized_title = recipe.title.parameterize
        potential_filename = storage_dir.join("#{parameterized_title}.*")
        if Dir.glob(potential_filename).any?
          skipped_count += 1
          next
        end

        original_uri = URI.parse(recipe.image_url)
        params = URI.decode_www_form(original_uri.query || "").to_h
        source_url = params["url"]
        unless source_url
          failure_count += 1
          next
        end
        source_uri = URI.parse(source_url)
        response = Net::HTTP.start(source_uri.host, source_uri.port, use_ssl: source_uri.scheme == "https", open_timeout: 3, read_timeout: 5) do |http|
          request = Net::HTTP::Get.new(source_uri.request_uri)
          http.request(request)
        end

        if response.is_a?(Net::HTTPSuccess)
          extension = File.extname(source_uri.path).presence || ".jpg"

          local_filename = "#{parameterized_title}#{extension}"
          local_filepath = storage_dir.join(local_filename)

          File.open(local_filepath, "wb") { |file| file.write(response.body) }
          success_count += 1
        else
          failure_count += 1
        end

      rescue StandardError
        failure_count += 1
      end
    end

    puts "\nDownload process complete."
    puts "- Downloaded: #{success_count}"
    puts "- Failed: #{failure_count}"
    puts "- Already Existed (Skipped): #{skipped_count}"
  end
end
