class CreateBaseItems < ActiveRecord::Migration[7.2]
  def change
    create_table :base_items do |t|
      t.string :name
      t.string :category
      t.string :srd_index

      t.timestamps
    end
  end
end
