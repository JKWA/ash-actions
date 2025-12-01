defmodule MissionControl.Assignment.Changes.EnforceSingleAssignment do
  use Ash.Resource.Change
  use Funx.Monad.Either
  import Funx.Foldable

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn changeset, assignment ->
      either assignment.superhero_id, as: :tuple do
        bind MissionControl.get_superhero()
        bind check_no_other_assignments(assignment)
        map_left revert_assignment(assignment, changeset)
        map fn _superhero -> assignment end
      end
    end)
  end

  defp check_no_other_assignments(superhero, assignment) do
    either assignment.superhero_id, as: :tuple do
      bind MissionControl.list_assignments_by_superhero()
      map filter_other_assignments(assignment)
      bind validate_no_conflicts(superhero)
    end
  end

  defp filter_other_assignments(assignments, assignment) do
    Enum.reject(assignments, &(&1.id == assignment.id))
  end

  defp validate_no_conflicts(assignments, superhero) do
    lift_predicate(
      superhero,
      fn _ -> Enum.empty?(assignments) end,
      fn s ->
        Ash.Error.Changes.InvalidChanges.exception(
          fields: [:superhero_id],
          message: "#{s.alias} already has an active assignment"
        )
      end
    )
  end

  defp delete_assignment(assignment) do
    MissionControl.force_delete_assignment(assignment)
    |> normalize_destroy_result()
    |> from_result()
  end

  defp normalize_destroy_result(:ok), do: {:ok, nil}
  defp normalize_destroy_result(result), do: result

  defp close_assignment(assignment) do
    assignment
    |> MissionControl.close_assignment()
    |> from_result()
  end

  defp aggregate_errors(error1, error2) do
    Ash.Error.to_error_class([error1, error2])
  end

  defp revert_assignment(error, assignment, changeset) do
    rollback_operation =
      case changeset.action.name do
        :create -> &delete_assignment/1
        :reopen -> &close_assignment/1
        _ -> &delete_assignment/1
      end

    rollback_operation.(assignment)
    |> fold_l(
      fn rollback_error -> aggregate_errors(error, rollback_error) end,
      fn _ -> error end
    )
  end
end
