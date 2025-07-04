class Recipe < ApplicationRecord
  has_many :recipe_ingredients, dependent: :destroy
  has_many :ingredients, through: :recipe_ingredients

  def display_photo
    possible_extensions = [ ".jpg", ".jpeg", ".png", ".gif" ]

    parameterized_title = self.title.parameterize

    possible_extensions.each do |ext|
      local_path = Rails.root.join("public", "recipe_images", "#{parameterized_title}#{ext}")
      public_path = "/recipe_images/#{parameterized_title}#{ext}"

      if File.exist?(local_path)
        return public_path
      end
    end

    "/recipe_images/default_recipe_image.png"
  end
end
