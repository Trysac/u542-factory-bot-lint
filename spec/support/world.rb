# frozen_string_literal: true

require "active_record"
require "sqlite3"
require "factory_bot"
require "tmpdir"
require "fileutils"
require "trysac/factory_bot_lint"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:accounts) { |t| t.string :name }
  create_table(:users) do |t|
    t.string :email
    t.string :name
  end
  create_table(:posts) do |t|
    t.string :title
    t.integer :account_id
    t.integer :author_id
  end
  create_table(:comments) do |t|
    t.string :body
    t.integer :post_id
    t.integer :author_id
    t.integer :account_id
  end
  create_table(:invoices) { |t| t.string :number }
end

# Test model.
class Account < ActiveRecord::Base
  validates :name, presence: true
end

# Test model with a uniqueness validation.
class User < ActiveRecord::Base
  validates :email, presence: true, uniqueness: true
  validates :name, presence: true
end

# Test model.
class Post < ActiveRecord::Base
  validates :title, presence: true
end

# Test model that references three others.
class Comment < ActiveRecord::Base
  belongs_to :post, optional: true
  belongs_to :author, class_name: "User", optional: true
  belongs_to :account, optional: true
end

# Test model.
class Invoice < ActiveRecord::Base
  validates :number, presence: true
end

# Helpers shared by the specs and the separate Rake process.
module World
  PATH = File.expand_path(__FILE__)
  LIB = File.expand_path("../../lib", __dir__)

  # Defines eight factories: account, user, invoice and bare_post are correct; bad_user, bad_invoice,
  # static_user and comment are wrong (invalid, raising, static unique value, four-record cascade).
  def self.define_fixture_factories
    define_correct_factories
    define_more_correct_factories
    define_broken_factories
    define_static_and_cascade
  end

  def self.define_correct_factories
    FactoryBot.define do
      factory :account do
        sequence(:name) { |n| "Account #{n}" }
      end
      factory :user do
        sequence(:email) { |n| "user#{n}@example.test" }
        name { "Ann" }
      end
    end
  end

  def self.define_more_correct_factories
    FactoryBot.define do
      factory :invoice do
        sequence(:number) { |n| "INV-#{n}" }
      end
      factory :bare_post, class: "Post" do
        title { "Hello" }
      end
    end
  end

  def self.define_broken_factories
    FactoryBot.define do
      factory :bad_user, class: "User" do
        name { "Bob" }
      end
      factory :bad_invoice, class: "Invoice" do
        number { raise "boom" }
      end
    end
  end

  def self.define_static_and_cascade
    FactoryBot.define do
      factory(:static_user, class: "User") do
        email { "same@example.test" }
        name { "Sam" }
      end
    end
    define_comment
  end

  def self.define_comment
    FactoryBot.define do
      factory :comment do
        association :post, factory: :bare_post
        association :author, factory: :user
        association :account
      end
    end
  end

  # Writes a file below a directory, creating parents.
  def self.write(dir, relative, content)
    path = File.join(dir, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
  end
end
