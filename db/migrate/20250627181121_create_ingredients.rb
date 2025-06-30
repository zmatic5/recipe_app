class CreateIngredients < ActiveRecord::Migration[8.0]
  def change
    create_table :ingredients do |t|
      t.string :name
      t.references :parent, null: true, foreign_key: { to_table: :ingredients }

      t.timestamps
    end
    add_index :ingredients, :name, unique: true
  end
end
