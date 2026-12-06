--                           ^
-- OROGRAPHY         ^    ^^     
--                    v
--               v     v
--          V      V
--      o-       V    V
--   /\O/\
--      ||
-- live sequencer 
-- for 16n, grid, and crow
--
-- v1.0 @ringsandrocks
-- llllllll.co/t/orography/75967
--
-- 16n sliders are pitch
-- grid columns are time 
-- higher is faster
--
-- press k2 for loop
--    e1 moves window
--    e2 sets minimum
--    e3 sets maximum
--
-- press k3 for range
--    e1 moves window
--    e2 sets minimum
--    e3 sets maximum
--
-- hold k2 and k3 for sequence editing
--    e2 selects step
--    e3 sets value
--    or randomize in params
--
-- crow
--    in 1 is clock
--    out 1 is pitch
--    out 2 is envelope
--    out 3 is gate
--    out 4 is canon
--
-- also outputs midi or polyperc



--huge thanks (especially) to daniderks, tylerretters, zzsnzmn, tehn, and kasperbauer for their inspiring code


engine.name = 'PolyPerc'
hs = include('lib/halfsecond')
MusicUtil = require "musicutil"

m = midi.connect()
g = grid.connect()


--sequence length and pitch range, play/pause, loop vs range mode
minimum = 1
maximum = 16
minNote = 40
maxNote = 90
minNoteOn = 0
maxNoteOn = 0
running = true
loop = true
range = false
patternMaker = false
patternSelect = 1
counter = 1
animationCount = 1
fourOffset = 0 
lastNote = 0
k2 = 0
k3 = 0


--bird animation
flap = 0
xScreen = 0
yScreen = 0
windx = {}
windy = {}
windLength = {}
for i=1,10 do
  windx[i] = math.random(10,127)
  windy[i] = math.random(0,64)
  windLength[i] = math.random(10,15)
end
place = 1
mdata = 0
loopOn = 0
rangeOn = 0

scale_names = {}
notes = {}
note = 1


--crow stuff
volts = 0
attack = 0.01
sustain = 1
susLevel = 8
crelease = 0.1

durationAdjustment = 0.5


m.event = function(data)
  mdata = midi.to_msg(data)
  if mdata.type == "cc" then
    place = mdata.cc - 31
    seq.notes[place] = mdata.val
    seq.midiEventCheck[place] = 100
    for i=1,16 do
      seq.scaledNotes[i] = midiToNote(seq.notes[i])
    end
  end
end

seq = {
  pos = 1,
  length = 16,
  notes = {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0},
  times = {48,48,48,48,48,48,48,48,48,48,48,48,48,48,48,48},
  scaledNotes = {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0},
  midiEventCheck = {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0}
}


function step()
  
  while true do
    if running then
      if counter >= seq.times[seq.pos] then
        counter = 1
        seq.pos = util.wrap(seq.pos + 1, minimum, maximum)
    
        if seq.notes[seq.pos] ~= 0 then
            note = midiToNote(seq.notes[seq.pos])
            noteOutput(note)
        end
      else
        counter = counter + 1
      end
      
      fourOffset = params:get("fourOffsetParam")
      
    end
    clock.sync(1/48)
    animationCount = animationCount + 1
    if animationCount%2 == 0 then
      gridredraw()
      redraw()
    end
  end
end

function noteOutput(note)
  
  clength = clock.get_beat_sec()
  
  if params:get("crow out") == 1 then
    crow.output[1].volts = note/12

    rattack = attack * durationAdjustment
    rrelease = crelease * durationAdjustment
    susTime = sustain * (util.clamp(((clength * durationAdjustment) - (rattack + rrelease)),0,1000))
    
    crow.output[2].action = "{to("..susLevel..","..rattack.."),to("..susLevel..","..susTime.."),to(0,"..rrelease..")}"
    crow.output[2]()

    crow.output[3].action()
    fourOut = (midiToNote(seq.notes[util.wrap((seq.pos + fourOffset), minimum, maximum)]))/12
    crow.output[4].volts = fourOut
    
  end
  
  
  if params:get("polyperc") == 1 then
    local freq = MusicUtil.note_num_to_freq(note)
    engine.hz(freq)
  end
  if params:get("midi out") == 1 then
    out_midi:note_off(lastNote,0,params:get("midi_out_channel")) 
    out_midi:note_on(note,127,params:get("midi_out_channel"))
    lastNote = note
  end
  
end


function init()
  for i = 1, #MusicUtil.SCALES do
    table.insert(scale_names, string.lower(MusicUtil.SCALES[i].name))
  end
  
  screen.create_image(128,64)
  pngpath = norns.state.path
  forest = screen.load_png(pngpath.."forest.png")
  
  params:add_group("crow envelope",3)
  cs_ATT = controlspec.new(0,1,'lin',0.01,0.01,'')
  params:add{type="control",id="env attack",controlspec=cs_ATT,
    action=function(x) attack = x end}
  cs_SUS = controlspec.new(0,1,'lin',0.01,1.0,'')
  params:add{type="control",id="env sustain time",controlspec=cs_SUS,
    action=function(x) sustain = x end}
  cs_REL = controlspec.new(0,1,'lin',0.01,0.1,'')
  params:add{type="control",id="env release",controlspec=cs_REL,
    action=function(x) crelease = x end}
  
  params:add_number("fourOffsetParam","out 4 offset", -15, 16, 0, function(param) return (param:get().." steps") end, true)
  
  params:add_group("outs",3)
  params:add_binary("crow out", "crow out", "toggle", 1)
  params:add_binary("polyperc", "polyperc", "toggle", 1)
  params:add_binary("midi out", "midi out", "toggle", 1)
  
  
  params:add{type = "option", id = "scale_mode", name = "scale mode",
    options = scale_names, default = 5,
    action = function() build_scale() end}
  params:add{type = "number", id = "root_note", name = "root note",
    min = 0, max = 127, default = 0, formatter = function(param) return MusicUtil.note_num_to_name(param:get(), true) end,
    action = function() build_scale() end}
  

  
  params:add_group("synth",6)
  cs_AMP = controlspec.new(0,1,'lin',0,0.5,'')
  params:add{type="control",id="amp",controlspec=cs_AMP,
    action=function(x) engine.amp(x) end}

  cs_PW = controlspec.new(0,100,'lin',0,63,'%')
  params:add{type="control",id="pw",controlspec=cs_PW,
    action=function(x) engine.pw(x/100) end}

  cs_REL = controlspec.new(0.1,3.2,'lin',0,1.0,'s')
  params:add{type="control",id="release",controlspec=cs_REL,
    action=function(x) engine.release(x) end}

  cs_CUT = controlspec.new(50,5000,'exp',0,1000,'hz')
  params:add{type="control",id="cutoff",controlspec=cs_CUT,
    action=function(x) engine.cutoff(x) end}

  cs_GAIN = controlspec.new(0,4,'lin',0,1,'')
  params:add{type="control",id="gain",controlspec=cs_GAIN,
    action=function(x) engine.gain(x) end}
  
  cs_PAN = controlspec.new(-1,1, 'lin',0,0,'')
  params:add{type="control",id="pan",controlspec=cs_PAN,
    action=function(x) engine.pan(x) end}
  
  hs.init() --find how to set defaults
  
  build_midi_device_list()
  params:add{type = "option", id = "midi_device", name = "midi out device",
  options = midi_devices, default = 2,
  action = function(value) 
    out_midi = midi.connect(value)
  end}
  
  params:add_number("midi_out_channel","midi out channel", 1, 16, 1)

  out_midi = midi.connect(2)
  
  params:default()

  params:add{type = "trigger", id = "stop", name = "stop",
  action = function() clock.transport.stop() end}
  params:add{type = "trigger", id = "start", name = "start",
  action = function() clock.transport.start() end}
  params:add{type = "trigger", id = "reset", name = "reset",
  action = function() seq.pos = minimum end}

  params:add{type = "trigger", id = "randomize", name = "randomize", 
    action = function()
      for i=1,16 do
        seq.notes[i] = math.random(0,127)
      end
    end}
    
      
  
  crow.output[1].volts = volts
  crow.output[3].action = "{to(8,0),to(0,0.025)}"

  
  clock.run(step)
end


function gridredraw()
  
  g:all(0)
  --shows loop range
  for j=minimum,maximum do
    for k=1,8 do
      g:led(j,k,3)
    end
  end
  --shows sequence
  for i=1,16 do
    g:led(i,(seq.times[i]/12),7)
  end
  g:led(seq.pos,(seq.times[seq.pos]/12),15)
  g:refresh()
end

function g.key(x,y,z)
  if z == 1 then
    seq.times[x] = y * 12
  end
  gridredraw()
end

function redraw()
  screen.clear()
  
  if patternMaker then
    screen.display_image(forest,0,0)
    screen.move(0,62)
    screen.line_width(4)
    screen.level(4)
    screen.line(128,62)
    screen.stroke()
    loopOn = 0
    rangeOn = 0
    
    screen.line_width(2)
    for i=1,16 do
      if patternSelect == i then screen.level(15) else screen.level(10) end
      screen.move((i*7)+5, 64)
      
      screen.line((i*7)+5, 60-(seq.notes[i]/2))
      screen.stroke()
    end
    
  else
    --bird animation
    if counter == 1 then
      xScreen = seq.pos*7
      yScreen = 64-math.floor(seq.notes[seq.pos]/2.2)
    elseif counter ~= 1 then
      xScreen = math.floor((seq.pos*7) + ((counter/seq.times[seq.pos])*(((seq.pos + 1)*7)-(seq.pos*7))))
      if seq.pos < 16 then 
      yScreenFuture = 64-math.floor(seq.notes[seq.pos + 1]/2.2)
      yScreen = (math.floor(yScreen + ((counter/seq.times[seq.pos]) * (yScreenFuture - yScreen))))
      end
      --draws the wind
      screen.level(1)
      screen.line_width(1)
      for j=1,10 do
        screen.move(windx[j],windy[j])
        screen.line(windx[j] - windLength[j],windy[j])
        screen.stroke()
        windx[j] = windx[j] -2
        if windx[j] < 0 then
          windx[j] = 140
          windy[j] = math.random(0,64)
          windLength[j] = math.random(10,15)
        end
      end
    end
    
    --note name indication
    screen.font_size(8)
    for j=1,16 do
      screen.move(j*7,math.floor(64 - (seq.scaledNotes[j]/2.14)))
      if seq.midiEventCheck[j] > 0 then 
      seq.midiEventCheck[j] = seq.midiEventCheck[j] - 1
      screen.level(math.floor(seq.midiEventCheck[j]/10))
      screen.text(MusicUtil.note_num_to_name(seq.scaledNotes[j],1))
      end
    end
    
    --mode indication
    if loopOn > 0 then 
    loopOn = loopOn - 1
    screen.level(math.floor(loopOn/10))
    screen.font_size(12)
    screen.move(42,36)
    screen.text_center("loop")
    end
    if rangeOn > 0 then 
    rangeOn = rangeOn - 1
    screen.level(math.floor(rangeOn/10))
    screen.font_size(12)
    screen.move(85,36)
    screen.text_center("range")
    end
    
    --range indication
    if minNoteOn > 0 then 
      minNoteOn = minNoteOn - 1
      screen.level(math.floor(minNoteOn/10))
      screen.font_size(8)
      screen.move(minNote,42)
      screen.text(MusicUtil.note_num_to_name(minNote,1))
      screen.move(minNote,48)
      screen.text(minNote)
    end
    if maxNoteOn > 0 then 
      maxNoteOn = maxNoteOn - 1
      screen.level(math.floor(maxNoteOn/10))
      screen.font_size(8)
      screen.move(maxNote,30)
      screen.text_right(MusicUtil.note_num_to_name(maxNote,1))
      screen.move(maxNote,36)
      screen.text_right(maxNote)
    end
    
    --flapping
    screen.move(xScreen,yScreen)
    screen.level(4)
    screen.font_size(20)
    if flap > 4 then flap = 1 end
    if flap == 1 then 
      screen.move_rel (0, -5)
      screen.text("v") 
    end
    if flap == 2 then 
      screen.text("-") 
    end
    if flap == 3 then 
      screen.move_rel (0, 5)
      screen.text("^") 
    end
    if flap == 4 then 
      screen.text("-") 
    end
    if animationCount%10 == 0 then
      flap = flap + 1
    end
  end
  
  
  screen.update()
end

function enc(n, delta)
  if loop then
    if n==1 then
      minimum = util.clamp(minimum + delta, 1, maximum)
      maximum = util.clamp(maximum + delta, minimum, 16)
    end
    if n==2 then
       minimum = util.clamp(minimum + delta, 1, maximum)
    end
    if n==3 then
      maximum = util.clamp(maximum + delta, minimum, 16)
    end
  end
  if range then
    if n==1 then
      minNote = util.clamp(minNote + delta, 0, maxNote)
      maxNote = util.clamp(maxNote + delta, minNote, 127)
      minNoteOn = 50
      maxNoteOn = 50
    end
    if n==2 then
      minNote = util.clamp(minNote + delta, 0, maxNote)
      minNoteOn = 100
      maxNoteOn = 50
    end
    if n==3 then
      maxNote = util.clamp(maxNote + delta, minNote, 127)
      minNoteOn = 50
      maxNoteOn = 100
    end
  end
  if patternMaker then
    if n==2 then
      patternSelect = util.clamp(patternSelect + delta, 1,16)
    end
    if n==3 then
      seq.notes[patternSelect] = util.clamp(seq.notes[patternSelect] + delta, 0, 127)
    end
  end
end

function key(n,z)
  if z == 1 then
    if n==2 and k3==0 then
      k2 = 1
      loop = true
      range = false
      loopOn = 100 -- number sets fade out time in screen update frames
    end
    if n==3 and k2==0 then
      k3 = 1
      loop = false
      range = true
      rangeOn = 100
    end
    if (n==2 and k3==1) or (n==3 and k2==1) then --scale screen goes here
      k2=1
      k3=1
      patternMaker = true
      loop = false
      range = false
    end
  end
  if z==0 then
    if n==2 then k2 = 0 end
    if n==3 then k3 = 0 end
    patternMaker = false
  end
  
end

function build_midi_device_list()
  midi_devices = {}
  for i = 1,#midi.vports do
    local long_name = midi.vports[i].name
    local short_name = string.len(long_name) > 15 and util.acronym(long_name) or long_name
    table.insert(midi_devices,i..": "..short_name)
  end
end

--from tehn's awake
function build_scale()
  notes = MusicUtil.generate_scale_of_length(params:get("root_note"), params:get("scale_mode"), 127)
  local num_to_add = 127 - #notes
  for i = 1, num_to_add do
    table.insert(notes, notes[127 - num_to_add])
  end
end

--scales 16n slider midi value to range
function midiToNote(midiVal)
  local noteResult = math.floor((midiVal/(127/(maxNote-minNote))) + minNote)
  local i=1
  while noteResult > notes[i] do 
    i = i + 1 
  end
  noteResult = notes[i]
  return noteResult
end


function clock.transport.start()
  running = true
end

function clock.transport.stop()
  running = false
  for i=0, 127 do
    out_midi:note_off(i,0,params:get("midi_out_channel"))
  end
end

function cleanup()
  for i=0, 127 do
    out_midi:note_off(i,0,params:get("midi_out_channel"))
  end
  
end
