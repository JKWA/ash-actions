defmodule MissionControl.Superhero.Changes.StartActor do
  use Ash.Resource.Change
  use Funx.Monad.Either

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn _changeset, superhero ->
      either superhero, as: :tuple do
        bind start_actor()
        map fn _pid -> superhero end
        map_left fn
          {:already_started, _pid} ->
            right(superhero)

          reason ->
            left(Ash.Error.Changes.InvalidChanges.exception(
              message: "Failed to start superhero actor: #{inspect(reason)}"
            ))
        end
      end
    end)
  end

  defp start_actor(superhero) do
    child_spec = %{
      id: MissionControl.Superhero.Actor,
      start: {MissionControl.Superhero.Actor, :start_link, [superhero.id]},
      restart: :temporary
    }

    DynamicSupervisor.start_child(MissionControl.SuperheroSupervisor, child_spec)
  end
end
