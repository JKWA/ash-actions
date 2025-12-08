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

      # Note, broadcast is actually best effort, it only returns :ok.
      # For our storyline we'll pretend it can error.
      {:error, reason} ->
        {:error, reason}
    end
  end
end
