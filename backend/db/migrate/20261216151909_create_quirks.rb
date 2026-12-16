class CreateQuirks < ActiveRecord::Migration[7.2]
  def change
    create_table :quirks do |t|
      t.string :text, null: false # the quirk itself, e.g. "Hums quietly at night"
      t.datetime :last_used_at    # last time the generator picked it; nil = never used

      t.timestamps
    end
  end
end
