defmodule MissionControl.Assignment.Changes.ReleaseSuperheroBestEffort do
  use Ash.Resource.Change
  use Funx.Monad.Either

  alias MissionControl.Superhero.Notifiers.BroadcastUpdate

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn _changeset, assignment ->
      either assignment.superhero_id do
        bind MissionControl.get_superhero()
        bind MissionControl.off_duty_superhero()
        tap BroadcastUpdate
      end

      # Always return success with the assignment, ignore superhero release errors
      {:ok, assignment}
    end)
  end
end
