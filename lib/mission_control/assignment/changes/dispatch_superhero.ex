defmodule MissionControl.Assignment.Changes.DispatchSuperhero do
  use Ash.Resource.Change
  use Funx.Monad.Either

  import Funx.Foldable

  alias MissionControl.Superhero.Notifiers.BroadcastUpdate

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn _changeset, assignment ->
      either assignment.superhero_id, as: :tuple do
        bind get_superhero(assignment)
        bind MissionControl.dispatch_superhero()
        tap BroadcastUpdate
        map_left handle_dispatch_error(assignment)
        map fn _ -> assignment end
      end
    end)
  end

  defp get_superhero(superhero_id, assignment) do
    either superhero_id do
      bind MissionControl.get_superhero()
      map_left format_superhero_error(assignment)
    end
  end

  defp handle_dispatch_error(error, assignment) do
    either assignment do
      bind MissionControl.update_assignment(%{status: :open})
    end
    |> fold_l(
      fn rollback_error -> aggregate_errors(error, rollback_error) end,
      fn _ -> error end
    )
  end

  defp format_superhero_error(%Ash.Error.Query.NotFound{}, assignment) do
    Ash.Error.Changes.InvalidChanges.exception(
      fields: [:superhero_id],
      message:
        "Cannot dispatch assignment: superhero with ID #{assignment.superhero_id} not found"
    )
  end

  defp format_superhero_error(error, _assignment), do: error

  defp aggregate_errors(%Ash.Error.Invalid{errors: e1}, %Ash.Error.Invalid{errors: e2}),
    do: %Ash.Error.Invalid{errors: e1 ++ e2}

  defp aggregate_errors(e1, e2),
    do: Ash.Error.to_error_class([e1, e2])
end
