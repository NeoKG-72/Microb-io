pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--microb-io (title and evolution)
--by neo_kg

function _init()
	poke(0x5f2e,1) --needed to be able to use custom palettes
 cartdata("microb_io_dev") --cartdata id to store saved data

 gene_data_src="a|1|3|0.05|4|0.03|5|2|10,9,0#b|1|4|0.05|1|0.03|7|2|12,1,7#c|1|2|0.05|3|0.03|10|2|8,2,7#d|1|1|0.05|2|0.03|15|2|11,3,7"
 gene_data=sssplit(gene_data_src,"#","|",",")
 mutation_data_src="intangible|true|2,0,0,2,0|4,7|0|0|20|10|89|46|86|40|1,5|30|31|4#cloak|true|1,1,0,2,0|3,7|0|0|20|10|102|46|104|40|1,5|30|31|4#pressure|true|1,1,1,1,0|1,3|0|0|20|10|115|72|110|40|10,9|30|31|4#dash attack|true|2,2,0,0,0|2,4|0|0|5|0|115|46|122|40|8,2|30|31|2#spore burst|true|2,1,1,0,0|2|0|0|10|0|102|59|98|40|8,2|30|31|3#dash escape|true|4,0,0,0,0|4|0|0|5|0|115|59|116|40|12,1|30|31|1#propulsion|true|3,0,1,0,0|4|-1|2|20|7|115|59|116|40|12,1|30|31|4#spikes|true|1,3,0,0,0|2|-1|2|20|7|115|59|116|40|13,1|30|31|4#membrane lock|true|3,1,0,0,0|3|-1|2|20|7|115|59|116|40|13,1|30|31|4#enhanced metabolism|false|1,0,0,2,1|4,7|0|0|0|0|102|59|98|40|8,2|||#cytotoxic membrane|false|1,2,1,0,0|2|0|0|0|0|115|59|116|40|8,2|||#fast flagella|false|1,1,2,0,0|4|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#hardened membrane|false|2,0,2,0,0|3|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#phenotypic amplification|false|1,0,0,0,3|2,6|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#enhanced cellular reconstruction|false|1,0,2,1,0|5|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#increased biomass density|false|1,2,0,1,0|1|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#sporulation|false|1,0,1,2,0|1,5|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2|#enhanced chemotaxis|false|1,2,0,0,1|1,4|0|0|0|0|lsx|lsy|ssx|ssy|c_table|sfx1|sfx2"
 mutation_data=sssplit(mutation_data_src,"#","|",",")

 custom_pal={[0]=0,1,2,3,4,-15,6,7,8,9,10,11,12,13,14,15}
 reset_pal()
 x_pressed = false
 o_pressed = false

 -- prev_update = _update
 -- prev_draw = _draw

  -- layer stack
  --  every open screen or menu is a "layer" in this list.
  --  layer_stack[1] is the base screen, the last item is the layer on top.
  --  only the top layer reads input, but all layers are drawn (bottom to top).
  --    buttons       grid of buttons to navigate
  --    row, col      currently focused cell (remembered)
  --    focused_btn   currently focused button (remembered)
  --    draw          function(layer) to render
  --    update        optional function(layer) for custom input handling
  --    cursor_mode   optional: show cursor on the focused button
  ui_layer_stack={}

 evolution_init()
end

--generic update for every ui layer
function _update()
  local layer = ui_layer_stack[#ui_layer_stack] --top ui layer

  --layers with fixed-focus=true use directional input for other actions
  if(not layer.fixed_focus) cycle_ui_btns(layer)

  local focused_btn = layer.focused_btn
  if layer.update then
    --this layer handles its own input (move gene,assing gene,...)
    layer.update(layer)
  elseif btnp(❎) and focused_btn.on_select then
    --run function stored in the focused button
    focused_btn.on_select(focused_btn)
  elseif btnp(🅾️) and #ui_layer_stack>1 then
    --goes back one layer (never closes the base screen)
    pop_ui_layer()
  end
end

--generic draw for every layer
function _draw()
  cls()

  --only the cursor in the topmost screen (if it has one) is drawn
  local cursor_layer
  for layer in all(ui_layer_stack) do
    if (layer.cursor_mode) cursor_layer = layer
  end

  --draw layers from bottom to top
  for layer in all(ui_layer_stack) do
    layer.draw(layer)
    if (layer==cursor_layer) draw_cursor(layer)
  end
end

function load_game()
end

function save_game()
end

-->8
--title screen state

function title_init()
end

function title_update()
end

function title_draw()
end

-->8
--evolution screen state
function evolution_init()
	--player data
 plyr={
  score_lo=0,score_hi=0, --lower and higher parts of score
  c_matter=0,
  t_matter=0,
  c_nucleos=0,
  t_nucleos=0,
  level=1,
  genes={},
  c_stats={}, --current stats
  n_stats={}, --updated stats
  stat_mods={}, --stat modifiers calculated from genes and mutations
  mutations={},
  pas_muts={}, --passive mutations
  act_muts={}, --active mutations
  emutation=1, --currently equipped mutation
 }
 n_act_muts=0
 n_pas_muts=0

  --6 rows: top buttons, 4 rows for gene slots, bottom buttons
  --can be navigated
	evo_btn_matrix={
		{},{},{},{},{},{},
	}

  --3 rows for mutation slots
  --can't be navigated
	evo_mut_matrix={
		{},{},{}
	}

  f_row,f_col=1,1
  -- evo_f_row,evo_f_col=1,1
  f_btn={}
  -- evo_f_btn={}
  show_cursor = true
  cursor_mode = "selec"
  -- cursor_x = 200
  -- cursor_y = 200

  chromossomes={}
  gene_slots={}
  f_gene_slot={}

	genes={}
	mutations={}
 nucleos=50

 gene_inventory={}
 --sel_gene = build_gene(3)

 --swap_gene_state = false

  local testing_inventory = split("2,2,2,4,4,1,1,1,3,3,3")
  for i=1,#testing_inventory do
    buy_gene(build_gene(testing_inventory[i]))
  end

 evo_btn_matrix[1][1] = make_ui_btn("","buy genes",true,6,6,7,7,true,false,46,1,{})

 --gene slots
 local gx,gy
 local gi=0 --gene index
 local gri={2,4,6,8}
 for r=2,5 do
  for c=1,4 do
   gi+=1
   gx=13+(31*(c-1))
   gy=26+(17*(r-2))
   evo_btn_matrix[r][c] = make_gene_slot(gx,gy,gi)
   gene_slots[gi] = evo_btn_matrix[r][c]
  end
 end
  genes_btn_matrix = {unpack(evo_btn_matrix,2,5)}

 --chromossomes and mutation slots
 local crx,cry
 local mi=0 --mutation index
 local cgi={0,0,0,0} --chromo gene indexes
 local cri={1,2,3} --chromo row indexes

  -- local gene_index_src = "1,5,2,6|2,6,3,7|3,7,4,8|5,9,6,10|6,10,7,11|7,11,8,12|9,13,10,14|10,14,11,15|11,15,12,16"
  -- local gene_indexes = ssplit(gene_index_src,"|",",")

 for i=1,3 do
  for c=1,3 do
   mi+=1

    --slot indexes
    --left column (top,btm) then right column (top,btm)
    local first_slot = (i-1)*4+c
    local gene_indexes = {first_slot,first_slot+4,first_slot+1,first_slot+5}

   crx=18+(31*(c-1))
   cry=31+(17*(i-1))
   evo_mut_matrix[i][c] = make_mutation_slot(crx+9,cry+2,mi)
   chromossomes[mi] = make_chromossome(crx,cry,gene_indexes,evo_mut_matrix[i][c])
  end
 end
  
 evo_btn_matrix[6][1] = make_ui_btn("mutation\ncatalogue","mut_catalogue",true,7,103,45,21,false,true,0,0,{8,2,5,7,5})
 evo_btn_matrix[6][2] = make_ui_btn("skip","skip_evolve",true,56,106,25,15,false,true,0,0,{10,9,2,7,5})
 evo_btn_matrix[6][3] = make_ui_btn("evolve!","confirm_evolve",true,85,106,36,15,false,true,0,0,{11,3,1,7,5})

  set_org_stats()
  plyr.c_stats = plyr.n_stats

  -- _update=evolution_update
  -- _draw=evolution_draw
  push_ui_layer{
    buttons=evo_btn_matrix,
    draw=evolution_draw,
    cursor_mode="selec"
  }
end

--deprecate?
function evolution_update()

 cycle_ui_btns(evo_btn_matrix)
 evo_f_row = f_row
 evo_f_col = f_col
 evo_f_btn = f_btn

  --draw cursor
 if (f_btn!=nil) then
  cursor_x = evo_f_btn.x + evo_f_btn.w-2
  cursor_y = evo_f_btn.y + evo_f_btn.h-2
  cursor_mode = "selec"
 end

 --set_org_stats()

 if (f_btn.btype=="gene slot") f_gene_slot = f_btn

  x_pressed = btnp(❎)
  o_pressed = btnp(🅾️)

 if (btnp(❎)) then --select
  if (f_btn.btype=="gene slot") then
   gene_slot_menu_open(gene_slots[f_btn.gene_index])
  end
 end
 if (btnp(🅾️)) then --back
 end
end

function evolution_draw(layer)
 --window base
 --replace this with string-based function later!
 sspr(0,92,128,26,0,0)
 sspr(0,120,128,8,0,120)
 sspr(0,120,128,1,0,26,128,94)
 sspr(3,118,122,2,3,100)

 fillp(▒)
 rect(17,30,110,81,13)
 rect(48,30,79,81,13)
 rect(17,47,110,64,13)
 fillp()

 --draw chromossomes
 draw_chromossomes()

 -- draw_ui_btns(evo_btn_matrix,evo_f_btn)
 draw_ui_btns(layer.buttons,layer.focused_btn)

 --draw gene slots
 for gen_slot in all(gene_slots) do
  if (gen_slot.gene!=nil) draw_gene(gen_slot.gene,gen_slot.x+1,gen_slot.y+1)
 end

 --draw mutation slots
 for mutations_row in all(evo_mut_matrix) do
 	for c_mut in all(mutations_row) do
 		sspr(c_mut.sx,c_mut.sy,c_mut.w,c_mut.h,c_mut.x,c_mut.y)
 		if (c_mut.activated) draw_mutation_crystal(c_mut.mutation,c_mut.x+1,c_mut.y+1,false)
 	end
 end

 --draw gene inventory
 if (#gene_inventory>0) then --has genes in inventory
  if (#gene_inventory>9) sspr(64,8,11,3,111,8) --draw "more genes" icon
  for i=0,8 do
   local dgene = gene_inventory[#gene_inventory-i]
   if (dgene!=nil) draw_gene(dgene,39+(8*i),6)
  end
 end

  --print organism's stats

  -- local stat_col = 13
  -- for dstat,dstat_val in pairs(plyr.n_stats) do
  --   local stat_txt = {max_health="hp",atk="at",def="df",max_speed="sp",reg="rg"}
  --   local stat_xc = {max_health=18,atk=49,def=80,max_speed=111,reg=18}
  --   local stat_y = {max_health=88,atk=88,def=88,max_speed=88,reg=94}
  --   local val_txt = clamp_number(dstat_val,4,true)
  --   local txt = stat_txt[dstat]..":"..val_txt
  --   local stat_x = center_txt(txt,stat_xc[dstat])

  --   if (dstat_val>plyr.c_stats[dstat]) then stat_col = 3
  --   elseif (dstat_val<plyr.c_stats[dstat]) then stat_col = 8
  --   else stat_col = 13 end
  --   print(txt,stat_x,stat_y[dstat],stat_col)
  -- end

  --stat names in same order as player stats
  local stat_txt=split("hp,at,df,sp,rg")
  local stat_key=split("max_health,atk,def,max_speed,reg")
  set_org_stats()

  for i=1,5 do
    local key=stat_key[i]
    local new_val=plyr.n_stats[key]
    local old_val=plyr.c_stats[key]
    local txt=stat_txt[i]..":"..clamp_number(new_val,4,true)
    local center_xcs={18,49,80,111,18}
    local center_x=center_xcs[i]
    local text_y=88+(i\5)*6
    local stat_col=13
    if (new_val>old_val) stat_col=3
    if (new_val<old_val) stat_col=8
    print(txt,center_txt(txt,center_x),text_y,stat_col)
  end

 print_outl("genes",7,5,true,16,7)
 print_outl(pad_number(nucleos,4,false),7,5,true,16,16)
end

--build gene from source data and index
function build_gene(gene_index)
	return make_gene(gene_index,unpack(gene_data[gene_index]))
end

function make_gene(index,name,tier,stat_increased,num_increase,stat_decreased,num_decrease,cost,min_game_level,c_table)
 local ngene = {
 	index=index,
  name=name,
  tier=tier,
  stat_increased=stat_increased,
  num_increase=num_increase,
  stat_decreased=stat_decreased,
  num_decrease=num_decrease,
  cost=cost,
  min_game_level=min_game_level,
  c_table=c_table 
 }
 return ngene
end

function make_gene_slot(x,y,gene_index)
	local n_gslot=make_ui_btn(gene_index,open_gene_slot_menu,true,x,y,9,9,true,false,53,29,{})
	n_gslot.gene_index=gene_index
	n_gslot.gene_id=""
  n_gslot.gene=nil
  n_gslot.chromossomes={}
	n_gslot.activated=false
	return n_gslot
end

--build mutation from source data and index
function build_mutation(mut_index)
	return make_mutation(mut_index,unpack(mutation_data[mut_index]))
end

function make_mutation(index,name,active,gene_tiers,spec,stat_bonus,stat_bonus_v,cooldown,duration,lsx,lsy,ssx,ssy,c_table,sfx1,sfx2,func)
 --sssplit collapses single-value lists and leaves booleans as strings
 if (type(spec)!="table") spec={spec}
 local nmutation = {
 	index=index,
  name=name,
  active=(active==true or active=="true"),
  gene_tiers=gene_tiers, --exact counts required for each tier
  spec=spec, --required specializations
  stat_bonus=stat_bonus, --stat increased if passive
  stat_bonus_v=stat_bonus_v, --value of stat increase if passive (in %)
  c_cooldown=cooldown,cooldown=cooldown,
  duration=duration,
  lsx=tonum(lsx),lsy=tonum(lsy),ssx=tonum(ssx),ssy=tonum(ssy),
  c_table=type(c_table)=="table" and c_table or {8,2}, --unfinished art uses a plain crystal
  sfx1=sfx1,sfx2=sfx2, --sfx
  func=func --function
 }
 return nmutation
end

function make_mutation_slot(x,y,mut_index)
	local n_mslot=make_ui_btn(mut_index,"mutation slot",false,x,y,12,12,true,false,63,28,{})
	n_mslot.mut_index=mut_index
	n_mslot.mutation={}
	n_mslot.activated=false
  n_mslot.chromossome={}
	return n_mslot
end

function make_chromossome(x,y,gene_indexes,mutation_slot)
	local n_chromo={
		x=x,y=y,
		sx=8,sy=0,sw=30,sh=16,
		gene_indexes=gene_indexes,
    gene_slots={},
		genes_l={},
		mutation_slot=mutation_slot
	}

 for i=1,#gene_indexes do
  -- n_chromo.gene_slots[i] = gene_slots[gene_indexes[i]]
  add(n_chromo.gene_slots,gene_slots[gene_indexes[i]])
  add(gene_slots[gene_indexes[i]].chromossomes,n_chromo)
 end
	n_chromo.mutation_slot.chromossome=n_chromo

	return n_chromo
end

--directly assigns gene by gene index and slot index
function assign_gene(gene_index,gene_id)
	local gene = build_gene(gene_id)
  plyr.genes[gene_index] = gene
	gene_slots[gene_index].gene_id = gene_id
	gene_slots[gene_index].gene = gene
	evaluate_chromos(gene_slots[gene_index])
  set_org_stats()
end

-- --assigns currently selected gene to currently selected slot
-- function assigns_sel_gene()
-- 	local gene = sel_gene
-- 	local gene_index = f_gene_slot.gene_index
--   plyr.genes[gene_index] = gene
-- 	gene_slots[gene_index].gene_id = gene.index
-- 	gene_slots[gene_index].gene = gene
-- 	del(gene_inventory,gene)
-- 	evaluate_chromos(gene_slots[gene_index])
-- end

--assigns a gene to a slot
function place_gene(gene,slot)
  plyr.genes[slot.gene_index] = gene
  slot.gene_id = gene.index
  slot.gene = gene
  del(gene_inventory,gene) --removes from inventory, if it wasn't moving/swaping
  evaluate_chromos(slot)
end

--deletes the gene in the currently selected slot
function delete_gene()
	local gene_index = f_gene_slot.gene_index
	f_gene_slot.gene_id=nil
	f_gene_slot.gene = nil
	plyr.genes[gene_index] = nil
  set_org_stats()
	evaluate_chromos(f_gene_slot)
end

--buys a gene for the inventory in exchange for nucleos
function buy_gene(gene)
	nucleos = max(0,nucleos-gene.cost)
	add(gene_inventory,gene)
end

function evaluate_chromos(gene_slot)
	for chromo in all(gene_slot.chromossomes) do
		evaluate_chromo(chromo)
	end
  set_org_stats()
end

--evaluate if the chromossome can unlock a mutation, compares the genes attached to the chromossome
--to the requirements of all mutations
function evaluate_chromo(chromossome)
  local tiers={0,0,0,0,0}
  local specs={0,0,0,0,0,0,0}
  local unlocked_mut

  --count tiers and specializations
  for slot in all(chromossome.gene_slots) do
    local g=slot.gene
    if g then
      tiers[g.tier]+=1 --add to the gene tier counters
      specs[g.stat_increased]+=1 --add to the gene specialization counters
    end
  end

  --check every mutation for possible matches
  for i=1,#mutation_data do
    local eval_mut=build_mutation(i)
    local req_spec=eval_mut.spec --required specializations
    local ok

    --specialization requirement
    if #req_spec==1 then --single specialization
      ok=specs[req_spec[1]]>=3
    else --double specialization
      ok=specs[req_spec[1]]==2 and specs[req_spec[2]]==2
    end

    --tier requirement
    if ok then
      local req_t=eval_mut.gene_tiers --required tiers
      for t=1,5 do --check if counted gene tiers matches the requirement for the evalued mutation
        if tiers[t]!=req_t[t] then
          ok=false
          break
        end
      end

      if ok then
        unlocked_mut = i
        break
      end
    end
  end

  if (unlocked_mut != nil) then
    assign_mutation(chromossome.mutation_slot.mut_index,unlocked_mut)
  else
    delete_mutation(chromossome.mutation_slot)
  end
end

function assign_mutation(mut_index,mut_id)
	local mutation = build_mutation(mut_id)
	local mut_slot = chromossomes[mut_index].mutation_slot
	mut_slot.mut_index = mut_index
	mut_slot.mutation = mutation
	mut_slot.activated = true
	plyr.mutations[mut_index] = mutation
end

function delete_mutation(mutation_slot)
  mutation_slot.mutation = nil
  mutation_slot.activated = false
  plyr.mutations[mutation_slot.mut_index] = nil
end

--enhance later
--call every time org stats need to be recalculated
--leveling up, getting new genes or mutations
--if org is npc, ignore genes and mutations
function set_org_stats()
	--set base stats first
  local stats={}

	--base stats
	local upd_stats={}

	--stat modifiers
	local stat_mods={1,1,1,1,1}

	--stats in this scope are referenced from index
	--[1] max health
	--[2] attack
	--[3] defense
	--[4] max speed
	--[5] regeneration
  --[6] ability strength
  --[7] ability speed
	upd_stats[1]=flr(10+(plyr.level*0.75)) --max health
	upd_stats[2]=flr(1.7+plyr.level/3) --attack
	upd_stats[3]=flr(0.8+plyr.level/3) --defense
	upd_stats[4]=min(6,1+(plyr.level/10)*0.5) --max speed
	upd_stats[5]=(plyr.level/5)*0.2 --regeneration

	--stat modifications from passive mutations
	for mutation in all(plyr.pas_muts) do
		if (mutation.stat_bonus>0) stat_mods[mutation.stat_bonus]+=mutation.stat_bonus_v
	end
	--stat modification from genes
  for i=1,16 do
    local gene = plyr.genes[i]
    if (gene != nil) then
    	stat_mods[gene.stat_increased]+=gene.num_increase
  		stat_mods[gene.stat_decreased]-=gene.num_decrease
    end
	end
	for i=1,#upd_stats do --apply modifications on base stats
  	upd_stats[i]*=(stat_mods[i])
	end

	stats.max_health=upd_stats[1]
	stats.atk=upd_stats[2]
	stats.def=upd_stats[3]
	stats.max_speed=upd_stats[4]
	stats.reg=upd_stats[5]
	--stats.acc=0.3
	plyr.n_stats=stats
	plyr.stat_mods=stat_mods
end

-->8
--gene slot options menu

--deprecate?
function gene_slot_menu_open(f_gene_slot)
  x_pressed,o_pressed = false,false
  f_row,f_col = 1,1

  --coords for the gene slot menu
  gsm_y = f_gene_slot.y+10

  gene_slot_menu_btns={}
  if (f_gene_slot.gene!=nil) then
    gsm_x = f_gene_slot.x-13
    gene_slot_menu_btns = {{},{},{},{}}
    add(gene_slot_menu_btns[1],make_ui_btn("move","move gene",true,gsm_x+4,gsm_y+4,10,5,false,false,0,0,{}))
    add(gene_slot_menu_btns[2],make_ui_btn("swap","swap gene",true,gsm_x+4,gsm_y+12,10,5,false,false,0,0,{}))
    add(gene_slot_menu_btns[3],make_ui_btn("replace","replace gene",true,gsm_x+4,gsm_y+20,10,5,false,false,0,0,{}))
    add(gene_slot_menu_btns[4],make_ui_btn("discard","discard gene",true,gsm_x+4,gsm_y+28,10,5,false,false,0,0,{}))
    gsm_w = 35
    gsm_h = 37
  else
    gsm_x = f_gene_slot.x-5
    gene_slot_menu_btns = {{}}
    add(gene_slot_menu_btns[1],make_ui_btn("add","add gene",true,gsm_x+4,gsm_y+4,10,5,false,false,0,0,{}))
    gsm_w = 19
    gsm_h = 13
  end

  _update = gene_slot_menu_update
  _draw = gene_slot_menu_draw
end

--deprecate?
function gene_slot_menu_update()
 
  cycle_ui_btns(gene_slot_menu_btns)
  gen_slt_men_f_row = f_row
  gen_slt_men_f_btn = f_btn

  x_pressed = btn(❎)
  o_pressed = btn(🅾️)

  local can_add_gene = (#gene_inventory>0)
  if (btnp(❎)) then --select
    if (f_btn!=nil) then
      if (f_btn.btype=="move gene") move_gene_state(false)
      if (f_btn.btype=="swap gene") move_gene_state(true)
      if (f_btn.btype=="discard gene") confirm_menu_open(gene_slot_menu_update,gene_slot_menu_draw,delete_gene,"discard this gene?")
      if (f_btn.btype=="add gene" or f_btn.btype=="replace gene") then
        if (can_add_gene) then assign_gene_state() else sfx(9) end
      end
    end
  end
  if (btnp(🅾️)) then --back
    return_evo_screen()
  end
end

--deprecate?
function gene_slot_menu_draw()
 evolution_draw()

 draw_panel(gsm_x,gsm_y,gsm_w,gsm_h)
 draw_ui_btns(gene_slot_menu_btns,f_btn)
end

--options menu for gene slots
function open_gene_slot_menu(slot)
  f_gene_slot = slot --remember owner slot

  if slot.gene then --if slot has a gene
    local start_move_gene = function(pressed_button)
      move_gene_state(pressed_button.label=="swap") 
    end

    open_menu(slot.x+4,slot.y+10,"move,swap,replace,discard",
      start_move_gene, --move gene
      start_move_gene, --swap gene
      assign_gene_state, --replace gene
      function() --discard gene (asks for confirmation first)
        open_confirm("discard this gene?",delete_gene)
      end
    )
  else --if slot is empty
    open_menu(slot.x+4,slot.y+10,"add",assign_gene_state)
  end
end

-->8
--assigning gene state
function assign_gene_state()
  --get unique genes available in inventory
  available_genes = remove_duplicates(gene_inventory)

  --if slot already has a gene, try to remove it from the list of available genes
  if f_gene_slot.gene then
    for gene in all(available_genes) do
      if (gene.name==f_gene_slot.gene.name) then
        del(available_genes,gene)
        break
      end
    end
  end

  if #available_genes==0 then --no available genes
    sfx(9)
    return
  end

  pop_ui_layer()

  -- sel_gene_index = 1
  -- sel_gene = available_genes[1]
  -- cursor_mode = "addg"

  -- _update = assign_gene_update
  -- _draw = assign_gene_draw

  local sel_gene_index = 1

  push_ui_layer{
    buttons = {{f_gene_slot}},
    fixed_focus = true, --directionl output cycles genes
    cursor_mode = "addg",

    update = function()
      if (btnp(⬅️)) sel_gene_index-=1
      if (btnp(➡️)) sel_gene_index+=1
      --wrap around
      sel_gene_index=(sel_gene_index-1)%#available_genes+1
    
      if btnp(❎) then --confirm gene selection
        place_gene(available_genes[sel_gene_index],f_gene_slot)
        pop_ui_layer()
      elseif btnp(🅾️) then --cancel
        pop_ui_layer()
      end
    end,

    draw = function()
      draw_gene(available_genes[sel_gene_index],f_gene_slot.x+1,f_gene_slot.y+1) --gene preview
      sspr(39,27,13,13,f_gene_slot.x-2,f_gene_slot.y-2)
      draw_arrow(f_gene_slot.x+12,f_gene_slot.y+1,btn(➡️),false)
      draw_arrow(f_gene_slot.x-8,f_gene_slot.y+1,btn(⬅️),true)
    end
  }
end

--deprecate?
function assign_gene_update()
  x_pressed = btn(❎)
  o_pressed = btn(🅾️)

  --cycle available genes to assign
  if (btnp(⬅️)) sel_gene_index-=1
  if (btnp(➡️)) sel_gene_index+=1
  if (sel_gene_index>#available_genes) then
    sel_gene_index=1
  elseif (sel_gene_index<=0) then
    sel_gene_index=#available_genes
  end
  sel_gene = available_genes[sel_gene_index]

  if (btnp(❎)) then --confirm, assigns the selected gene in the selected slot
    assigns_sel_gene()
    return_evo_screen()
  end
  if (btnp(🅾️)) then --cancel, return to evolution screen
    return_evo_screen()
  end
end

--deprecate?
function assign_gene_draw()
  cursor_x = f_gene_slot.x + 6
  cursor_y = f_gene_slot.y + 7

  -- evolution_draw()

  draw_gene(sel_gene,f_gene_slot.x+1,f_gene_slot.y+1)
  sspr(39,27,13,13,f_gene_slot.x-2,f_gene_slot.y-2) --frame selected gene

  --arrows
  if (btn(➡️)) pal({[7]=6,[6]=13,[13]=1})
  sspr(58,18,5,7,f_gene_slot.x+12,f_gene_slot.y+1)
  reset_pal()
  if (btn(⬅️)) pal({[7]=6,[6]=13,[13]=1})
  sspr(58,18,5,7,f_gene_slot.x-8,f_gene_slot.y+1,5,7,true)
  reset_pal()

  draw_cursor()
end

-->8
--moving gene state

--deprecate?
function old_move_gene_state()
  swap_gene_state = swap_gene
  sel_gene = f_gene_slot.gene
  sel_gene_prev_slot = f_gene_slot
  f_row = evo_f_row-1
  f_col = evo_f_col

  delete_gene()

  if (swap_gene_state) then cursor_mode="swap" else cursor_mode = "move" end

  _update = move_gene_update
  _draw = move_gene_draw
end

--works when simply moving or swaping
-- is_swap: true = if target slot has gene, swap the two genes
function move_gene_state(is_swap)
  local origin_slot = f_gene_slot
  local carried_gene = origin_slot.gene
  local base_layer = ui_layer_stack[1] --ui layer to return to

  pop_ui_layer() --close gene slot menu
  delete_gene() --gene leaves slot when moving

  push_ui_layer{
    buttons = genes_btn_matrix,
    row = base_layer.row-1,
    col = base_layer.col,
    cursor_mode = is_swap and "swap" or "move",

    update = function(layer)
      local target_slot = layer.focused_btn --focused slot

      if btnp(❎) then --if confirm: place carried gene in target slot
        if is_swap and target_slot.gene then --if new slot has gene both switch p´laces
          place_gene(target_slot.gene,origin_slot)
        end
        place_gene(carried_gene,target_slot)

        --set evo screen focus on new slot
        base_layer.row = layer.row+1
        base_layer.col = layer.col
        base_layer.focused_btn = target_slot
        pop_ui_layer()
      elseif btnp(🅾️) then --if cancel: return gene to origin slot
        place_gene(carried_gene,origin_slot)
        pop_ui_layer()
      end
    end,

    draw = function(layer)
      local hovered_slot = layer.focused_btn
      --redraw slots and genes
      draw_ui_btns(genes_btn_matrix,hovered_slot)
      for slot in all(gene_slots) do
        if (slot.gene) draw_gene(slot.gene,slot.x+1,slot.y+1)
      end

      --carried gene follows cursor
      draw_gene(carried_gene,hovered_slot.x+1,hovered_slot.y+1)
    end
  }
end

--deprecate?
function move_gene_update()
  cycle_ui_btns(genes_btn_matrix)

  if (f_btn.btype=="gene slot") f_gene_slot = f_btn
  local new_gene_slot = f_gene_slot

  if (f_btn!=nil) then
    cursor_x = f_btn.x + f_btn.w-4
    cursor_y = f_btn.y + f_btn.h-4
  end

  if (btnp(❎)) then --confirm, assigns the selected gene in the new selected slot
    --if in swap gene mode, take the gene in the new slot and assign it to the old slot
    if (swap_gene_state and f_gene_slot.gene != nil) then
      local c_sel_gene = sel_gene --cache current selected gene
      sel_gene = f_gene_slot.gene --set selected gene as old gene in new slot
      f_gene_slot = sel_gene_prev_slot --set selected slot as old slot
      assigns_sel_gene()

      sel_gene = c_sel_gene
      f_gene_slot = new_gene_slot
      assigns_sel_gene()
    else
      assigns_sel_gene()
    end

    evo_f_row = f_row+1
    evo_f_col = f_col
    return_evo_screen()
  end
  if (btnp(🅾️)) then --cancel, returns selected gene to the current slot, return to evolution screen
    f_gene_slot = sel_gene_prev_slot
    assigns_sel_gene()
    return_evo_screen()
  end
end

--deprecate?
function move_gene_draw()
  -- evolution_draw()

  --draw gene slots
  draw_ui_btns(genes_btn_matrix,f_btn)
  for gen_slot in all(gene_slots) do
    if (gen_slot.gene!=nil) draw_gene(gen_slot.gene,gen_slot.x+1,gen_slot.y+1)
  end

  --draw selected gene under cursor
  draw_gene(sel_gene,f_gene_slot.x+1,f_gene_slot.y+1)
  draw_cursor()
end

-->8
--ui functions

--open new ui layer on top of others
function push_ui_layer(layer)
  --start on 1st row and column unless told otherwise
  layer.row = layer.row or 1
  layer.col = layer.col or 1
  layer.focused_btn = layer.buttons[layer.row][layer.col]
  add(ui_layer_stack,layer)  
end

--closes top-most ui layer
--layer bellow becomes active again and regains focus
function pop_ui_layer()
  deli(ui_layer_stack)
end

--closes every layer except the base screen
function pop_all_ui_layers()
  while #ui_layer_stack>1 do pop_ui_layer() end
end

function make_ui_btn(label,on_select,focusable,x,y,w,h,sprt,gel,sx,sy,c_table)
  local n_btn={
		label=label,
		on_select=on_select,
		x=x,y=y,w=w,h=h,
		sprt=sprt or false,
    gel=gel or false,
		sx=sx,sy=sy,c_table=c_table,
    -- focusable=focusable,focused=false,selected=false
    focusable=focusable,selected=false
	}

 return n_btn
end

function draw_ui_btns(btn_list,mf_btn)
  local focused_btn = ui_layer_stack[#ui_layer_stack].focused_btn

 for buttons_row in all(btn_list) do
  for c_btn in all(buttons_row) do
    --draw sprite button
    if (c_btn.sprt) then
      if (c_btn==mf_btn) outl_spr(c_btn.sx,c_btn.sy,c_btn.w,c_btn.h,1,c_btn.x,c_btn.y,false)
      sspr(c_btn.sx,c_btn.sy,c_btn.w,c_btn.h,c_btn.x,c_btn.y)

      -- if (c_btn.gene) then
      --   print(c_btn.gene.name,c_btn.x+3,c_btn.y+2,8)
      -- end

    --draw gel button
    elseif (c_btn.gel) then
      draw_gel_btn(c_btn.x,c_btn.y,c_btn.w,c_btn.h,c_btn.c_table,c_btn.label,c_btn==focused_btn)

    --draw text only button
    else 
      --if (c_btn==mf_btn and c_btn.focusable) then
      if (c_btn==focused_btn) then
        print_outl(c_btn.label,7,1,true,c_btn.x,c_btn.y)
      else
        print_outl(c_btn.label,7,"d",true,c_btn.x,c_btn.y)
      end
    end
   --print(c_btn.label,c_btn.x,c_btn.y,8)
  end
 end
end

function cycle_ui_btns(layer)
 local grid=layer.buttons

 -- direction pressed this frame: -1, 0 or 1 on each axis
 local move_x=tonum(btnp(➡️))-tonum(btnp(⬅️))
 local move_y=tonum(btnp(⬇️))-tonum(btnp(⬆️))

 -- clamp inside the grid, use new row
 local new_row=mid(1,layer.row+move_y,#grid)
 local new_col=mid(1,layer.col+move_x,#grid[new_row])
 local new_btn=grid[new_row][new_col]

 if new_btn!=layer.focused_btn then
  sfx(8) --focus moved
 elseif move_x!=0 or move_y!=0 then
  sfx(9) --bumped into edge
 end
 layer.row,layer.col,layer.focused_btn=new_row,new_col,new_btn
end

--deprecate?
function confirm_menu_open(pprev_update,pprev_draw,pon_confirm,query_txt)
  x_pressed,o_pressed = false,false
  prev_f_row,prev_f_col,prev_f_btn = f_row,f_col,f_btn
  f_row,f_col = 1,2

  cfm_x,cfm_y = 23,101
  cfm_txt = query_txt

  prev_update = pprev_update --previous state update()
  prev_draw = pprev_draw --previous state draw()
  on_confirm = pon_confirm --action to confirm or not

  conf_menu_btns = {{
    make_ui_btn("confirm","confirm",true,36,118,0,0,false,false,0,0,0),
    make_ui_btn("cancel","cancel",true,68,118,0,0,false,false,0,0,0)
  }}

  _update = confirm_menu_update
  _draw = confirm_menu_draw
end

--deprecate?
function confirm_menu_update()
  
  cycle_ui_btns(conf_menu_btns)

  local cancel = false

  x_pressed = btnp(❎)
  o_pressed = btnp(🅾️)

  if (btnp(❎)) then --select
    if (f_btn.btype=="cancel") then
      cancel = true
    elseif (f_btn.btype=="confirm") then
      on_confirm()
      return_evo_screen()
    end
  else
  end
  if (btnp(🅾️) or cancel) then --back
    return_prev_btn_state()
  else
  end
end

--deprecate?
function confirm_menu_draw()
 prev_draw()

 draw_panel(cfm_x,cfm_y,81,27)
 draw_ui_btns(conf_menu_btns,f_btn)

 print(cfm_txt,28,107,5)
end

--opens a popup menu
-- labels: contains the option names
-- ...: one function per label in same order, wich is run when option is selected
function open_menu(cx,top_y,labels,...)
  local actions = {...} --functions in options
  local label_list = split(labels)
  local menu_buttons = {}
  local panel_w = 0

  for i=1,#label_list do
    panel_w = max(panel_w,#label_list[i]*4+7) --width: longest label + padding (7px)
  end
  local panel_x = cx-panel_w\2 --"\" for integer division (!)
  local panel_h = #label_list*8+5 --8px per option + padding (5px)

  --one button per option
  for i=1,#label_list do
    add(menu_buttons,{make_ui_btn(label_list[i],actions[i],true,panel_x+4,top_y+8*i-4,10,5,false,false,0,0,{})})
  end

  push_ui_layer{
    buttons = menu_buttons,
    draw = function(layer)
      draw_panel(panel_x,top_y,panel_w,panel_h)
      draw_ui_btns(menu_buttons,layer.focused_btn)
    end
  }
end

--opens a popup confirm menu
function open_confirm(question,on_confirm)
  push_ui_layer{
    col = 2, --start on cancel for safety

    buttons = {{
      make_ui_btn("confirm",function()
        --if "confirm" selected, execute the action and return to base screen
        on_confirm()
        pop_all_ui_layers()
      end,true,36,118,0,0,false,false,0,0,0),
      --if "cancel" selected, returns to previous screen
      make_ui_btn("cancel",pop_ui_layer,true,68,118,0,0,false,false,0,0,0)
    }},

    draw = function(layer)
      draw_panel(23,101,81,27)
      draw_ui_btns(layer.buttons,layer.focused_btn)
      print(question,28,107,5)
    end
  }
end

-- warning popup
-- -on button press: just close and return to previous screen
-- -show warning icon
-- -show warning text
-- -auto size popup to text

function warning_popup_open(text,warning_type)
end

function warning_popup_update()
end

function warning_popup_draw()

end

--deprecate?
function return_prev_btn_state()
 f_row = prev_f_row
 f_col = prev_f_col
 f_btn = prev_f_btn
 _update = prev_update
 _draw = prev_draw
end

--deprecate?
function return_evo_screen()
  f_row = evo_f_row
  f_col = evo_f_col
  f_btn = evo_f_btn
  _update = evolution_update
  _draw = evolution_draw
end

function draw_panel(x,y,w,h)
 local panel_w = max(w,12)
 local panel_h = max(h,12)
 local panel_edge_w = max(w-12,0)
 local panel_edge_h = max(h-12,0)

 sspr(18,80,6,6,x,y) --top left corner
 sspr(24,80,6,6,x+panel_w-6,y) --top right corner
 sspr(18,86,6,6,x,y+panel_h-6) --bottom left corner
 sspr(24,86,6,6,x+panel_w-6,y+panel_h-6) --bottom right corner

 if (panel_edge_w>0) then
  sspr(23,80,2,6,x+6,y,panel_edge_w,6) --top edge
  sspr(23,86,2,6,x+6,y+panel_h-6,panel_edge_w,6) --bottom edge
 end
 if (panel_edge_h>0) then
  sspr(18,85,6,2,x,y+6,6,panel_edge_h) --left edge
  sspr(24,85,6,2,x+panel_w-6,y+6,6,panel_edge_h) --right edge
 end

 if (panel_edge_h>0 and panel_edge_w>0) then 
  rectfill(x+6,y+6,x+panel_w-6,y+panel_h-6,6) --core
 end
end

function draw_gel_btn(x,y,w,h,c_table,txt,focused)
	local gbtn_w = max(w,8)
	local gbtn_h = max(h,8)
  local gbtn_edge_w = max(w-8,0)
  local gbtn_edge_h = max(h-8,0)

  if (focused) then
    pal(8,c_table[2])
    pal(2,c_table[1])
    pal(1,7)
  else
    pal(8,c_table[1])
    pal(2,c_table[2])
    pal(1,c_table[3])
  end

  sspr(93,7,4,4,x,y) --top left corner
  sspr(97,7,4,4,x+gbtn_w-4,y) --top right corner
  sspr(93,11,4,4,x,y+gbtn_h-4) --bottom left corner
  sspr(97,11,4,4,x+gbtn_w-4,y+gbtn_h-4) --bottom right corner

  if (gbtn_edge_w>0) then
    sspr(96,7,2,4,x+4,y,gbtn_edge_w,4) --top edge
    sspr(96,11,2,4,x+4,y+gbtn_h-4,gbtn_edge_w,4) --bottom edge
  end
  if (gbtn_edge_h>0) then
    sspr(93,10,4,2,x,y+4,4,gbtn_edge_h) --left edge
    sspr(97,10,4,2,x+gbtn_w-4,y+4,4,gbtn_edge_h) --right edge
  end

  if (gbtn_edge_h>0 and gbtn_edge_w>0) then 
  	sspr(101,9,4,4,x+4,y+4,gbtn_edge_w,gbtn_edge_h) --core
    --rectfill(x+6,y+6,x+gbtn_w-6,y+gbtn_h-6,6) 
  end

  reset_pal()

  print_outl(txt,c_table[4],c_table[5],true,x+5,y+5)
end

--sprt_tbl: {sprite x, sprite y, width, height, offset from bottom-right corner of button}
function draw_cursor(layer)
  local sprt_tbl = {selec={40,8,7,9,2},addg={47,8,8,8,3},move={55,8,9,9,4},swap={40,17,9,9,4}}
  local sprt_x,sprt_y,sprt_w,sprt_h,offset=unpack(sprt_tbl[layer.cursor_mode])
  local button=layer.focused_btn
  -- if (show_cursor) sspr(sprt[1],sprt[2],sprt[3],sprt[4],cursor_x,cursor_y)
  if (show_cursor) sspr(sprt_x,sprt_y,sprt_w,sprt_h,button.x+button.w-offset,button.y+button.h-offset)
end

function draw_arrow(x,y,pressed,flipped)
  if (pressed) pal({[7]=6,[6]=13,[13]=1}) --darker colors when pressed
  sspr(58,18,5,7,x,y,5,7,flipped)
  reset_pal()
end

function draw_gene(gene,x,y)
  local dc_table = gene.c_table
  pal(8,dc_table[1])
  pal(2,dc_table[2])
  sspr(120,20,7,7,x,y)
  reset_pal()
  print(gene.name,x+2,y+1,dc_table[3])
end

function draw_mutation_crystal(mutation,x,y,big)
 local csx,csy,csz=0,0,0
 local dsx,dsy,dsz,iofst=0,0,0,0
 pal(8,mutation.c_table[1])
 pal(2,mutation.c_table[2])
 if (big) then
  dsx=mutation.lsx
  dsy=mutation.lsy
  dsz,iofst=13,3 --icon size and offset
  csx,csy,csz=109,0,19 --crystal sprite and size
 else
  dsx=mutation.ssx
  dsy=mutation.ssy
  dsz,iofst=6,2 --icon size and offset
  csx,csy,csz=109,20,10 --crystal sprite and size
 end
 
 sspr(csx,csy,csz,csz,x,y) --crystal
 reset_pal()
 if (dsx and dsy) sspr(dsx,dsy,dsz,dsz,x+iofst,y+iofst) --icon, when specified
end

function draw_chromossomes()
	for chromo in all(chromossomes) do
    --draw alleles
    for i=1,#chromo.gene_slots do
      local gene = chromo.gene_slots[i].gene
      if (gene!=nil) do
        local allele_pos = {1,5,23,27} --index of gene related to chromossome corresponds to a x position to draw allele
        pal(7,gene.c_table[1])
        pal(13,gene.c_table[2])
        sspr(38,0,2,10,chromo.x+allele_pos[i],chromo.y+3)
        reset_pal()
      end
    end

    --recolor chromossome if activated and has mutation equipped
		if (chromo.mutation_slot.activated) then
			local col_assocs = {
				[1]={12,1,5}, --dark blue
				[10]={10,9,4}, --yellow
				[8]={14,8,2}, --red
				[13]={6,13,1}, --grey
				[12]={7,12,1} --blue
			}
			local main_col = chromo.mutation_slot.mutation.c_table[1]
			pal(7,col_assocs[main_col][1])
			pal(6,col_assocs[main_col][2])
			pal(13,col_assocs[main_col][3])
		end
    sspr(chromo.sx,chromo.sy,chromo.sw,chromo.sh,chromo.x,chromo.y)
    reset_pal()
  end
end
-->8
--gfx functions

--create fx particle (dot/circle)
function add_fx(fx_table,x,y,die,dx,dy,grav,grow,shrink,r,oval,fill,c_table)
  local fx={
    x=x,y=y,
    t=0,die=die,
    dx=dx,dy=dy,
    grav=grav,
    grow=grow,
    shrink=shrink,
    sprit=false,
    txt=false,
    oval=oval,
    r=r or 1,
    fill=fill, --0: filled, 1: checkered, 2: hollow
    c=0,
    c_table=c_table
  }
  add(fx_table,fx)
end

--create fx particle (sprite)
function add_sprfx(fx_table,x,y,die,dx,dy,grav,sx,sy,sw,sh,outl_col)
 local fx={
  x=x,y=y,
  t=0,die=die,
  dx=dx,dy=dy,
  grav=grav,
  grow=false,
  shrink=false,
  sprit=true,
  txt=false,
  sx=sx,sy=sy,sw=sw,sh=sh,
  r=(sw!=nil) and sw or 1,
  outl_col=outl_col
 }
 add(fx_table,fx)
end

--update fx particles
function upd_fx(fx_table)
  for fx in all(fx_table) do
    
    --lifetime
    fx.t+=1
    if (fx.t>fx.die) then del(fx_table,fx) end
    
    if (not fx.sprit) then --if fx is dot/circle, set color
      if fx.t/fx.die < 1/#fx.c_table then
        fx.c=fx.c_table[1]
      elseif fx.t/fx.die < 2/#fx.c_table then
        fx.c=fx.c_table[2]
      elseif fx.t/fx.die < 3/#fx.c_table then
        fx.c=fx.c_table[3]
      elseif fx.t/fx.die < 4/#fx.c_table then
        fx.c=fx.c_table[4]
      end
    end
    
    --physics
    fx.dy+=fx.grav

    if (fx.grow) fx.r+=.15
    if (fx.shrink) fx.r-=.15
    
    --movement
    fx.x+=fx.dx
    fx.y+=fx.dy
  end
end

--renders fx particles
function draw_fx(fx_table)
  for fx in all(fx_table) do
    
    if (fx.sprit) then --if particle is sprite
     if (fx.outl_col != nil) then outl_spr(fx.sx,fx.sy,fx.sw,fx.sh,fx.outl_col,fx.x,fx.y,false) end
     sspr(fx.sx,fx.sy,fx.sw,fx.sh,fx.x,fx.y)
    
    else --if particle is dot/circle
      --draw pixel for size 1, draw
      --circle for larger
      if fx.r<=1 then
        pset(fx.x,fx.y,fx.c)
      else
        if (fx.fill==1) fillp(▒)
        if (fx.oval) then --oval
          local params={fx.x,fx.y,fx.x+1+(fx.r*2),fx.y+1+(fx.r*2),fx.c}
          if (fx.fill==0 or fx.fill==1) then
            ovalfill(unpack(params))
          else
            oval(unpack(params))
          end
        else --circle
         local params={fx.x,fx.y,fx.r,fx.c}
         if (fx.fill==0 or fx.fill==1) then
          circfill(unpack(params))
         else
          circ(unpack(params))
         end
        end
      end
     fillp()
    end
  end
end

function reset_pal()
 pal()
 pal(custom_pal,1)
end

--draws outline of sprite
function outl_spr(sx,sy,sw,sh,col_outl,x,y,flp)
 --zero palette to outline color
 for c=1,15 do pal(c,col_outl) end
 
 --draw outline
 sspr(sx,sy,sw,sh,x+1,y,sw,sh,flp)
 sspr(sx,sy,sw,sh,x-1,y,sw,sh,flp)
 sspr(sx,sy,sw,sh,x,y+1,sw,sh,flp)
 sspr(sx,sy,sw,sh,x,y-1,sw,sh,flp)
 
 --reset palette
 reset_pal()
end

--draws sprite with outline (only for sprites that never get recolored)
function outl_spr_d(sx,sy,sw,sh,col_outl,x,y,flp)
 outl_spr(sx,sy,sw,sh,col_outl,x,y,flp)
 sspr(sx,sy,sw,sh,x,y,sw,sh,flp)
end

--prints text with outline
--"\^o<color><bits>"
--<color>: a single hex digit (0-f) representing the outline color.
--<bits>: two hex digits indicating which of the 8 neighboring pixels to draw (from 01 to ff).
--ff: full 8-way outline.
--5a: 4-way cardinal outline (up, down, left, right).
--
--col outl is now given as a single-digit bit that points to one color in the palette
--"full" tells wether outline is full (all 8 sides of the pixel) or not (just the four cardinal sides)
function print_outl(txt,txt_col,outl_col,full,x,y)
 local bits=""
 if (full) do bits="ff" else bits="5a" end
 local str="\^o"..outl_col..bits..txt
 print(str,x,y,txt_col)
end

-->8
--auxiliar functions

--converts a number from an interval to another
function map_range(in_value,in_min,in_max,out_min,out_max,in_bounds)
 local value=((in_value-in_min)/(in_max-in_min))*(out_max-out_min)+out_min

 --returns the base value
 if (not in_bounds) return value

 --returns the value restricted to the specified interval
 if (out_min<out_max) then
  return max(min(value,out_max),out_min)
 else
  return max(min(value,out_min),out_max)
 end
end

function read_args(str)
 return unpack(split(str))
end

function has(table,value)
	local has = false
	
	for item in all(table) do
		if (item==value) then
			has = true
			break
		end
	end

	return has
end

--deprecate?
function copy_table(table)
	local ntable = {}
	for index,item in pairs(table) do
		ntable[index] = item
	end
	return ntable
end

-- function remove_duplicates(table)
--   local seen = {}
--   local unique = {}
  
--   for item in all(table) do
--     local key = ""
--     for k,v in pairs(item) do
--       local val=""

--       if (type(v)=="table") do
--         local subv = ""
--         for sv in all(v) do
--           subv..=sv
--         end
--         val..=subv
--       else
--         val = v
--       end
      
--       key..=k.."="..val..","
--     end
--     if not seen[key] then
--       seen[key] = true
--       add(unique, item)
--     end
--   end
  
--   return unique
-- end

--returns the gene list with only one gene per type
function remove_duplicates(gene_list)
  local seen = {}
  local unique = {}

  for gene in all(gene_list) do
    if not seen[gene.index] then
      seen[gene.index] = true
      add(unique,gene)
    end
  end

  return unique
end

--pads out a number adding 0's to either side of it
function pad_number(num,length,right)
 if (#tostr(num)>=length) return num
 if (right) then
  return pad_number(num,length-1,right).."0"
 else
  return "0"..pad_number(num,length-1,right)
 end 
end

--clamps a number into a fixed ammount of digits (counting a decimal dot)
function clamp_number(num,length,right)
  local txt = tostr(num)
  if (#txt<=length) return num
  if (right) then
    return sub(txt,1,length)
  else
    return sub(txt,#txt-length,#txt)
  end
end

function center_txt(txt,center_x)
  return center_x-#txt*2
end

--2 layer split()
function ssplit(str,char_a,char_b)
 local f_tbl=split(str,char_a)
 for i=1,#f_tbl do
  f_tbl[i] = split(f_tbl[i],char_b)
 end
 return f_tbl
end

--3 layer split()
function sssplit(str,char_a,char_b,char_c)
 local f_tbl=split(str,char_a)
 for i=1,#f_tbl do
  f_tbl[i] = split(f_tbl[i],char_b)
  for ii=1,#f_tbl[i] do
   f_tbl[i][ii] = split(f_tbl[i][ii],char_c)
   if (#f_tbl[i][ii] == 1) f_tbl[i][ii] = f_tbl[i][ii][1]
  end
 end
 return f_tbl
end

function replace_char(str,find,replace)
 local fstring=""
 for i=1,#str do
  if (str[i]==find) then fstring..=replace else fstring..=str[i] end
 end 
 return fstring
end


__gfx__
000000000777777000000000000000077777707700000000000000000000000012300dd0dd0007770000000000c0000000880000000c00000002222222000000
00000000766666677000000000000776666667770000000bbbbb0000333330045670d88daad07fff40000000000cc000880a88000cca00000222222222220000
0070070076666666670000000000766666666777000000bbb7bbb003337333089ab0d88daad07fff40000030000a0c080a0a0a80ca0a00002222222222222000
00077000ddddd66666700000000766666ddddd77000000bbb7bbb0033373330cdef00dd0dd007fff40000333000a0aca0a0a0a080a0a00022222222222222200
0007700000000ddd66677000077666ddd0000077000000b77777b003777773000000dccdbbd0044407003030300a080c0a0a0ac08a0a00222222222222288820
0070070000000000dd6667777666dd00000000dd000000b33733b003117113000000dccdbbd000007f40003000088000cc0acc00088a00222222222288888820
000000000000000000ddd6666ddd0000000000dd00000033373330011171110000000dd0dd000000040000300080000000cc0000000802222222228888888882
000000000000000000000d66d0000000000000dd0000000333330000111110000000000000000000000000000000000011000000000002222222288888888882
00000000000000000000076670000000000000dd5550000005555000005550000700070007000000000000007770001122110000000002222222888888888882
00000000000000000077766667770000000000dd575500000577500005575500777077707770000000777007ffff001222210222200002222228888888888882
000000000000000077666dddd666770000000000577550055566555055767550070007000700000707fff47ffff4412222221222200002222228888888888882
0000000000000777666dd0000dd6667770000000576655057766775557565755000000000000f07f47ff447ffff4412888821888800002222288888888888882
000000007777766666d00000000d666667777700566665556666665576666675000000000000000407f4447fff44401288210888800002222288888888888882
00000000766666666d0000000000d66666666700566ddd55556655555d565d5500000000000000000044400f4444001122110000000000222288888888888820
000000007666666dd000000000000dd66666670056d5555005dd500055ddd5500000000000000000000000004440000011000000000000222888888888888820
000000000dddddd0000000000000000dddddd0005d55000005555000055d5500000000000000000000000000aaaa000000000000000000022888888888888200
7dddd000dd00000000000000000000000000000055500000000000000055500000000000770000000000000aaaaaa00000000000000000002888888888882000
7d17d0dd55dd00000000000000000000000000000000555000000000000000000070000770000000099900aa5555aa0000000000000000000228888888220000
7d17d0d5555d00000000000000000000000000000000575500000050000500000070007700000000959590aa5aa5aa0000000000000000000002222222000000
7d17dd55555570000000000000000000000000005555577550000565005750007777707000000000995990995995990000000000000000000000000000000000
7d17dd555555700000000000000000000000000056666666500005d6505675000070000000000000459540995555990000000000000000008888000008888800
7d17d0755557000000000000000000000000000055555555500005dd655667500070070000000000044400099999900000000000000000888888880088888880
7d17d0775577000000000000000000000000000056666666500005d15056d5000000000000000000000000009999000000000000000000888888880088888880
7d17d0007700000000000000000000000000000055dd555550000515005d50000000000000000000000000000000000000000000000008888888888082222280
7d17d00000000000000000000000000000000000055d50000000005000050000000000000000000008880000000bbb0000000000000008888228888022222220
7d17d000000000000000000000000000000000000055500000000000000000000000000000000008888888000bbbbbbb00000000000008822222288022222220
7676d000000000000000000000000000000000000000000000000000000000000000000000000008877788000b77b77b00000000000008222222228002222200
76d6d00000000000000000000000000000000000000555550000000000000000000000000000008877877880bbb777bbb0000000000000222222220000000000
7d57d00000000000000000000000000000000000055777775500000000000000000777700000008878887880bbbb7bbbb0000000000000222222220000000000
7d57d00000000000000000000000000000000000577ddddd7750000777770000077666677000008877277880bb37773bb0000000000000002222000000000000
7d57d0000000000000000000000000000000000057d000006d50007666667000766dddd66d000002277722000377377300000000000000000000000000000000
7d57d000000000000000000000000000000000057d00000007d50766ddd66d0076dddddd6d000002222222000333333300000000000000000000000000000000
7d57d000000000000000000000000000000000057d00000007d5076ddddd6d076dddddddd6d00000022200000003330000000000000000000000000000000000
7d57d000000000000000000000000000000000057d00000007d5076ddddd6d076dddddddd6d00000000000000000000000000000000000000000000000000000
7d57d000000000000000000000000000000000057d00000007d5076ddddd6d076dddddddd6d00000000000000000000000000000000000000000000000000000
7676d000000000000000000000000000000000057d00000007d50766ddd66d076dddddddd6d00000000000000000000000000000000000000000000000000000
0ddd000000000000000000000000000000000000576000007d5000d66666d00076dddddd6d000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000005dd77777dd50000ddddd0000766dddd66d000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000055ddddd55000000000000000dd6666dd0000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000555550000000000000000000dddd000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000009a00a0000aa0a00a00cc0000cc0000d700000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a00900a00a00a99a00c77c00c11c0d00d70090a00
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000909a0a00990009009ac7007cc1551c0700d7009a0a
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000a0a909009900a90090c7007cc1551c0700d70aa90a
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000900a00a00a00a99a00c77c00c11c0d00d7000009a
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a900a0000aa00a0a00cc0000cc0000d70000aaa0
0000000000000000000000000000000000000000000000000000000000000000000000000000000000700070000000000aaa000000c0c0c00009900000000000
000000000000000000000000000000000000000000000000000000000000000000000000000007700007000700000aa0a000a000c0000000c009a90a90000000
0000000000000000000000000000000000000000000000000000000000000000000000000000700700070007000aa00a00a00a000000000000009aa900000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000700d0077000a0000a0a0a0a0c000ccc000c000a9000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000d777d00000a000090090090000c777c00000a90a90000000
000000000000000000000000000000000000000000000000000000000000000000000000000007707d0d70000a000a00900090c00c70007c00c09009a900a000
0000000000000000000000000000000000000000000000000000000000000000000000000000700d70707d007a00a0aa099900000700c007000000009a90a0a0
d6d6d666666d6d6d00000000000000000000000000000000000000000000000000000000000000007d0d707709009099000090c00c70007c00c0000009a9a0a0
6d6d66666666d6d60000000000000000000000000000000000000000000000000000000000000000d777d000090009009000900000c777c000000000009a90a0
d6d6666dd6666d6d000000000000000000000000000000000000000000000000000000000000007700d00700009000990009000c000ccc000c000000aaa9a9a0
6d666dd66dd666d60000000000000000000000000000000000000000000000000000000000000700070007007090000000090000000000000000000000009a90
d666d666666d666d0000000000000000000000000000000000000000000000000000000000000700070000770009900009900000c0000000c00000000aaaa990
666d666666667666000000000000000000000000000000000000000000000000000000000000007000700000000009999000000000c0c0c00000000000000000
666d666666667666666666d0000000000000000000000000000000000000000000000000000000001111100000000001000000000000a0000000000000000000
66d66666666667666666dd70000000000000000000000000000000000000000000000000000000111ccc11100000001c1000000a00a0a0a00a000000d7700000
66d66666666667666666d7600000000000000000000000000000000000000000000000000000011ccc0ccc11000011ccc1100000a00aaa00a00000000d770000
666d666666667666666d7660000000000000000000000000000000000000000000000000000001cc00000cc10111ccc1ccc111000aa000aa0000d77000d77000
666d666666667666666d7660000000000000000000000000000000000000000000000000000011c0011100c111ccc1c1c1ccc10a0a00a00a0a000d7700d77700
d666d6666667666d666d766000000000000000000000000000000000000000000000000000001cc01ccc10cc101ccc111ccc1000a00a7a00a00000d7700d7770
6d666776677666d666d7666000000000000000000000000000000000000000000000000000001c001c1c100c101c1117111c10aaa0a707a0aaa0000d7700d777
d6d6666776666d6d6dd7666000000000000000000000000000000000000000000000000000001cc01ccc10cc101ccc111ccc100090097900900000d7700d7770
6d6d66666666d6d6d7766660000000000000000000000000000000000000000000000000000011c0011100c11001c1c1c1c100090900900909000d7700d77700
d6d6d666666d6d6d76666660000000000000000000000000000000000000000000000000000001cc00000cc10001ccc1ccc10000099000990000d77000d77000
0000000000000000000000000000000000000000000000000000000000000000000000000000011ccc0ccc1100001ccccc10000090099900900000000d770000
000000000000000000000000000000000000000000000000000000000000000000000000000000111ccc11100000011c110000090090909009000000d7700000
00000000000000000000000000000000000000000000000000000000000000000000000000000000111110000000000100000000000090000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000a000a0000d000d000000000000000a000000000011100000
0000000000000000000000000000000000000000000000000000000000000000000000000000000a00000a000d770d7700000000a0000a000000011000001100
0000077777777000000000000000000000000000000000000000000000000000000000000000000a00000a00000d000d000000000a00a0000a00100011100010
000776666666677000000000000000000000000000000000000000000000000000000000000000090aaa0900000d770d770000000a09990aa000101000001010
007666666666666d0000000000000000000000000000000000000000000000000000000000000000a000a0000d000d000d000000009aaa9000000000ccc00000
07666666dd666666d00000000000000000000000000000000000000000000000000000000000009a99a99a900d770d77000000aa09a000a90001010c111c0101
076666dd66dd6666d000000000000000000000000000000000000000000000000000000000000a0a0a0a0a0a000d000d07770000a9a0a0a9a001010c101c0101
76666d666666d6666d0000000000000000000000000000000000000000000000000000000000a00a00a00a00a00d77007000700009a000a90aa1010c111c0101
7666d666666667666d0000077000000000000000000000000000000000000000000000000000a000a090a000a0000d0707770700009aaa9000000000ccc00000
7666d666666667666d000776677000000000000000000000000000000000000000000000000000000aaa00000000000707070700aa09990a0000101000001010
766d6666666666766d007666666d0000000000000000000000000000000000000000000000000000090900000000000d0ddd0d0a0000a00a0000100011100010
766d6666666666766d0766666666d0000000000000000000000000000000000000000000000000aaa000aaa000000000d000d000000a0000a000011000001100
7666d666666667666d0766666666d00000000000000000000000000000000000000000000000000000000000000000000ddd0000000a00000000000011100000
7666d666666667666d76666666666d00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
76666d66666676666d76666666666d00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0766667766776666d00766666666d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0766666677666666d00766666666d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
007666666666666d00007666666d0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000dd66666666dd000000dd66dd00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000dddddddd0000000000dd0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d6d6d6666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666d6d6d
6d6d666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666d6d6
d6d6666dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd6666d6d
6d666dd666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666dd666d6
d666d6666666666666666666666666666666666dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd66d666d
666d666ddddd66666666666666666666666666d5555555555555555555555555555555555555555555555555555555555555555555555555555555555d667666
666d66d66666d666666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555767666
66d66d6666666766666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555576766
66d66d6666666766666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555576766
66d66d6666666766666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555576766
66d66d6666666766666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555576766
66d66d6666666766666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555576766
66d666d666667666666666666666666666666d555555555555555555555555555555555555555555555555555555555555555555555555555555555555766766
66d66667777766666666666666666666666666755555555555555555555555555555555555555555555555555555555555555555555555555555555557666766
66d66666666666666666666666666666666666677777777777777777777777777777777777777777777777777777777777777777777777777777777776666766
66d66667767766666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d666788daad6666666666666666666666666ddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd766
66d666788daad66666666666666666666666dd777777777777777777777777777777777777777777777777777777777777777777777777777777777777777766
66d6666dd6dd666666666666666666666666d7666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d6667ccdbbd6666666666666666666666d76666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d6667ccdbbd6666666666666666666666d76666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d6666dd6dd6666666666666666666666d766666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d666666666666666666666666666666dd766666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66ddddddddddddddddddddddddddddddd77666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d77777777777777777777777777777766666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66d66666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
66ddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd766
66d77777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777766
66d66666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666766
666d6666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666667666
666d6666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666667666
d666d66666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666667666d
6d6667766666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666677666d6
d6d66667777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777776666d6d
6d6d666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666d6d6
d6d6d6666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666666d6d6d
__sfx__
000100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0002000019045000001e0450000023045000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200001903500000160350000010035000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d10c00001173511735117351173511735117151171511715117151171511735117351173511735117351171511715117151171511715117351173511735117351173511715117151171511715117151173511735
200c002002542025021406202542005420050202532015021706201502015420350219062015321b0620154201502035321406201542005420050202532005021706200542045420050219062015321706202542
010c00000213500105091350010517005051351d00505135001050513503105031350513503105021350310502135001050913500105001050513500105051350010505135001050313505135001050213500105
a90c000003335073050f3350c305033351130503335113050f3350e305043351a3050f335173050f3350330504335033050f3350430504335033050433504305063350330504335043050f335053050f33505305
180c002008502085020352208502055020750208532085020a502055020b532045020c502275020d542225020e502225020e542225020e542235020f5421a5021155213552145521755219562005021756200502
090c002008506085061456608506085060750608506085061756605506085060450619566275061b56622506085062250614566225062350623506195061a5061756600506005060050619566005061756600506
__music__
01 41420c44
01 0a420c44
01 0a420c0d
01 0a0e0c0d
03 0a0b0f4d

