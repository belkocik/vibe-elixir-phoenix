defmodule VibePhoenix.Accounts.JWT do
  @moduledoc false

  @algorithm "HS256"
  @issuer "vibe_phoenix"
  @ttl_seconds 7 * 24 * 60 * 60

  def generate(user_id) when is_integer(user_id) do
    now = System.os_time(:second)

    claims = %{
      "iss" => @issuer,
      "sub" => Integer.to_string(user_id),
      "iat" => now,
      "exp" => now + @ttl_seconds
    }

    signer = JOSE.JWK.from_oct(signing_secret())

    {_meta, token} =
      signer
      |> JOSE.JWT.sign(%{"alg" => @algorithm}, claims)
      |> JOSE.JWS.compact()

    token
  end

  def verify(token) when is_binary(token) do
    signer = JOSE.JWK.from_oct(signing_secret())

    with {true, %JOSE.JWT{fields: claims}, _jws} <-
           JOSE.JWT.verify_strict(signer, [@algorithm], token),
         true <- claims["iss"] == @issuer,
         true <- not_expired?(claims["exp"]),
         {:ok, user_id} <- parse_user_id(claims["sub"]) do
      {:ok, user_id}
    else
      _ -> {:error, :invalid_token}
    end
  rescue
    _ -> {:error, :invalid_token}
  end

  def max_age, do: @ttl_seconds

  defp signing_secret do
    endpoint_secret = VibePhoenixWeb.Endpoint.config(:secret_key_base)

    if is_binary(endpoint_secret) and byte_size(endpoint_secret) > 0 do
      Plug.Crypto.KeyGenerator.generate(endpoint_secret, "auth jwt signing", length: 32)
    else
      raise "missing endpoint secret key base for JWT signing"
    end
  end

  defp not_expired?(exp) when is_integer(exp), do: exp >= System.os_time(:second)
  defp not_expired?(_), do: false

  defp parse_user_id(sub) when is_binary(sub) do
    case Integer.parse(sub) do
      {user_id, ""} -> {:ok, user_id}
      _ -> {:error, :invalid_sub}
    end
  end

  defp parse_user_id(_), do: {:error, :invalid_sub}
end
