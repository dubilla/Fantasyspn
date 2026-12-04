require "test_helper"

class OwnerTest < ActiveSupport::TestCase
  test "email is trimmed and lowercased" do
    owner = Owner.create!(email: "  Dana@Example.COM ")

    assert_equal "dana@example.com", owner.email
  end

  test "email is required" do
    owner = Owner.new(email: "  ")

    assert_not owner.valid?
    assert_includes owner.errors[:email], "can't be blank"
  end

  test "email must look like an email" do
    owner = Owner.new(email: "not an email")

    assert_not owner.valid?
    assert_includes owner.errors[:email], "is invalid"
  end

  test "the same email can't be added twice, whatever its case" do
    owner = Owner.new(email: "Alice@Example.com")

    assert_not owner.valid?
    assert_includes owner.errors[:email], "has already been taken"
  end

  test "blank name and team are stored as nil" do
    owner = Owner.create!(email: "erin@example.com", name: " ", team_name: "")

    assert_nil owner.name
    assert_nil owner.team_name
  end

  test "ordered lists named owners by name, then unnamed ones by email" do
    Owner.create!(email: "aaron@example.com")
    Owner.create!(email: "zed@example.com", name: "aaron Zed")

    assert_equal ["zed@example.com", "alice@example.com", "bob@example.com", "aaron@example.com"], Owner.ordered.pluck(:email)
  end
end
