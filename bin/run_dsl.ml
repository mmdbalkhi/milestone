(* bin/run_dsl.ml - Run a .dsl file through the DP solver from CLI. *)

open Milestone

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = really_input_string ic len in
  close_in ic;
  buf

let () =
  if Array.length Sys.argv < 2 then begin
    prerr_endline "Usage: dune exec run_dsl -- <path/to/problem.mls>";
    exit 1
  end;
  let path = Sys.argv.(1) in
  let source = read_file path in
  match Dsl.compile source with
  | Error err ->
      prerr_endline ("DSL error: " ^ Dsl.format_error err);
      exit 1
  | Ok cp ->
      let res =
        Solver.solve
          ~problem:cp.the_problem
          ~state_grid:cp.state_grid
          ~control_grid:cp.control_grid
      in
      let (states, controls) =
        Solver.rollout
          ~problem:cp.the_problem
          ~result:res
          ~state_grid:cp.state_grid
          ~initial_state:cp.initial_state
      in
      let uncontrolled_states =
        Solver.rollout_uncontrolled ~problem:cp.the_problem
          ~initial_state:cp.initial_state
      in
      let format_state state =
        state |> Array.to_list |> List.map (Printf.sprintf "%.3f")
        |> String.concat ", "
      in
      Printf.printf "Problem: %s\n" cp.name;
      for k = 0 to cp.the_problem.horizon - 1 do
        Printf.printf "k=%2d | controlled=[%s]  uncontrolled (u=0)=[%s]  u=%.3f\n"
          k (format_state states.(k)) (format_state uncontrolled_states.(k))
          controls.(k).(0)
      done;
      let terminal = cp.the_problem.horizon in
      Printf.printf "k=%2d | controlled=[%s]  uncontrolled (u=0)=[%s]  (terminal)\n"
        terminal (format_state states.(terminal))
        (format_state uncontrolled_states.(terminal))
