require 'sqlite3'
require_relative '../config'

db = SQLite3::Database.new(DB_PATH)
db.execute('PRAGMA foreign_keys = ON')

db.transaction do
  puts 'Tar bort gamla tabeller...'
  db.execute('DROP TABLE IF EXISTS todo_categories')
  db.execute('DROP TABLE IF EXISTS categories')
  db.execute('DROP TABLE IF EXISTS todos')

  puts 'Skapar tabeller...'
  db.execute('CREATE TABLE todos (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    description TEXT,
    completed INTEGER DEFAULT 0
  )')

  db.execute('CREATE TABLE categories (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
  )')

  db.execute('CREATE TABLE todo_categories (
    todo_id INTEGER NOT NULL REFERENCES todos(id) ON DELETE CASCADE,
    category_id INTEGER NOT NULL REFERENCES categories(id),
    PRIMARY KEY (todo_id, category_id)
  )')

  puts 'Lägger till en exempeluppgift...'
  db.execute("INSERT INTO categories (id, name) VALUES (1, 'Köp')")
  db.execute("INSERT INTO todos (id, name, description) VALUES (1, 'Köp mjölk', 'Ta med en liter')")
  db.execute('INSERT INTO todo_categories (todo_id, category_id) VALUES (1, 1)')
end

db.close
puts 'Databasen är seedad!'
