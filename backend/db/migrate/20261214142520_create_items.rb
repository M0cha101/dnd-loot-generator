class CreateItems < ActiveRecord::Migration[7.2]
  def change
    create_table :items do |t|
      t.references :folder, null: false, foreign_key: true
      t.string :name
      t.text :description
      t.string :item_type
      t.string :source

      t.timestamps
    end
  end
end
