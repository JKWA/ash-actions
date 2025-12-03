defmodule MissionControl.Superhero.Notifiers.BroadcastUpdate do
  @behaviour Funx.Monad.Either.Dsl.Behaviour

  @impl true
  def run(superhero, _opts, _env) do
    notification =
      Ash.Notifier.Notification.new(
        MissionControl.Superhero,
        data: superhero,
        action: %{type: :update}
      )

    case Phoenix.PubSub.broadcast(
           MissionControl.PubSub,
           "superhero:#{superhero.id}",
           %{
             topic: "superhero:#{superhero.id}",
             payload: notification
           }
         ) do
      :ok ->
        {:ok, superhero}

      {:error, reason} ->
        {:error, reason}

      other ->
        {:error, {:unexpected_return, other}}
    end
  end
end
