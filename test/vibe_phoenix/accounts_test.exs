defmodule VibePhoenix.AccountsTest do
  use VibePhoenix.DataCase, async: true

  alias VibePhoenix.Accounts
  alias VibePhoenix.Accounts.User

  import VibePhoenix.AccountsFixtures

  describe "register_user/1" do
    test "creates a user with hashed password" do
      email = unique_user_email()

      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 email: email,
                 password: valid_user_password(),
                 preferred_locale: "pl",
                 timezone: "Europe/Warsaw"
               })

      assert user.email == email
      assert user.preferred_locale == "pl"
      assert user.timezone == "Europe/Warsaw"
      assert user.hashed_password != nil
      refute user.hashed_password == valid_user_password()
    end
  end

  describe "authenticate_user/2" do
    test "returns user for valid credentials" do
      user = user_fixture()

      assert {:ok, %User{id: id}} =
               Accounts.authenticate_user(user.email, valid_user_password())

      assert id == user.id
    end

    test "returns error for invalid credentials" do
      user = user_fixture()

      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user(user.email, "wrong-password")
    end
  end

  describe "JWT" do
    test "generates and verifies user token" do
      user = user_fixture()

      token = Accounts.generate_user_jwt(user)
      assert is_binary(token)

      assert {:ok, user_id} = Accounts.verify_user_jwt(token)
      assert user_id == user.id
    end
  end

  describe "update_user_profile/2" do
    test "updates locale and timezone" do
      user = user_fixture()

      assert {:ok, %User{} = updated_user} =
               Accounts.update_user_profile(user, %{
                 "preferred_locale" => "pl",
                 "timezone" => "Europe/Warsaw"
               })

      assert updated_user.preferred_locale == "pl"
      assert updated_user.timezone == "Europe/Warsaw"
    end
  end

  describe "update_user_avatar/2" do
    test "updates avatar metadata" do
      user = user_fixture()

      assert {:ok, %User{} = updated_user} =
               Accounts.update_user_avatar(user, %{
                 "avatar_key" => "123-avatar.png",
                 "avatar_content_type" => "image/png",
                 "avatar_original_name" => "avatar.png"
               })

      assert updated_user.avatar_key == "123-avatar.png"
      assert updated_user.avatar_content_type == "image/png"
      assert updated_user.avatar_original_name == "avatar.png"
    end
  end

  describe "follow_user/2 and following_ids/1" do
    test "user can follow and unfollow another user" do
      follower = user_fixture()
      followed = user_fixture()

      assert {:ok, _relation} = Accounts.follow_user(follower, followed)
      assert followed.id in Accounts.following_ids(follower)

      assert :ok = Accounts.unfollow_user(follower, followed)
      refute followed.id in Accounts.following_ids(follower)
    end

    test "cannot follow self" do
      user = user_fixture()
      assert {:error, :cannot_follow_self} = Accounts.follow_user(user, user)
    end
  end

  describe "member_since_local/2" do
    test "returns locale-dependent datetime format" do
      user = user_fixture(%{timezone: "Europe/Warsaw"})

      member_since_en = Accounts.member_since_local(user, "en")
      member_since_pl = Accounts.member_since_local(user, "pl")

      assert is_binary(member_since_en)
      assert member_since_en =~ ~r/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$/

      assert is_binary(member_since_pl)
      assert member_since_pl =~ ~r/^\d{2}\.\d{2}\.\d{4} \d{2}:\d{2}$/
    end
  end
end
