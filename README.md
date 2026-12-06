To play orography, make a melodic shape on your 16n, then scale that gesture or select a subset of the shape on norns and use your grid to create new rhythms. Outputs are midi, crow, or polyperc.

Orography grew out of a desire for a melodic sequencer that was designed for improvisation rather than pre-programming. It focuses on transforming a gestural shape, making it hard to place a specific note on a specific beat, but easy to transform the harmony or move a shape from a narrow melody to a wide arpeggio.

I wrote the first version of orography (née flyway) in 2022 and have finally gotten around to polishing it up enough that I feel comfortable sharing it with other folks. I consider it more or less complete but would like to add Just Friends as another output option. I’ve loved performing with it and I hope other folks will to. 


Documentation

16n (optional)

Each slider sets the relative pitch value of each of the 16 steps
Another midi controller sending 31-46 CC should work
Or edit the sequence on Norns by holding K2 and K3

GRID (optional)

Each column sets the length (1-8) of a step. Higher is faster.
Without grid, each step stays the same length

NORNS

Press K2 for LOOP
  - E1 moves the full window
  - E2 sets the first step of the window
  - E3 sets the last step of the window

Press K3 for RANGE
  - E1 offsets the entire gesture
  - E2 scales the lowest pitch
  - E3 scales the highest pitch

Hold K2 and K3 for SEQUENCE
  - E2 selects a step
  - E3 sets a value

Parameters
  - clock sources can be internal, midi, or crow
  - set scale and root
  - set outputs (crow, polyperc, midi)
  - control internal synth and delay (polyperc + halfsecond)
  - set midi outs
  - stop/start/reset
  - randomize sequence

CROW
  - IN 1 is clock
  - OUT 1 is pitch
  - OUT 2 is envelope (parameters  crow envelope)
  - OUT 3 is gate
  - OUT 4 is canon for pitches that lag behind (parameters  out 4 offset)
