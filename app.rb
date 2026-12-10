require 'sinatra/reloader'

class App < Sinatra::Base
  register Sinatra::Reloader

  def db
    return @db if @db

    @db = SQLite3::Database.new(DB_PATH)
    @db.results_as_hash = true
    @db.execute('PRAGMA foreign_keys = ON')
    @db
  end

  after { @db.close if @db }

  def h(text)
    Rack::Utils.escape_html(text.to_s)
  end

  def todo
    db.get_first_row('SELECT * FROM todos WHERE id = ?', [params[:id]]) || halt(404)
  end

  def categories
    db.execute('SELECT * FROM categories ORDER BY name')
  end

  def todo_categories(id)
    db.execute('SELECT categories.* FROM categories
                JOIN todo_categories ON categories.id = category_id
                WHERE todo_id = ?', [id])
  end

  def save_categories(id)
    (params[:category_ids] || []).each do |category_id|
      db.execute('INSERT INTO todo_categories (todo_id, category_id) VALUES (?, ?)', [id, category_id])
    end
  end

  get('/') { redirect '/todos' }

  get '/todos' do
    @categories = categories
    @todos = db.execute('SELECT * FROM todos')
    @todos.each do |todo|
      todo['categories'] = todo_categories(todo['id'])
    end 
    if params[:category]
      @category = db.get_first_row('SELECT * FROM categories WHERE id = ?', [params[:category]])
      @todos = @todos.select { |todo| todo['categories'].include?(@category) }
    end
    erb :'todos/index'
  end

  get '/todos/new' do
    @categories = categories
    erb :'todos/new'
  end

  post '/todos' do
    db.transaction do
      db.execute('INSERT INTO todos (name, description) VALUES (?, ?)', [params[:name], params[:description]])
      save_categories(db.last_insert_row_id)
    end
    redirect '/todos', 303
  end

  get '/todos/:id' do
    @todo = todo
    @categories = todo_categories(@todo['id'])
    erb :'todos/show'
  end

  get '/todos/:id/edit' do
    @todo = todo
    @categories = categories
    @selected = todo_categories(@todo['id'])
    erb :'todos/edit'
  end

  post '/todos/:id/update' do
    id = todo['id']
    if params[:status]
      db.execute('UPDATE todos SET completed = ? WHERE id = ?', [params[:status], id])
      redirect '/todos', 303
    end

    completed = params[:completed] ? 1 : 0
    db.transaction do
      db.execute('UPDATE todos SET name = ?, description = ?, completed = ? WHERE id = ?',
                 [params[:name], params[:description], completed, id])
      db.execute('DELETE FROM todo_categories WHERE todo_id = ?', [id])
      save_categories(id)
    end
    redirect "/todos/#{id}", 303
  end

  post '/todos/:id/delete' do
    db.execute('DELETE FROM todos WHERE id = ?', [params[:id]])
    redirect '/todos', 303
  end

  get '/categories' do
    @categories = categories
    erb :'categories/index'
  end

  post '/categories' do
    db.execute('INSERT OR IGNORE INTO categories (name) VALUES (?)', [params[:name]])
    redirect '/categories', 303
  end

  post '/categories/:id/delete' do
    db.transaction do
      db.execute('DELETE FROM todo_categories WHERE category_id = ?', [params[:id]])
      db.execute('DELETE FROM categories WHERE id = ?', [params[:id]])
    end
    redirect '/categories', 303
  end
end
