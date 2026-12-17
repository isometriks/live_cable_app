class CreateMessages < ActiveRecord::Migration[8.0]
  def change
    create_table :messages do |t|
      t.references :room, null: false, foreign_key: true, index: false
      t.integer :user_id, null: false
      t.string :author_name, null: false
      t.text :body, null: false
      t.timestamps
    end
    add_index :messages, [:room_id, :id]
  end
end
