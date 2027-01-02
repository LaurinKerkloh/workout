class AddAssistableToExercises < ActiveRecord::Migration[8.1]
  def up
    add_column :exercises, :assistable, :boolean, null: false, default: false
    execute "UPDATE exercises SET assistable = TRUE WHERE weighted AND name IN ('Pull-up', 'Chin-up', 'Dip')"
  end

  def down
    remove_column :exercises, :assistable
  end
end
