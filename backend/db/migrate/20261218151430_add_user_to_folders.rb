# Every folder now belongs to a user. Folders from before accounts existed have no owner,
# so they (and their items) are deleted rather than handed to someone.
class AddUserToFolders < ActiveRecord::Migration[7.2]
  def up
    execute "DELETE FROM items"
    execute "DELETE FROM folders"

    add_reference :folders, :user, null: false, foreign_key: true

    # Names only need to be unique within one person's folders
    remove_index :folders, :name
    add_index :folders, [:user_id, :name], unique: true
  end

  def down
    remove_index :folders, [:user_id, :name]
    add_index :folders, :name, unique: true
    remove_reference :folders, :user, foreign_key: true
  end
end
