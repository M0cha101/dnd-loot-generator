class CreateHistories < ActiveRecord::Migration[7.2]
  def change
    create_table :histories do |t|
      t.string :text, null: false # the history itself
      t.datetime :last_used_at    # last time the generator picked it; nil = never used

      t.timestamps
    end
  end
end
