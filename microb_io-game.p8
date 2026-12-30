pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--microb.io
--by neo_kg
--main game cart

function _init()
  poke(0x5f2e,1) --needed to be able to use custom palettes
  poke(24372,1) --needed for fill patterns with transparency (?)
  cartdata("microb_io_dev") --cartdata id to store saved data

  frame_count = 0

  gene_data_src="a|3|0.05|4|0.03|5|2|8,8#b|4|0.05|1|0.03|7|2|8,8#c|2|0.05|3|0.03|10|2|8,8#d|1|0.05|2|0.03|15|2|8,8"
  gene_data=sssplit(gene_data_src,"#","|",",")
  -- 1: intangible
  -- 2: cloak
  -- 3: pressure
  -- 4: dash attack
  -- 5: spore burst
  -- 6: dash escape
  -- 7: propulsion
  -- 8: spikes
  -- 9: membrane lock
  mutation_data_src="intangible|true| |0|0|20|10|89|46|86|40|1,5|30|31|4#cloak|true| |0|0|20|10|102|46|104|40|1,5|30|31|4#pressure|true| |0|0|20|10|115|72|110|40|10,9|30|31|4#dash attack|true| |0|0|5|0|115|46|122|40|8,2|30|31|2#spore burst|true| |0|0|10|0|102|59|98|40|8,2|30|31|3#dash escape|true| |0|0|15|0|115|59|116|40|13,1|30|31|1#propulsion|true| |-1|2|20|7|115|59|116|40|13,1|30|31|4#spikes|true| |-1|2|20|7|115|59|116|40|13,1|30|31|4#membrane lock|true| |-1|2|20|7|115|59|116|40|13,1|30|31|4#enhanced metabolism|false| |0|0|0|0|102|59|98|40|8,2#cytotoxic membrane|false| |0|0|0|0|115|59|116|40|12,1"
  mutation_data=sssplit(mutation_data_src,"#","|",",")

  matter_sprites=ssplit("69,11,1,0|71,10,3,1|74,9,5,2|68,14,7,3","|",",")
  org_color_tables=ssplit("14,8,2,5/12,13,1,5/10,9,4,2/11,3,1,5","/",",")
  size_sprites=ssplit("8,8,0,10,2,4,2|10,0,8,3,11,4,3|12,0,18,4,22,4,4|14,0,30,4,34,6,4|16,0,44,5,49,6,5|18,0,60,6,66,10,6|20,18,46,24,52,10,6|22,16,0,23,7,10,7|24,14,22,21,29,12,7","|",",")
  ai_dist={{0,0},{1,2},{2,5},{3,3}} --distribution of ai types, change later
  ai_mut_dist=ssplit("0,6|1,1|2,1|3,1|4,2|5,1|6,2|7,1|8,1|9,1","|",",") --distribution of possible mutations for ai orgs, {mutation index, weight}, 0 = no mutation
  ai_ability_range=split("35,70,35,55,22,45,70,30,30") --distance from player to try ability, indexed by mutation index
  ai_ability_side=split("-1,0,-1,1,0,-1,0,1,0") --when to try ability, indexed by mutation index, 1: when chasing, -1: when fleeing, 0: either

  custom_pal={[0]=0,1,2,3,4,-15,6,7,8,9,10,11,12,13,14,15}
  reset_pal()

  game_level=1 --tracks difficulty of the game and availability of resources

  max_orgs=30 --max qty of organisms
  org_spawn_t=0.5 --timer to spawn new organisms
  max_matter=50 --max qty of org. matter
  mat_spawn_t=0.5 --timer to spawn new org. matter
  max_pickups=2 --max qty of pickups
  pickup_spawn_t=10 --timer to spawn new pickups

  --dimensions of the game map
  up_crnr=33
  lo_crnr=350

  dmg_f_cdwn=5
  dmg_cdwn=45
  deaggro_cdwn=750 --neutral orgs calm down after 25 seconds without combat
  bnc_cdwn=15
  fade_i=0

  org_fric=0.85

  --player data at game start
  plyr={
    score_lo=0,score_hi=0, --lower and higher parts of score (maybe deprecate later!)
    c_matter=0,
    t_matter=0,
    c_nucleos=0,
    t_nucleos=0,
    level=1,
    genes={},
    c_stats={},
    n_stats={},
    --stat_mods={}, --stat modifiers calculated from genes and mutations
    mutations={},
    pas_muts={}, --passive mutations
    act_muts={}, --active mutations
    emutation=1, --currently equipped mutation
  }
  n_act_muts=0
  n_pas_muts=0
  ability_functions={
    dash_escape, --[1]
    dash_attack, --[2]
    burst, --[3]
    toggle_state --[4]
  }

 --camera position
 --cam_x=120
 --cam_y=-600
 cam_x=129
 cam_y=-300

 --matter goals
 matter_goal=50
 lvlup_goal=100
 prev_lgoal,lmeter_cur=0,0,0
 prev_mgoal,mmeter_cur=0,0,0
 heal_p_goal=0.25 --in percentage

 evolve_ready = false
 evolve_time = 0
 -- time_t_evolve = 65
 time_t_evolve = 5

 level_orgs={}
 level_matter={}
 level_pickups={}

 bg_objects={}
 hud_top=-37
 hud_btm=700
 hud_lft=-70
 hud_rgt=60
 evo_hud_top=-37
 used_mut_textc=45
 used_mut_text=""
 x_pressed=false
 o_pressed=false

 level_fx_trail={} --dedicated table for trail particles (for culling)
 level_fx_btm={} --effects that go under the orgs
 level_fx_top={} --effects that go over the orgs
 hud_fx={} --effects that go over the hud

	game_init()
end

function load_game()
 
 plyr.level=dget(3) --player level
 game_level=dget(4) --game level
 plyr.score_lo=dget(5) --lower digits of score
 plyr.score_hi=dget(6) --higher digits of score
end

function save_game()
  --if (dget(0)==0) dset(0,1)
  if (dget(1)==0) dset(1,1) --has saved game
  dset(2,1) --game state: game
  dset(3,plyr.level) --player level
  dset(4,game_level) --game level
  dset(5,plyr.score_lo) --lower digits of score
  dset(6,plyr.score_hi) --higher digits of score

  for i=12,27 do --genes
    dset(i,plyr.genes[i-11])
  end
  -- for i=28,36 do --mutations
  --  dset(i,plyr)
  -- end
end
-->8
--game state

function game_init()
	_update=game_update
	_draw=game_draw
	
 --background objects
  for i=1,120 do
    add(bg_objects,{
      x=rndb(up_crnr-lo_crnr,lo_crnr*2),
      y=rndb(up_crnr-lo_crnr,lo_crnr*2),
      c=i>60 and 1 or 5,
      sz=rndb_f(2,i>60 and 20 or 30)
    })
  end

  create_playerorg()
  n_act_muts=#plyr.act_muts --num of equipped active mutations
  n_pas_muts=#plyr.pas_muts --num of equipped passive mutations

  sfx(17) --placeholder level music
  level_tune = true

  menuitem(1,"level tune: on", --option to toggle background level tune
    function()
      level_tune = not level_tune
      if (level_tune) then sfx(17) else sfx(17,-2) end
      menuitem(nil,"level tune: "..(level_tune and "on" or "off"))
      return true
    end
  )
end

function game_update()
  frame_count+=1
	
	--spawns ai organisms on the map
	if (time()%org_spawn_t==0 and
	#level_orgs<max_orgs) then
		create_aiorg()
	end
	
	--spawns organic matter on the map
	if (time()%mat_spawn_t==0 and
	#level_matter<max_matter) then
		create_matter()
	end

 --spawns pickups on the map
 if (time()%pickup_spawn_t==0 and
 #level_pickups<max_pickups) then
  local ptype
  if (rchance(0.2)) then ptype=2 else ptype=1 end 
  create_pickup(ptype)
 end

  update_orgs()
  upd_fx(level_fx_trail)
  upd_fx(level_fx_btm)
  upd_fx(level_fx_top)
  upd_fx(hud_fx)

  hud_top=mid(hud_top+1,-37,0)
  hud_btm=mid(hud_btm-1,0,70)
  hud_lft=mid(hud_lft+1,-70,0)
  hud_rgt=mid(hud_rgt-1,0,60)
  used_mut_textc=mid(used_mut_textc+1,0,45)

 if (evolve_ready) then
  evo_hud_top = mid(0,evo_hud_top+0.7,-37)
  if (time()%1==0) then
   evolve_time = mid(0,evolve_time-1,time_t_evolve)
   if (evolve_time<=0) evolve()
  end
 end

 if (porg.dead) death_update()
end

function game_draw()
	cls()
 camera()
 game_background()

 update_camera_n()

 fillp(0xd7eb.8)
 rect(up_crnr,up_crnr,lo_crnr,lo_crnr,10)
 fillp()

 draw_matter()
 draw_pickups()
 draw_fx(level_fx_trail)
 draw_fx(level_fx_btm)
 draw_orgs()
 draw_fx(level_fx_top)

 camera()

 if (not porg.dead) draw_hud()
 draw_fx(hud_fx)

 --print(#level_fx_trail,20,20,8)
 --print("orgs: "..#level_orgs,2,30,8)
 --print("matter: "..#level_matter,2,36,8)
 --print(stat(1),2,42,8)

 --if (evolve_ready and evolve_time<=0) evolve_draw()
 --evolve_draw()

 if (porg.dead) death_draw()
end

-->8
--game over/death state

function death_init()
 time_death=0
 time_last=time()
 --_update=death_update()
 --_draw=death_draw()
end

function death_update()
 if ((time()-time_last)>1) then
  time_death+=1
  time_last=time()
 end
 if (time_death>=5 and btn(❎)) then
  _init()
 end
end

function death_draw()
 fillp(▒)
 rectfill(0,0,127,127,5)
 if (time_death>=3) then
  print_outl("game over",8,5,true,46,61)
 end
 if (time_death>=5) then
  print_outl("press",7,5,true,28,80)
  print_outl("❎",10,5,true,52,80)
  print_outl("to restart",7,5,true,64,80)
 end 
end

-->8
--evolve transition state

--called when player survived untill evolution timer
--ran out, saves the game, starts the transition
function evolve()
 sfx(-1) --stop sounds on all channels
 sfx(33) --play evolution music
 save_game()
 _update = evolve_update
 _draw = evolve_draw
 evolve_time = 90
end

function evolve_update()
 --draw evolution transition
 evolve_time-=1
 if (evolve_time<=0) then load("microb_io-evolution") end
 --if (time())
 --load evolution cart
end

flipflop = false
function evolve_draw()
 game_draw()
 --draw evolution transition

 fade_i=mid(0,fade_i+1,16)
 fade(fade_i)
end

-->8
--organism functions

--base org data and creation
function make_org(x,y,l,player)
	local norg = {
		x=x,y=y,dx=0,dy=0,nx=x,ny=y, --position
    cx=0,cy=0,r=0,
		level=l or 1, --organism level
		matter=0,
		player=player,
		dead=false,
		dmg_cdwn=dmg_cdwn,
    dmg_f_cdwn=dmg_f_cdwn,
    flash_f_cdwn=dmg_f_cdwn,
		bnc_cdwn=15,
    colided=false,colided_org={}, --stores colisions with other orgs
    gfx={ --stores data for visuals and effects
			col=1, --[1]:red, [2]:blue, [3]:yellow, [4]:green
			c_table={14,8,2,5}, --default color table is red
			sz_nms={} --contains coords of sprites from size level
    },
    trail_ff=false,
    ai={}, --stores data needed for org ai and behavior
    states={
      intangible,
      cloak,
      pressure,
      propulsion,
      spikes,
      membrane_lock
    }
	}
	
	return norg
end

--ai org setup
function create_aiorg()
  local norg
  
  repeat
    local spawnx=rndb_f(up_crnr+1,lo_crnr-7)
    local spawny=rndb_f(up_crnr+1,lo_crnr-7)
    norg=make_org(spawnx,spawny,1,false)
    norg.ai.ai_type=get_weighted_val(ai_dist)

    if (norg.ai.ai_type==1) then
     --passive ai
     set_ai_params(norg,1,false,rchance(.7),2,rndb_f(1,7))
    elseif (norg.ai.ai_type==3) then
     --agressive ai
     set_ai_params(norg,3,true,rchance(.3),3,rndb_f(1,7))
    elseif (norg.ai.ai_type==2) then
     --neutral ai
     set_ai_params(norg,2,false,rchance(0.5),4,rndb_f(1,9))
    end

    set_org_anim_sprites(norg)
    norg.r=get_org_radius(norg)
    norg.cx,norg.cy=get_org_center(norg)
  until not is_inscreen(norg) --only spawns new org when outside camera view

  local mut_index = get_weighted_val(ai_mut_dist)
  if (mut_index>0) norg.ai.mutation = build_mutation(mut_index)

  norg.matter=norg.level*rndb_f(3,5)
	set_org_stats(norg)
  norg.health=norg.stats.max_health

	add(level_orgs,norg)
end

--player org setup
function create_playerorg()
	porg = make_org(188,188,1,true)
  set_ai_params(porg,0,false,false,1,1)
  set_org_stats(porg)
  set_org_anim_sprites(porg)
  porg.health=porg.stats.max_health

  for i=1,9 do
    add(plyr.act_muts,build_mutation(i))
  end

  for i=10,11 do
    add(plyr.pas_muts,build_mutation(i))
  end

	add(level_orgs,porg)
end

function update_orgs()

  plan_org_moves() --sets desired new position for all orgs
  check_all_org_colis() --calculates all org-org collisions
  apply_org_moves() --solves org collisions and apply final movement

  local org_number = 0
  for uorg in all(level_orgs) do
    org_number+=1

    if (not uorg.dead) then
      uorg.bnc_cdwn = min(bnc_cdwn,uorg.bnc_cdwn+1)
      uorg.dmg_cdwn = min(dmg_cdwn,uorg.dmg_cdwn+1)
      if uorg.ai.aggro_cdwn then --neutral->agressive cooldown
        uorg.ai.aggro_cdwn-=1
        if uorg.ai.aggro_cdwn<=0 then --after cooldown, neutral org retaliates
          uorg.ai.chaser=true
          uorg.ai.aggro_cdwn=nil
          uorg.ai.deaggro_cdwn=deaggro_cdwn
        end
      elseif uorg.ai.ai_type==2 and uorg.ai.chaser and uorg.ai.deaggro_cdwn then
        uorg.ai.deaggro_cdwn-=1
        if uorg.ai.deaggro_cdwn<=0 then
          uorg.ai.chaser=false
          uorg.ai.deaggro_cdwn=nil
        end
      end
      uorg.dmg_f_cdwn = min(dmg_f_cdwn,uorg.dmg_f_cdwn+1)
      if (uorg.ai.mutation) tick_mutation(uorg,uorg.ai.mutation) --tick ai mutation cooldowns
      upd_anim(uorg.anim)
      uorg.cx,uorg.cy = get_org_center(uorg)
      uorg.r = get_org_radius(uorg)

      --collision with matter
      --ai orgs only look for matter every 6 frames, player org checks every frame
      if (uorg.player or (frame_count+org_number)%6==0) then
        for matter in all(level_matter) do
          if (check_coli_mat(uorg,matter)) eat_matter(uorg,matter)
        end
      end

      if (uorg.states.pressure) hit_sphere(uorg,uorg.cx,uorg.cy,30,0,true,false,400,false)

      if (uorg.player) then
        set_org_stats(uorg) --rebuilt every frame to reset temporary multipliers


        porg.flash_f_cdwn = min(dmg_f_cdwn,porg.flash_f_cdwn+1)
       
        --collision with level mut_index
        for cpickup in all(level_pickups) do
          if (check_coli_pickup(cpickup)) get_pickup(cpickup)
        end

        if (n_act_muts>0) e_act_mut=plyr.act_muts[n_act_muts] --currently equipped active mutation
        
        for amutation in all(plyr.act_muts) do
          tick_mutation(porg,amutation)
        end

        apply_state_stats(uorg)
      end
    end
  end
end

--sets the desired new positions for all orgs
function plan_org_moves()
 for morg in all(level_orgs) do
  local stats = morg.stats
  local inc = stats.max_speed*stats.acc

  --apply friction
  morg.dx*=org_fric
  morg.dy*=org_fric

  if (morg.player) then --player movement
   move_input()
   action_input() --action buttons

  else --ai movement
   --if should move with intent or randomly
   local active = 
    (morg.ai.chaser and morg.level>=porg.level)
    or
    (morg.ai.runner and porg.level>morg.level)

   if active and sees_porg(morg) and rchance(0.75) then
    -- local dire=(flee(morg)) and -1 or 1
    -- local at=atan2(porg.y-morg.y,porg.x-morg.x)

    -- at+=rnd(0.15)-0.075 --random variation to movement

    -- morg.dx+=sin(at)*stats.acc*dire
    -- morg.dy+=cos(at)*stats.acc*dire

    -- if (morg.ai.dasher and rchance(0.05)) dash_attack(morg)

    local fleeing = flee(morg)
    local heading = atan2(porg.y-morg.y,porg.x-morg.x)+(fleeing and 0.5 or 0) --direction of movement rotates instead of immediatly switching

    heading+=rnd(0.15)-0.075 --random variation to movement

    morg.dx+=sin(heading)*stats.acc
    morg.dy+=cos(heading)*stats.acc

    ai_try_ability(morg,fleeing,heading) --atempts dashes

   else
    morg.dx+=rndb(-stats.acc,stats.acc)
    morg.dy+=rndb(-stats.acc,stats.acc)
   end
  end

  --constrain movement speed
  morg.dx=mid(-stats.max_speed,morg.dx,stats.max_speed)
  morg.dy=mid(-stats.max_speed,morg.dy,stats.max_speed)

  upd_dxdy(morg)
 end
end

--solve collisions for all orgs and apply movement
function apply_org_moves()
 for org_a in all(level_orgs) do
  if (org_a.colided) then

   local corg_b = org_a.colided_org
   --player-side collision handling
   if (org_a.player) then 
    if rchance(0.8) then
     if rchance(0.5) then porg.dx=0 else porg.dy=0 end
    end
    if (abs(porg.dx)>=0.1 or abs(porg.dy)>=0.1) then
      hit_org(porg,corg_b)
      --if colided with orgs while cloaked, disable cloak
      for amutation in all(plyr.act_muts) do
        if (amutation.name == "cloak" and porg.states.cloak) then
          toggle_state(porg,amutation,false,amutation.sfx1,amutation.sfx2)
          amutation.c_cooldown = 0
        end
      end
    end
   
   --ai-side collision handling
   else 
    if rchance(0.3) then --try to reverse direction if colided
     if rchance(0.5) then
      org_a.dx=-org_a.dx
      upd_dxdy(org_a)
      if (check_coli_orgs(org_a,corg_b)) dn_flipreset(org_a)
     else
      org_a.dy=-org_a.dy
      upd_dxdy(org_a)
      if (check_coli_orgs(org_a,corg_b)) dn_flipreset(org_a)
     end
    else
     --org.dx,org.dy=0,0
     org_a.dx*=-1
     org_a.dy*=-1
     upd_dxdy(org_a)
    end
    if (corg_b.player and org_a.ai.chaser and sees_porg(org_a)) then hit_org(org_a,corg_b) else bump(org_a) end
   end
  end

  normalize_move(org_a)
  org_a.x+=org_a.dx
  org_a.y+=org_a.dy
  fix_move_bounds(org_a)
  org_a.trail_ff = not org_a.trail_ff
  if (is_inscreen(org_a) and org_a.trail_ff and not is_hidden(org_a)) spawn_trail(org_a) --spawns movement trail particles
 end

 upd_bg_objects() --updates background objects positions
end

--consumes player movement input
function move_input()
 local stats=porg.stats
 local inc=stats.acc
 --local inc=stats.max_speed*stats.acc
 if (time()>2) then
  if (btn(⬅️)) porg.dx-=inc
  if (btn(➡️)) porg.dx+=inc
  if (btn(⬆️)) porg.dy-=inc
  if (btn(⬇️)) porg.dy+=inc
 end
end

--consumes player action input
function action_input()
 if(time()>2) then
  if (btnp(❎)) then
   --level_up()
   x_pressed=true
   cycle_ability()
  else
   x_pressed=false
  end
  if (btnp(🅾️)) then
   o_pressed=true
   use_ability()
  else
   o_pressed=false
  end
 end
end

function flee(org)
 return (org.ai.runner and (porg.level>org.level or low_health(org)))
end

function low_health(org)
 return ((org.health/org.stats.max_health)<=0.3)
end

--checks if porg is within awareness radius
function sees_porg(org)
 return (cir_cir_colis(org.cx,org.cy,org.ai.aware_r,porg.cx,porg.cy,porg.cy-porg.y,74) and (not porg.dead) and (not porg.states.cloak))
end

--check collision between first org and second org, in the direction first org wants do go (chage later!)
function check_coli_orgs(org,oorg)
 if (oorg==org) return false
 if (org.states.intangible or oorg.states.intangible) return false
 return ((cir_cir_colis(org.nx+org.r,org.ny+org.r,org.r,oorg.nx+oorg.r,oorg.ny+oorg.r,oorg.r,30)) and oorg!=org)
end

--checks collision between every possible pair of orgs
function check_all_org_colis()
 
  --set all orgs colided as false before checking
  for org in all(level_orgs) do
    org.colided=false
    org.n_colis=0 -- how many orgs this org is touching this frame
  end

  --check all possible org pairs for collisions
  --if a collision happens, register it in both orgs
  for i=1,#level_orgs do
    for j=i+1,#level_orgs do
      local org_a,org_b=level_orgs[i],level_orgs[j]
      if check_coli_orgs(org_a,org_b) then
        register_coli(org_a,org_b)
        register_coli(org_b,org_a)
      end
    end
  end
end

--remembers that org touched oorg, if org colided with multiple oorgs, randomly chose 1 oorg to keep for colision resolving
function register_coli(org,oorg)
  org.colided=true
  org.n_colis+=1
  if (rnd(org.n_colis)<1) org.colided_org=oorg
end

--check collision between org and matter
function check_coli_mat(org,matter)
 if (org.states.intangible) return false
 if (not cir_cir_colis(org.x+org.r,org.y+org.r,flr((org.gfx.sz_nms[1]+1)/2),matter.x,matter.y,matter.size,20)) return false
 
 --edible matter sizes: org 1 -> 2, org 2-3 -> 3, org 4+ -> 4
 local max_matter_size=2
 if (org.sz_lvl>=2) max_matter_size=3
 if (org.sz_lvl>=4) max_matter_size=4
 if (matter.size>max_matter_size) then --if matter too big for org
  if (org.bnc_cdwn>=bnc_cdwn and is_inscreen(org) and org.player) then spawn_txt_fx(matter.x-11,matter.y-7,"⁶-bᶜ2TOO BIG!") end
  if (org.player) bump(org,34) --refusal buzz
  return false
 end
return true
end

--check collision between player org and pickup
function check_coli_pickup(pickup)
 if (porg.states.intangible) then
  return false
 else
  return (rect_circ_colis(pickup.x,pickup.y,7,7,porg.cx,porg.cy,porg.r,20))
 end
end

--consume matter upon collision
function eat_matter(org,matter)
	org.matter+=matter.qty
	if (org.player) then
		sfx(8) --player eat
  plyr.c_matter+=matter.qty
  plyr.t_matter+=matter.qty
  plyr.score_lo+=matter.qty
  upd_lvlup_goal()
	else
		sfx(10) --ai eat sfx
	end
 explosion(level_fx_btm,matter.x,matter.y,1,false,0,{15},3,15)
	del(level_matter,matter)
end

--update matter goals when goal is reached
function upd_lvlup_goal()
 mmeter_cur=plyr.c_matter-prev_mgoal
 lmeter_cur=plyr.score_lo-prev_lgoal
 if (mmeter_cur>=matter_goal) then
  prev_mgoal+=matter_goal
  mmeter_cur=plyr.c_matter-prev_mgoal
  plyr.c_nucleos+=1
  plyr.t_nucleos+=1
  plyr.score_lo+=flr(matter_goal/2)
  regen_org(porg,heal_p_goal)
 end
 if (lmeter_cur>=lvlup_goal) level_up()
end

function level_up()
 prev_lgoal+=lvlup_goal
 lmeter_cur=plyr.score_lo-prev_lgoal
 plyr.level+=1
 porg.level+=1
 
 porg.flash_f_cdwn=0
 explosion(level_fx_top,porg.cx,porg.cy,porg.r-3,false,1,{10,11,8,12},8,20)
 spawn_txt_fx(porg.cx-20,porg.cy-15,"ᶜ3★level up!★⁶gᶜb⁶y3★level up!★⁶gᶜ7⁶y1★level up!★")

 if (not evolve_ready) then
  if (porg.level%10==0) then --every ten levels
   evolve_ready = true
   evolve_time = time_t_evolve
  elseif (porg.level%9==0) then
   porg.sz_lvl=9
   porg.x-=1
   porg.y-=1
  else
   porg.sz_lvl=porg.level%9
   porg.x-=1
   porg.y-=1
  end
 end

 sfx(32) --level up

 set_org_anim_sprites(porg)
 set_org_stats(porg)
end

function set_ai_params(org,ai_type,chaser,runner,col,level)
 org.ai.ai_type=ai_type
 org.ai.chaser=chaser
 org.ai.runner=runner
 org.gfx.col=col
 org.gfx.c_table=org_color_tables[col]
 org.level=level
 org.sz_lvl=level --change this later!
 org.ai.aware_r=map_range(level,1,9,35,74,true) --this stat scales with size
end

--enhance later
--call every time org stats need to be recalculated
--leveling up, getting new genes or mutations
function set_org_stats(org)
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
  upd_stats[1]=flr(10+(org.level*0.75)) --max health
  upd_stats[2]=flr(1.7+org.level/3) --attack
  upd_stats[3]=flr(0.8+org.level/3) --defense
  upd_stats[4]=min(6,1+(org.level/10)*0.5) --max speed
  upd_stats[5]=(org.level/5)*0.2 --regeneration
 
  if (org.player) then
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
  end

  stats.max_health=upd_stats[1]
  stats.atk=upd_stats[2]
  stats.def=upd_stats[3]
  stats.max_speed=upd_stats[4]
  stats.reg=upd_stats[5]
  stats.acc=0.3
  org.stats=stats
  --plyr.c_stats = stats
  --plyr.n_stats = stats
  --plyr.stat_mods=stat_mods
end

--org: org that is hitting
--oorg: org that is being hit
--bypass: ignore defense and apply damage directly
--dmg: ammount of damage to apply
function hit_org(org,oorg,bypass,dmg)
 local stats,ostats=org.stats,oorg.stats
 local ldmg = dmg or stats.atk-ostats.def+0.3
 local lbypass = bypass or false

	if (oorg.dmg_cdwn>=dmg_cdwn) then
  if (stats.atk>=ostats.def or lbypass) then
   oorg.health-=ldmg
   oorg.dmg_cdwn=0
   oorg.dmg_f_cdwn=0
   sfx(11) --damage
   if (ldmg>0 and oorg.player and org.ai.ai_type==2 and org.ai.chaser) then
    org.ai.deaggro_cdwn=deaggro_cdwn --dealing damage keeps neutrals in combat
   end
   if (oorg.health<=0) org_death(oorg)
  else
   bump(org)
  end
  --provocation
  if (org.player and not oorg.player and (oorg.ai.ai_type==2 or oorg.ai.ai_type==3) and sees_porg(org)) then
   if (oorg.ai.ai_type==2) oorg.ai.deaggro_cdwn=deaggro_cdwn
   if oorg.ai.ai_type==2 and not oorg.ai.chaser then
    --delay first retaliation; further hits do not restart the timer
    oorg.ai.aggro_cdwn=oorg.ai.aggro_cdwn or 15
   else
    oorg.ai.chaser=true
   end
  end
  else
		bump(org)
	end
end

--regenerate health
function regen_org(org,percent)
 org.health=mid(0,org.health*(1+percent),org.stats.max_health)
end

--death of org
function org_death(org)
 
 if (org.player) then
 	death_init()
 	sfx(24) --player death
  sfx(17,-2) --stops ambient tune
 else
 	sfx(16) --ai org death
	end
	
	org.dead=true
 local orgcx,orgcy=get_org_center(org)
	
	--spawns org. matter on the place of death
	for i=1,org.level do
		local nmatter=make_matter(
			rndb_f(org.x,org.x+org.gfx.sz_nms[1]),rndb_f(org.y,org.y+org.gfx.sz_nms[1]),
			rndb_f(1,3)
		)
		nmatter.qty=flr(org.matter/org.level)
		add(level_matter,nmatter)
	end

 explosion(level_fx_btm,orgcx,orgcy,org.sz_lvl,false,1,org.gfx.c_table,5)
 add_sprfx(level_fx_top,orgcx-2,org.y-3,read_args("30,0,-.1,0,10,12,6,6,5"))

	del(level_orgs,org)
end

--drawing orgs
function draw_orgs()
	for org in all(level_orgs) do
		if ((not org.dead) and is_inscreen(org) and not is_hidden(org)) then
      --recolor sprites
      set_org_pal(org)

      local stats=org.stats
      local orgw=org.anim.sw
      local orgh=org.anim.sh

      --flash red when damaged, flash white when leveling up
      --set outline and damage color
      if (org.dmg_f_cdwn<dmg_f_cdwn) then
        --zero palette to damage color
        -- for c=1,15 do pal(c,8) end
        memset(0x5f01,8,15)
      elseif (org.flash_f_cdwn<dmg_f_cdwn) then
        --zero palette to flash color
        -- for c=1,15 do pal(c,7) end
        memset(0x5f01,7,15)
      else
        outl_spr(org.anim.sx,org.anim.sy,orgw,orgh,5,org.x,org.y,org.anim.flpd)
        set_org_pal(org)
      end

      --flipabble body sprite
      sspr(org.anim.sx,org.anim.sy,orgw,orgh,org.x,org.y,org.anim.sw,org.anim.sh,org.anim.flpd)
      --center core sprite
      sspr(org.gfx.sz_nms[4],org.gfx.sz_nms[5],org.gfx.sz_nms[6],org.gfx.sz_nms[6],org.x+org.gfx.sz_nms[7],org.y+org.gfx.sz_nms[7])

      --org ability states
      if (org.states.cloak) then --cloak effect
        ovalfill(org.x,org.y,org.x+orgw-1,org.y+orgh-1,1)
        fillp(▒)
        oval(org.x,org.y,org.x+orgw-1,org.y+orgh-1,org.gfx.c_table[1])
      elseif (org.states.intangible) then --intangible effect
        fillp(▒)
        ovalfill(org.x,org.y,org.x+orgw-1,org.y+orgh-1,5)
      end
      if (org.states.pressure) then --pressure effect
        fillp(0xc804+0b.1)
        --does not scale with size! fix later!
        for i=1,3 do
          local o=25+(5*(i-1))
          oval(org.cx-o,org.cy-o,org.cx+o,org.cy+o,org.gfx.c_table[1])
        end
      end
      fillp()

      if (not org.player) then
        --health bar on ai orgs
        if (org.dmg_cdwn<dmg_cdwn) then
          reset_pal()
          local bc
          if ((org.health/stats.max_health)<=0.2) then --low health,red
            bc=8
          elseif ((org.health/stats.max_health)<=0.5) then --mid health,yellow
            bc=10
          else --high health, green
            bc=11
          end
          local bx=(org.x+(org.r))-6
          local by=(org.y-2)
          local pc=map_range(org.health,0,stats.max_health,0,12,true)
          rectfill(bx,by,bx+12,by,0)
          rectfill(bx,by,bx+pc,by,bc)
        end
      end
    end
    reset_pal()
	end
end

--when collision occurs but nothing can happen
function bump(org,sound)
	if (org.bnc_cdwn>=bnc_cdwn and is_inscreen(org)) then
		sfx(sound or 12) --bumping sound, or a specific collision sound
		org.bnc_cdwn=0
	end
end

-->8
--gene and mutation functions

function make_gene(index,name,stat_increased,num_increase,stat_decreased,num_decrease,cost,c_table)
 ngene = {
 	index=index,
  name=name,
  stat_increased=stat_increased,
  num_increase=num_increase,
  stat_decreased=stat_decreased,
  num_decrease=num_decrease,
  cost=cost,
  c_table=c_table 
 }
 return ngene
end

function build_mutation(mut_index)
	return make_mutation(mut_index,unpack(mutation_data[mut_index]))
end

function make_mutation(index,name,active,genes,stat_bonus,stat_bonus_v,cooldown,duration,lsx,lsy,ssx,ssy,c_table,sfx1,sfx2,func)
 nmutation = {
 	index=index,
  name=name,
  active=active, --boolean, if false, is passive
  genes=genes, --genes required to equip
  stat_bonus=stat_bonus, --stat increased if passive
  stat_bonus_v=stat_bonus_v, --value of stat increase if passive (in %)
  c_cooldown=cooldown,cooldown=cooldown,
  duration=duration,
  lsx=lsx,lsy=lsy,ssx=ssx,ssy=ssy, --sprite coordinates, both big and small sprites
  c_table=c_table, --color table
  sfx1=sfx1,sfx2=sfx2, --sfx
  func=func --function
 }
 return nmutation
end

--reads the equiped mutations -passive and active- and assigns them
function equip_mutations()
end

--cycles the selected ability
function cycle_ability()
 if (n_act_muts>0) then --is there at least 1 active mutatiomn equipped
  -- local rsg_mutations={}
  -- for i=1,n_act_muts do
  --  local ni=i+1
  --  if (ni>#plyr.act_muts) ni=1
  --  rsg_mutations[ni]=plyr.act_muts[i]
  -- end
  -- plyr.act_muts=rsg_mutations

  --cycles active abilities
  --takes the last mutation out and puts it first, same order as before
  add(plyr.act_muts,deli(plyr.act_muts),1)

  if (n_act_muts>1) sfx(29) else sfx(28)
  used_mut_textc=0
  used_mut_text=plyr.act_muts[n_act_muts].name
 else
  sfx(28) --invalid action
 end
end

--uses a mutation on a org, if cooldown not pending. works on player and ai
--returns true if used, false if recharging
function activate_mutation(org,mutation)
  if (mutation.c_cooldown<mutation.cooldown) return false --cooldown not finished
  ability_functions[mutation.func](org,mutation,true,mutation.sfx1,mutation.sfx2) --calls mutation's function
  mutation.c_cooldown = 0 --resets cooldown counter
  return true
end

--updates an org's mutation's individual cooldown, toggle off when duration is over
function tick_mutation(org,mutation)
  if (frame_count%30!=0 or mutation.c_cooldown>=mutation.cooldown) return --only ticks every second and not if cooldown is finished
  mutation.c_cooldown+=1
  if (mutation.duration!=nil and mutation.c_cooldown==mutation.duration) then
    toggle_state(org,mutation,false,mutation.sfx1,mutation.sfx2)
  end
end

--decides when ai org uses mutation, called only when moving with intent (chasing or fleeing)
function ai_try_ability(org,fleeing,heading)
  local mutation = org.ai.mutation
  if (not mutation or mutation.c_cooldown<mutation.cooldown) return --no active mutation or recharging or state is activated
  
  local index = mutation.index
  local side = ai_ability_side[index] --take current movement intent as context
  if ((side==1 and fleeing) or (side==-1 and not fleeing)) return

  if (not cir_cir_colis(org.cx,org.cy,ai_ability_range[index],porg.cx,porg.cy,porg.r,100)) return --porg must be in range
  if (not rchance(0.1)) return --only every 1/3 of a second

  --full speed when dashing, to perfectly match direction to target
  if (mutation.func<3) then
    org.dx = sin(heading)*org.stats.max_speed
    org.dy = cos(heading)*org.stats.max_speed
  end
  activate_mutation(org,mutation) --tries mutation
end

--activates the selected ability
function use_ability() 
 if (n_act_muts>0 and not activate_mutation(porg,e_act_mut)) sfx(28) --invalid action, still recharging
end

function dash_attack(org)
  local dash_endx,dash_endy,ndx,ndy = get_dash_end(org,60)
  dash_trail(org,ndx,ndy,60)
  org.x=dash_endx
  org.y=dash_endy

  --scale these with genes and mutations later
  local cr=15
  local cdmg=8
  --create a circle to collide with other orgs
  local cx,cy = get_org_center(org)

  for i=1,4 do
    local hx=cx+(((org.cx-cx)/4)*i)+(4-i)
    local hy=cy+(((org.cy-cy)/4)*i)+(4-i)
    local hr=2+(3*(i-1))
    hit_sphere(org,hx,hy,hr,cdmg,true,true,150,true)
  end

  --hit_sphere(org,cx,cy,cr,cdmg,true,true,150,true)
  sfx_inscreen(org,14) --dash attack sfx
end

function dash_escape(org)
 local dash_endx,dash_endy,ndx,ndy = get_dash_end(org,80)
 dash_trail(org,ndx,ndy,80)
 org.x=dash_endx
 org.y=dash_endy
 sfx_inscreen(org,14) --dash escape sfx
end

function burst(org)
  --bigger explosion here!
  explosion(level_fx_top,org.cx,org.cy,org.r+1,false,1,org.gfx.c_table,8,15)
  explosion(level_fx_top,org.cx,org.cy,org.r-1,false,0,org.gfx.c_table,8,20)
  explosion(level_fx_top,org.cx,org.cy,1,false,0,{7,7,7,7},12,25)

  --scale these with genes and mutations later
  local cr=20
  local cdmg=7
  --create a circle to collide with other orgs
  hit_sphere(org,org.cx,org.cy,cr,cdmg,true,true,300,true)

  sfx_inscreen(org,13) --explosion sfx (replace maybe)
end

--turns an ability state on or off
function toggle_state(org,mutation,activate,sfxon,sfxoff)
  local state = replace_char(mutation.name," ","_")
  org.states[state] = activate

  if (mutation.stat_bonus_v!=0) org.states[state.."_val"]=mutation.stat_bonus_v
  if (is_inscreen(org)) sfx(activate and sfxon or sfxoff)

  ability_activate_fx(org)

  set_org_stats(org)
  apply_state_stats(org)
end

--apply state stats modifiers on top of org's base stats
function apply_state_stats(org)
  local states,stats = org.states,org.stats

  --replace these 'vals' later, values will need to come from somewhere else, and be affected by genes
  if (states.propulsion) stats.max_speed*=states.propulsion_val
  if (states.spikes) stats.atk*=states.spikes_val
  -- if (states,membrane_lock) stats.def*=states.membra
end

function get_dash_end(org,max_distance)
 local ndx,ndy=normalize_direction(org)
 local dash_endx=org.x+(ndx*max_distance)
 local dash_endy=org.y+(ndy*max_distance)
 return dash_endx,dash_endy,ndx,ndy
end

--creates a sphere that collides with other orgs and damages/pushes them
function hit_sphere(org,ocx,ocy,r,dmg,pushes,hurts,force,fx)
 for oorg in all(level_orgs) do
  --ai abilities only affect player, player's affect all ai orgs
  -- if (oorg!=org and (org.player or oorg.player) and cir_cir_colis(ocx,ocy,r,oorg.cx,oorg.cy,oorg.r,100)) then
  if (oorg!=org and cir_cir_colis(ocx,ocy,r,oorg.cx,oorg.cy,oorg.r,100)) then
   if (hurts) hit_org(org,oorg,true,dmg)
   if (pushes) push(oorg,ocx,ocy,force)
  end
 end
 if (fx) explosion(level_fx_btm,ocx,ocy,20,false,1,org.gfx.c_table,1,7)
end

-->8
--org. matter functions

function make_matter(x,y,size,qty)
 local nmatter={
  x=x,y=y,
  size=size or 0,
  qty=qty or 1+size
 }
 return nmatter
end

--spawns org. matter on game world
function create_matter()
 local spawnx=rndb_f(up_crnr,lo_crnr)
 local spawny=rndb_f(up_crnr,lo_crnr)

 local mat_siz_dist = {{1,10},{2,6},{3,3},{4,1}} --probability distribution for matter sizes

 local nmatter=make_matter(spawnx,spawny,get_weighted_val(mat_siz_dist))
 add(level_matter,nmatter)
end

function draw_matter()
	for dmatter in all(level_matter) do
  local tbl = matter_sprites[dmatter.size]
  sspr(tbl[1],tbl[2],tbl[3],tbl[3],dmatter.x-tbl[4],dmatter.y-tbl[4])
	end
end

-->8
--pickups

--create a pickup object
function make_pickup(x,y,ptype,sx,sy,c_table)
 local npickup = {
  x=x,y=y,
  sx=sx,sy=sy, --sprite
  c_table=c_table, --color table
  ptype=ptype --pickup type [1]: health, [2]: nucleos
 }
 return npickup
end

function create_pickup(ptype)
 local sx,sy,c_table
 local spawnx=rndb_f(up_crnr,lo_crnr)
 local spawny=rndb_f(up_crnr,lo_crnr)
 if (ptype==1) then --health pickup
  sx,sy=60,13
  c_table={11,3,1,5}
 elseif (ptype==2) then --nucleo pickup
  sx,sy=60,5
  c_table={10,8,12,1}
 end

 local npickup=make_pickup(spawnx,spawny,ptype,sx,sy,c_table)
 add(level_pickups,npickup)
end

function draw_pickups()
 for dpickup in all(level_pickups) do
  outl_spr_d(dpickup.sx,dpickup.sy,8,8,5,dpickup.x,dpickup.y)
 end
end

--gets the corresponding effect when picked up by player
function get_pickup(pickup)

 --health pickup
 if (pickup.ptype==1) then
  local hgain = rndb(0.05,0.20) --5-20% of health gain
  porg.health=mid((porg.health+porg.stats.max_health*hgain),0,porg.stats.max_health)
  plyr.score_lo+=flr(matter_goal/12)
  upd_lvlup_goal()
  sfx(23) --health pickup sfx
  explosion(level_fx_top,pickup.x,pickup.y,2,false,0,pickup.c_table,6,22)
  spawn_txt_fx(pickup.x-10,pickup.y-7,"ᶜ3+health⁶gᶜb⁶y3+health⁶gᶜa⁶y1+health") --health pickup text effect
 --nucleos pickup
 elseif (pickup.ptype==2) then
  local ngain
  if rchance(0.1) then ngain=2 else ngain=1 end
  plyr.c_nucleos+=ngain
  plyr.t_nucleos+=ngain
  plyr.score_lo+=flr(matter_goal/7)
  upd_lvlup_goal()
  sfx(27) --nucleo pickup sfx
  explosion(level_fx_top,pickup.x,pickup.y,2,false,0,pickup.c_table,8,22)
  spawn_txt_fx(pickup.x-12,pickup.y-7,"ᶜ8+nucleos⁶gᶜa⁶y3+nucleos⁶gᶜc⁶y2+nucleos") --nucleo pickup text effect
 end

 del(level_pickups,pickup)
end

-->8
--ui functions

function draw_hud()

 --health meter
 local dmg_miny,dmg_maxy=2,21
 for i=0,4 do
  hud_sspr("51,0,4,19,"..3+(4*i)..",3",0)
 end
 local dmg_val=map_range(porg.stats.max_health-porg.health,0,porg.stats.max_health,dmg_miny,dmg_maxy,true)
 rectfill(3,dmg_miny+hud_top,21,dmg_val+hud_top,5)
 if (low_health(porg)) outl_spr_d(40,0,11,11,1,7,6+hud_top,false)

 --evolution timer
 if (evolve_ready) then
  hud_sspr("55,0,2,21,104,0",4)
  hud_sspr("58,0,2,21,127,0",4)
  sspr(57,0,1,21,106,0+evo_hud_top,21,21)
  hud_sspr("90,0,18,7,108,2",4)
  local m = flr(evolve_time/60)
  local s = flr(evolve_time%60)
  print(pad_number(m,2,false)..":"..pad_number(s,2,false),107,13+evo_hud_top,10) 
 end

 --top section
 hud_sspr("0,91,26,27,0,0",0)
 hud_sspr("26,91,73,18,26,0",0)
 hud_sspr("99,91,8,11,99,0",0)

 --top mutation slots
 if (n_pas_muts>0) then --if at least 1 active mutation
  for i=1,n_pas_muts do
   hud_sspr("59,115,13,13,0,"..25+(11*(i-1)),2)
   local d_pas_mut=plyr.pas_muts[i]
   draw_mutation_crystal(d_pas_mut,2+hud_lft,27+(11*(i-1)),false)
  end
 end
 
 --bottom mutation slots
	if (n_act_muts>0) then --base corner slots if at least 1 active mutation
  hud_sspr("85,112,16,16,85,112",1)
  hud_sspr("101,101,27,27,101,101",1)
  hud_sspr("115,93,13,8,115,93",1)
  if (o_pressed) hud_sspr("23,66,8,8,119,96",1)
  if (n_act_muts>2) then --extra slots if more than 2 active mutations
   if (x_pressed) pal({[9]=4,[4]=2})
   hud_sspr("18,66,5,5,99,121",1)
   reset_pal()
   for i=1,n_act_muts-2 do
    hud_sspr("72,115,13,13,"..85-(11*i)..",115",1)
   end
  end
 
  --currently selected active mutation
  draw_mutation_crystal(e_act_mut,106,106+hud_btm,true)
  hud_sspr("76,15,5,6,108,109",1)
  
  --remaining active mutations
  local rem_act_muts=n_act_muts-1
  for i=1,rem_act_muts do
   local d_act_mut=plyr.act_muts[rem_act_muts-(i-1)]
   draw_mutation_crystal(d_act_mut,88-(11*(i-1)),118+hud_btm,false)
  end

  --show cooldown of current selected mutation
  if (e_act_mut.c_cooldown<e_act_mut.cooldown) then
   fillp(▤)
   palt(5,true)
   ovalfill(106,106+hud_btm,124,124+hud_btm,0)
   palt()fillp()
  end
 end

 --level up bar
 local lbmn,lbmx,lbty,lbby=33,95,3,5 --min x, max x, top y, bottom y
 local lbval=map_range(lmeter_cur,0,lvlup_goal,lbmn,lbmx,true)
 if (lmeter_cur!=0) rectfill(lbmn,lbty+hud_top,lbval,lbby+hud_top,11)
 --level number
 print_outl(pad_number(porg.level,2,false),7,5,true,97,2+hud_top)
 --matter goal bar
 local mbmn,mbmx,mbty,mbby=56,65,9,13
 local mbval=map_range(mmeter_cur,0,matter_goal,mbmn,mbmx,true)
 if (mmeter_cur!=0) rectfill(mbmn,mbty+hud_top,mbval,mbby+hud_top,15)
 --matter number
 print_outl(pad_number(plyr.c_matter,4,false),7,5,true,35,9+hud_top)
 --nucleos number
 print_outl(pad_number(plyr.c_nucleos,4,false),7,5,true,80,9+hud_top)

 --currently equipped mutation
 if (used_mut_textc<45) then
  local rx = 97-(#used_mut_text*4)
  print_outl(used_mut_text,7,1,true,rx,109)
 end
end

hud_parts_cache = {}
--wrapper function to draw hud parts with repeated parameters
function hud_sspr(params,direction) --direction [0]:top [1]:bottom [2]:left [3]:right [4]:evolution timer
  hud_parts_cache[params] = hud_parts_cache[params] or split(params) --split only once to cache
  local part = hud_parts_cache[params]

 local xmod,ymod=0,0
 if (direction==0) ymod=hud_top
 if (direction==1) ymod=hud_btm
 if (direction==2) xmod=hud_lft
 if (direction==3) xmod=hud_rgt
 if (direction==4) ymod=evo_hud_top

 sspr(part[1],part[2],part[3],part[4],part[5]+xmod,part[6]+ymod)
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
  dsz,iofst=6,1 --icon size and offset
  csx,csy,csz=113,19,8 --crystal sprite and size
 end
 
 sspr(csx,csy,csz,csz,x,y) --crystal
 reset_pal()
 sspr(dsx,dsy,dsz,dsz,x+iofst,y+iofst) --icon
end

-->8
--animation functions

--animations
function make_anim(sx,sy,sw,sh,stx,frames,timing,flp)
 local nanim={
  sx=sx,sy=sy,sw=sw,sh=sh, --position and size of the frame
  frames=flp and 1 or frames,timing=timing,
  flp=flp,flpd=false,
  stx=flp and sx or stx, --coords of the first frame
  f_prog=0 --frame progress
 }
 return nanim
end

--call when need to change org sprites because of change in size level
function set_org_anim_sprites(org)
 org.gfx.sz_nms=size_sprites[org.sz_lvl]
 org.anim=make_anim(org.gfx.sz_nms[2],org.gfx.sz_nms[3],org.gfx.sz_nms[1],org.gfx.sz_nms[1],0,1,0.15,true)
end

--updates animation progress
function upd_anim(anim)
 anim.f_prog+=(anim.timing) --advance frame progress
 if (anim.f_prog>=1) then --advance frame when progress completes
  if (anim.flp) then --if flip animation just return to start frame and flip
   anim.sx=anim.stx
   anim.flpd = not anim.flpd
  else
   anim.sx+=anim.sw
  end
  anim.f_prog=0
 end
 if (anim.sx>=(anim.stx+(anim.sw*(anim.frames-1))+1)) then anim.sx=anim.stx end
end

-->8
--gfx functions
dither = split("0x0000.8,0x8000.8,0x8020.8,0xa020.8,0xa0a0.8,0xa4a0.8,0xa4a1.8,0xa5a1.8,0xa5a5.8,0xe5a5.8,0xe5b5.8,0xf5b5.8,0xf5f5.8,0xfdf5.8,0xfdf7.8,0xfff7.8,0xffff.8,0xffff.8",",")
ffade_table=split("0,0,0,0,0,0,0,0,0,0,0,0,0,0,0/1,1,129,129,129,129,129,129,129,129,0,0,0,0,0/2,2,2,130,130,130,130,130,128,128,128,128,128,0,0/3,3,3,131,131,131,131,129,129,129,129,129,0,0,0/4,4,132,132,132,132,132,132,130,128,128,128,128,0,0/129,129,129,129,129,129,129,0,0,0,0,0,0,0,0/6,6,134,13,13,13,141,5,5,5,133,130,128,128,0/7,6,6,6,134,134,134,134,5,5,5,133,130,128,0/8,8,136,136,136,136,132,132,132,130,128,128,128,128,0/9,9,9,4,4,4,4,132,132,132,128,128,128,128,0/10,10,138,138,138,4,4,4,132,132,133,128,128,128,0/11,139,139,139,139,3,3,3,3,129,129,129,0,0,0/12,12,12,140,140,140,140,131,131,131,1,129,129,129,0/13,13,141,141,5,5,5,133,133,130,129,129,128,128,0/14,14,14,134,134,141,141,2,2,133,130,130,128,128,0/15,143,143,134,134,134,134,5,5,5,133,133,128,128,0","/")
cx_dif=0
cy_dif=0
cx_ctarget=0
cy_ctarget=0
ncam_x=0
ncam_y=0
camx_spd=0
camy_spd=0
trail_amount = 0.2
org_c_ofstx,org_c_ofsty=-62,-62 --offset from center of porg

--smooths camera movement to follow in front of porg
function update_camera_n()
 cx_target=mid(0,abs(porg.dx)*20,100)*sgn(porg.dx)
 cy_target=mid(0,abs(porg.dy)*20,100)*sgn(porg.dy)
 cx_ctarget=lerp(cx_ctarget,cx_target,0.1)
 cy_ctarget=lerp(cy_ctarget,cy_target,0.1)
 cx_dif=lerp(cx_dif,cx_target,0.05)
 cy_dif=lerp(cy_dif,cy_target,0.05)

 ncam_x=lerp(cam_x,porg.cx+org_c_ofstx+cx_dif,0.2)
 ncam_y=lerp(cam_y,porg.cy+org_c_ofsty+cy_dif,0.2)
 camx_spd=ncam_x-cam_x
 camy_spd=ncam_y-cam_y
 cam_x=ncam_x
 cam_y=ncam_y
 camera(cam_x,cam_y)
end

function fade(fi)
 local fade_table={}
 for i=1,16 do
  fade_table[i]=split(ffade_table[i],",")
 end
 for c=0,15 do
  if flr(fi+1)>=16 then
   custom_pal[c]=0
  else
   custom_pal[c]=fade_table[c+1][flr(fi+1)]
  end
 end
 pal(custom_pal)
end

--create fx particle (dot/circle)
function add_fx(fx_table,x,y,die,dx,dy,grav,grow,shrink,r,oval,fill,c_table,txt)
	local fx={
		x=x,y=y,
		t=0,die=die,
		dx=dx,dy=dy,
		grav=grav,
  grow=grow,
		shrink=shrink,
  sprit=false,
  txt=txt or nil,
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

function spawn_txt_fx(x,y,txt)
 add_fx(level_fx_top,x,y,30,0,-.2,0,false,false,0,false,false,{},txt)
end

--update fx particles
function upd_fx(fx_table)
	for fx in all(fx_table) do
		--lifetime
		fx.t+=1
    --cull particles outside of screen
		if (fx.t>fx.die or (not is_fxinscreen(fx))) then del(fx_table,fx) end 
		
    if (not fx.sprit and fx.txt==nil) then --if fx is dot/circle, set color
      if not fx.sprit and fx.txt==nil then
        local n=#fx.c_table
        -- lifetime progress (0 to 1) picks the color: first color at the start, last at the end
        fx.c=fx.c_table[min(n,flr(fx.t/fx.die*n)+1)]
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
  
  elseif (fx.txt!=nil) then --if particle is text
    print(fx.txt,fx.x,fx.y)
  else --if particle is dot/circle
 		--draw pixel for size 1, draw
 		--circle for larger
    if fx.r<=1 then
      pset(fx.x,fx.y,fx.c)
    else
      if (fx.fill==1) fillp(▒)
      local filled=fx.fill<2 -- fill 0 and 1 are filled shapes, 2 is hollow
      if fx.oval then
        local shape=filled and ovalfill or oval
        shape(fx.x,fx.y,fx.x+1+fx.r*2,fx.y+1+fx.r*2,fx.c)
      else
        local shape=filled and circfill or circ
        shape(fx.x,fx.y,fx.r,fx.c)
      end
    end
   fillp()
  end
	end
end

--motion trail effect
function trail(fx_table,x,y,w,c_table,num)
  if (#fx_table>=150) return --if more than 150 particles, skip creating more
	for i=0,num do
		add_fx(
			fx_table,
			x+1+rnd(w-2), --x
			y+1+rnd(w-2), --y
			15+rnd(15), --die
			0, --dx
			0, --dy
			0, --gravity
			false, --grow
			false, --shrink
			1.5, --radius
   false, --oval
   2, --fill
			c_table --color table
		)
	end
end

function spawn_trail(org)
 local ctable=org.gfx.c_table
 local ltrail_colors={ctable[1],ctable[2],ctable[3]}
 trail(level_fx_trail,org.x+1,org.y+1,org.gfx.sz_nms[1]-2,ltrail_colors,((trail_amount*org.sz_lvl)+1)/3)
end

--dash trail effect
function dash_trail(org,norm_dx,norm_dy,max_dist)
 for i=1,4 do
  local t_spr_x=org.x+(((norm_dx*max_dist)/4)*i)+(4-i)
  local t_spr_y=org.y+(((norm_dy*max_dist)/4)*i)+(4-i)
  local trail_r=org.r
  trail_r=1+(((trail_r-1)/4)*i) --particle size
  local t_spr_l=20+(3*i) --particle lifetime
  add_fx(level_fx_btm,t_spr_x,t_spr_y,t_spr_l,0,0,0,false,true,trail_r,true,2,org.gfx.c_table)
 end
end

--explosion effect
function explosion(fx_table,x,y,r,oval,fill,c_table,num,die)
 for i=0,num do
  add_fx(
   fx_table,x,y, --x y
   die or 30+rnd(25), --die
   rnd(2)-1, --dx
   rnd(2)-1, --dy
   0, --gravity
   false, --grow
   true, --shrink
   r, --radius
   oval, --oval
   fill, --fill
   c_table --color table
  )
 end
end

function ability_activate_fx(org)
 explosion(level_fx_top,org.cx,org.cy,org.r-1,false,1,org.gfx.c_table,6,15)
end

--draws outline of sprite
function outl_spr(sx,sy,sw,sh,col_outl,x,y,flp)
 --zero palette to outline color
 -- for c=1,15 do pal(c,col_outl) end
 memset(0x5f01,col_outl,15)
 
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

function reset_pal()
	pal()
	pal(custom_pal,1)
end

--recolor org sprites to org's given colour
function set_org_pal(org)
 pal(14,org.gfx.c_table[1])
 pal(8,org.gfx.c_table[2])
 pal(2,org.gfx.c_table[3])
 pal(5,org.gfx.c_table[4])
end

--get corresponding color table from color number
function get_clr_tbl(col)
 local c_tables_src="14,8,2,5/12,13,1,5/10,9,4,2/11,3,1,5"
 return ssplit(c_tables_src,"/",",")[col]
end

--sets org's sprite list from size level
--deprecate?
function set_size_sprites(org)
 local src="8,8,0,10,2,4,2|10,0,8,3,11,4,3|12,0,18,4,22,4,4|14,0,30,4,34,6,4|16,0,44,5,49,6,5|18,0,60,6,66,10,6|20,18,46,24,52,10,6|22,16,0,23,7,10,7|24,14,22,21,29,12,7"

 local size_tbl={}
 local size_tbls=split(src,"|",false)

 --index is size level
 --then: dimensions(w*h),base x,base y,core x,core y,core size,core offset
 for i=1,9 do
  local nsize_tbl={
   nums=split(size_tbls[i],",")
  }
  add(size_tbl,nsize_tbl,i)
 end

 org.gfx.sz_nms=size_tbl[org.sz_lvl].nums
end

--draws the background in game state
function old_game_background()
 poke(24372,1)

 local uc=-20 --upper screen corner
 local lc=147 --lower screen corner
 local i=16
 local c=5

 camera(cam_x,cam_y)
 fillp(▒)
 --further background objects
 for ind=1,60 do
  circfill(bg_objects[ind].x,bg_objects[ind].y,bg_objects[ind].sz,bg_objects[ind].c)
 end

 while lc>=63 do
  camera()
  fillp(dither[i])
  ovalfill(uc,uc,lc,lc,c)
  uc+=3
  lc-=3
  i-=1
  if ((i<=0 and c==5)) then
   c=1
   i=16
   fillp(▒)
   --closer background objects
   for ind=61,120 do
    camera(cam_x,cam_y)
    circfill(bg_objects[ind].x,bg_objects[ind].y,bg_objects[ind].sz,bg_objects[ind].c)
   end
  end
 end
 camera()fillp()
end

--draws bg objects first to last in world space
function draw_bg_layer(first,last)
  camera(cam_x,cam_y)
  fillp(▒)
  for i=first,last do
    local obj=bg_objects[i]
    circfill(obj.x,obj.y,obj.sz,obj.c)
  end
  camera() --back to screen space for the vignette
end

--draws the background in game state
function game_background()
  draw_bg_layer(1,60) --far objects
  for ring=0,28 do
    --dither pattern goes 16 -> 1 for the first 16 rings (color 5), then 16 -> 4 (color 1)
    fillp(dither[16-ring%16])
    ovalfill(-20+3*ring,-20+3*ring,147-3*ring,147-3*ring,ring<16 and 5 or 1)
    --closer objects sit between the two vignette layers
    if (ring==15) draw_bg_layer(61,120)
  end
  fillp()
end

--moves bg objects for parallax effect
function upd_bg_objects()
 for i=1,#bg_objects do
  local bgobj=bg_objects[i]
  local f=0
  if (i<=60) then f=0.5 else f=0.1 end
  --bgobj.x=lerp(bgobj.x,bgobj.x+camx_spd,f)
  --bgobj.y=lerp(bgobj.y,bgobj.y+camy_spd,f)
  bgobj.x=bgobj.x+camx_spd*f
  bgobj.y=bgobj.y+camy_spd*f
 end
end

--checks if the player has moved outside of the deadzone
function camera_out()
 local c_dx=abs(((porg.x+get_org_radius(porg))-64)-cam_x)
 local c_dy=abs(((porg.y+get_org_radius(porg))-64)-cam_y)
 local dist_sqr=abs(c_dx*c_dx)+abs(c_dy*c_dy)
 local dist=abs(sqrt(dist_sqr))
 return dist>=40
end

--checks if the org is inside of camera view
function is_inscreen(org)
 return rect_circ_colis(cam_x,cam_y,127,127,org.cx,org.cy,org.r,64)
end

--checks if the fx is inside of camera view
function is_fxinscreen(fx)
 return rect_circ_colis(cam_x,cam_y,127,127,fx.x,fx.y,fx.r,64)
end

-- true for ai orgs that are cloaked, they are invisible to the player
-- the player's cloak is drawn as a ghost
function is_hidden(org)
  return org.states.cloak and not org.player
end

-->8
--auxiliar functions

function sfx_inscreen(org,sfx_num)
  if (is_inscreen(org)) sfx(sfx_num)
end

function rndb_f(low,high)
	return flr(rnd(high-low+1)+low)
end

function rndb(low,high)
	local rndv=rnd((high+0.0001)-low)+low
 return mid(low,rndv,high)
end

function rchance(percent)
	local chance=rnd()
	return chance<=percent
end

--random value with weight
--receives a list of entries containing numbered indexes
--[1]: value, [2]: weight
function get_weighted_val(list)
 local total_wgts=0
 for item in all(list) do
  total_wgts+=item[2]
 end

 local rndn = rnd(total_wgts)

 for item in all(list) do
  if (rndn<item[2]) then
   return item[1]
  end
  rndn-=item[2]
 end
end

--restrains move speed so that both axis combined don't exceed the maximum speed
function normalize_move(org)
 local length = sqrt(org.dx*org.dx+org.dy*org.dy)
 if length>org.stats.max_speed then
  local factor=org.stats.max_speed/length
  org.dx*=factor
  org.dy*=factor
 end
end

--restrains org movement to within the map bounds
function fix_move_bounds(org)
	org.x = mid(org.x,up_crnr,lo_crnr-org.gfx.sz_nms[1])
	org.y = mid(org.y,up_crnr,lo_crnr-org.gfx.sz_nms[1])
 if (((org.x+org.dx+org.gfx.sz_nms[1])>=lo_crnr) or ((org.x+org.dx)<=up_crnr)) then
  org.dx=0
 end
 if (((org.y+org.dy+org.gfx.sz_nms[1])>=lo_crnr) or ((org.y+org.dy)<=up_crnr)) then
  org.dy=0
 end
end

--returns distance between two points
--change: find places to use!
function distance(xa,ya,xb,yb)
 local dx = xb-xa
 local dy = yb-ya
 local dsquared = (dx*dx)+(dy*dy)
 return abs(sqrt(dsquared))
end

--calculates collision between two circles
function cir_cir_colis(ax,ay,ar,bx,by,br,max_dist)
 local dx,dy,rsum = abs(bx-ax), abs(by-ay), ar+br
 if (dx>max_dist or dy>max_dist) return false
 dx = mid(dx,0,180)
 dy = mid(dy,0,180)
 return (abs(dx*dx+dy*dy)) <= (rsum*rsum)
end

--calculates collision between a circle and a rectangle
function rect_circ_colis(rect_x,rect_y,rect_w,rect_h,cir_x,cir_y,cir_r,max_dist)
 local mx,my = mid(cir_x,rect_x,rect_x+rect_w),mid(cir_y,rect_y,rect_y+rect_h)
 local dx,dy = abs(cir_x-mx),abs(cir_y-my)
 if (dx>max_dist or dy>max_dist) return false
 return (abs(dx*dx+dy*dy)) <= cir_r*cir_r
end

--linear interpolation
function lerp(a,b,t)
 return a+(b-a)*t
end

--returns org directions normalized to (-1 .. 1)
function normalize_direction(org)
 local sgn_dx,sgn_dy=sgn(org.dx),sgn(org.dy)
 local n_dx=map_range(org.dx,0,org.stats.max_speed*sgn_dx,0,1*sgn_dx,true)
 local n_dy=map_range(org.dy,0,org.stats.max_speed*sgn_dy,0,1*sgn_dy,true)
 return n_dx,n_dy
end

function upd_dxdy(org)
 normalize_move(org)
 org.nx=org.x+org.dx
 org.ny=org.y+org.dy
end

function dn_flipreset(org)
 org.dx=-org.dx
 org.dy=-org.dy
 org.nx=org.x+org.dx
 org.ny=org.y+org.dy
end

--gets an org, the push origin, and the force
--adds the force to the org's direction
function push(org,origin_x,origin_y,force)
 local ang = atan2(org.x-origin_x,org.y-origin_y)
 local force_x = cos(ang)*force
 local force_y = sin(ang)*force
 org.dx=force_x
 org.dy=force_y
end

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

--pads out a number adding 0's to either side of it
--deprecate?
function old_pad_number(num,length,right)
 if (#tostr(num)>=length) return num
 if (right) then
  return pad_number(num,length-1,right).."0"
 else
  return "0"..pad_number(num,length-1,right)
 end 
end

--pads out a number adding 0's to either side of it
function pad_number(num,length,right)
  if (right) then
    return sub(num.."000000",-length)
  else
    return sub("000000"..num,-length)
  end
end

function get_org_center(org)
 local cx,cy
 local org_r=org.r-1
 cx=org.x+org_r
 cy=org.y+org_r
 return cx,cy
end

function get_org_radius(org)
 return org.gfx.sz_nms[1]/2
end

--replace this later to return length of vector instead!
function get_org_cspeed(org)
 return org.dx+org.dy
end

function read_args(str)
 return unpack(split(str))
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
00000000000e0e000000000000e000000000000000000a00000baba7dddd007000000770770007770000000000c0000000880000000c00000002222222000000
000000000e888800000000e000e00ee0000000000000a0a0000bbbb7d17d00700000788daad07fff40000000000cc000880a88000cca00000222222222220000
007007000877288e00000e000e00e0000ee000000000a0a0000abab7d17d77777000788daad07fff40000030000a0c080a0a0a80ca0a00002222222222222000
00077000e877228000e00e0008008000e0000000000a000a000bbbb7d17d007000000dd0dd007fff40000333000a0aca0a0a0a080a0a00022222222222222200
000770000855558e00e00080eeeeee0800000000000a0a0a000bbbb7d17d007000007ccdbbd0044407003030300a080c0a0a0ac08a0a00222222222222288820
00700700e8855880000e00ee888888ee00ee000000a00a00a00b3b37d17d0000c0007ccdbbd000007f40003000088000cc0acc00088a00222222222288888820
00000000008888e000008e8822222288e800e0000a000a000a0bbbb7d17d8820c1100dd0dd000000040000300080000000cc0000000802222222228888888882
0000000000e0e0000e000e8277e77228e0000000090000000903b3b7d17d002000c0000000000000000000000000000000000000000002222222288888888882
00080800e00123000e00e82777ee2e228e00000090000900009b3b37d17da08880c1000000000000000000000000000000000000000002222222888888888882
0e0eeee80045670000e8e82772e22ee28e8e0000900000000093b3b7d17da0002000000000077700000000000000000000000000000002222228888888888882
00e8888e0e89ab000000e822222222228e00ee000999999999033337676da99028800000707fff40000000000000000000000000000002222228888888888882
8e877228e0cdef00ee00e827e5555ee28e00000000000000000b3b376d6d00a000200f07f47ff440000000000000000000000000000002222288888888888882
0e877228e807777000e8e82ee555eee28e8e00000000000000033337d57d00a990280000407f4440000000000000000000000000000002222288888888888882
8e855558e07777770000e255ee55ee552e00e0000000000000033337d57d0a0000a0000000044400000000000000000000000000000000222288888888888820
0e255552e8dd77dd00000e25555ee552e000e0000000000000031317d57d00b33b00007770000000000000000000000000000000000000222888888888888820
e0e2222e007777770e008e2255555522e80000000000000000033337d57d003bb30007ffff000007700000000000000000000000000000022888888888888200
008eeee0e007777000ee00ee222222ee00e000000000000000013137d57d03baab3a7ffff4400077000000000000000000000000000000002888888888882000
0e0080800007007000000080eeeeee08000e00000000000000031317d57da3baab307ffff4400770000000000000000000000000000000000228888888220000
00000e00e000000000000e0008008000e00e00000000000000013137d57d003bb3007fff44400700000000000000000000000000000000000002222222000000
00e0800800000000000ee0000e00e000e00000000000000000000007676d00b33b000f4444000000000000000000000000000000000000000008888000088800
0080eeee08e000000000000ee00e000e000000000000000000000000ddd00a0000a0004440007000000000000000000000000000000000000088888800888880
e00e8888e000000000000000000e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000888888888888888
08e877228e800000000000000e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000888228888222228
00e877e28e0e0000000000000e00ee00000000000000000000000000000000000000000000000000000000000000000000000000000000000822222282222222
e0e85e558e0000000000e000e00e000e000000000000000000000000000000000000000000000000000000000000000000000000000000000222222220222220
08e255552e80000000000e008008000e000000000000000000000000000000000000000000000000000000000000000000000000000000000022222200022200
000e2222e00e000000e0080eeeeee0800e0000000000000000000000000000000000000000000000000000000000000000000000000000000002222000000000
0e80eeee08000000000e8ee888888ee0e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000080080e000000ee00e8822222288e800e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000e00e000000000008e822772772228e8e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000e00e00000e000e82777e2e2728e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000e0800800e000e00e82777ee2222228e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0e080eeee0800000e8e8227ee222ee228e8e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
008ee8888ee8e00000e82222222eeee28e00ee000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
e00e772228e000ee00e827255e5eeee28e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
08e8772ee28e8000e8e825ee555eeee28e8e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00e8222ee28e0e0000e855eeee55ee558e00e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
e0e85e55558e0000000e255eee555552e000e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
08e25ee5552e80000e8e2555ee555552e80000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000e255552e00e00e008e2255555522e00ee00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0e8ee2222ee80000000e0ee222222ee8e00000000000000000000000000000000000000000000000000000009a00a0000aa0a00a00cc0000cc0000d700000000
00080eeee080e00000e0080eeeeee0800e00000000000000000000000000000000000000000000000000000a00900a00a00a99a00c77c00c11c0d00d70090a00
00e0080080e000000000e000800800e0000000000000000000000000000000000000000000000000000000909a0a00990009009ac7007cc1551c0700d7009a0a
0000e00e000000000000e000e00e000e000000000000000000000000000000000000000000000000000000a0a909009900a90090c7007cc1551c0700d70aa90a
0000000e00e00000000000ee00e000000000000000000000000000000000000000000000000000000000000900a00a00a00a99a00c77c00c11c0d00d7000009a
000e00e000e000000000000000e0000000000000000000000000000000000000000000000000000000000000a900a0000aa00a0a00cc0000cc0000d70000aaa0
000e0080080000000000000000e0000e00000000000000000000000000000000000000000000000000700070000000000aaa000000c0c0c00009900000000000
000080eeee000ee0000000000e0000e00000000000000000000000000000000000000000000007700007000700000aa0a000a000c0000000c009a90a90000000
0000ee8888ee800000000e000800008000000000000000000000000000000000000000000000700700070007000aa00a00a00a000000000000009aa900000000
ee00e772228e000000000e000eeeeee000ee0000000000000000000000000000000000000000000700d0077000a0000a0a0a0a0c000ccc000c000a9000000000
008e8772ee28e8e00000008ee888888ee80000000000000000000000000000000000000000000000d777d00000a000090090090000c777c00000a90a90000000
000e82222e28e00e000000e8882222888e00000000000000000000000000000000000000000007707d0d70000a000a00900090c00c70007c00c09009a900a000
e00e855e5558e00000ee00e8222277228e000000000000000000000000000000000000000000700d70707d007a00a0aa099900000700c007000000009a90a0a0
0e8e25ee5e52e80000008e8827722e2288e8000000000000000000000000000000000000000000007d0d707709009099000090c00c70007c00c0000009a9a0a0
0000e255552e00ee00000e8227722ee228e0ee000000000000000000000000000000000000000000d777d000090009009000900000c777c000000000009a90a0
0008ee2222ee000000000e82eee222e228e00000000000000000000000000000000000000000007700d00700009000990009000c000ccc000c000000aaa9a9a0
0ee000eeee08000000000e827255552228e000000000000000000000000000000000000000000700070007007090000000090000000000000000000000009a90
000000800800e00000ee0e82ee555e5528e000000000000000000000000000000000000000000700070000770009900009900000c0000000c00000000aaaa990
00000e000e00e00000008e255ee5eee552e80000000000000000000000000000000000000000007000700000000009999000000000c0c0c00000000000000000
00000e00e0000000000000e25555ee552e00ee0000000000000000000000000000000000000000001111100000000001000000000000a0000000000000000000
0000000e000e0000000000e2225555222e00000000000000000000000000000000000000000000111ccc11100000001c1000000a00a0a0a00a000000d7700000
0000000e00e000000000008ee222222ee8000000000000000000000000000000000000000000011ccc0ccc11000011ccc1100000a00aaa00a00000000d770000
000e0008008000000000ee000eeeeee000e0000000000000000000000000000000000000000001cc00000cc10111ccc1ccc111000aa000aa0000d77000d77000
000e000eeee000ee000000000800008000e0000000000000000000000000000000000000000011c0011100c111ccc1c1c1ccc10a0a00a00a0a000d7700d77700
00008ee8888ee800000000000e0000e0000000000000000000000000000000000000000000001cc01ccc10cc101ccc111ccc1000a00a7a00a00000d7700d7770
0000e88222288e0000000000e0000e00000000000000000000000000000000000000000000001c001c1c100c101c1117111c10aaa0a707a0aaa0000d7700d777
e000e8772e228e000009990009999000000000000000000000000000000000000000000000001cc01ccc10cc101ccc111ccc100090097900900000d7700d7770
0e8e827722e228e8ee919190999999000000000000000000000000000000000000000000000011c0011100c11001c1c1c1c100090900900909000d7700d77700
000e8222222228e000991999911119900000000000000000000000000000000000000000000001cc00000cc10001ccc1ccc10000099000990000d77000d77000
000e85e555ee58e0004595499199199000000000000000000000000000000000000000000000011ccc0ccc1100001ccccc10000090099900900000000d770000
ee8e25ee55ee52e8e0044404454454400000000000000000000000000000000000000000000000111ccc11100000011c110000090090909009000000d7700000
0000e25e55552e000e00000445555440000000000000000000000000000000000000000000000000111110000000000100000000000090000000000000000000
0000e22555522e000000000044444400000000000000000000000000000000000000000000000000a000a0000d000d000000000000000a000000000011100000
00008ee2222ee800000005500444400000000000000000000000000000000000000000000000000a00000a000d770d7700000000a0000a000000011000001100
00ee000eeee000e0000552255000000000000000000000000000000000000000000000000000000a00000a00000d000d000000000a00a0000a00100011100010
00000008008000e000052222502222000000000000000000000000000000000000000000000000090aaa0900000d770d770000000a09990aa000101000001010
0000000e00e000000052222225222200000000000000000000000000000000000000000000000000a000a0000d000d000d000000009aaa9000000000ccc00000
000000e000e00000005288882588880000000000000000000000000000000000000000000000009a99a99a900d770d77000000aa09a000a90001010c111c0101
00e0e008800000000005288250888800000000000000000000000000000000000000000000000a0a0a0a0a0a000d000d07770000a9a0a0a9a001010c101c0101
e088008728000000000552255000000000000000000000000000000000000000000000000000a00a00a00a00a00d77007000700009a000a90aa1010c111c0101
08728e8558000000000005500000000000000000000000000000000000000000000000000000a000a090a000a0000d0707770700009aaa9000000000ccc00000
e85580088000000000000000000000000000000000000000000000000000000000000000000000000aaa00000000000707070700aa09990a0000101000001010
00880e00000000000000000000000000000000000000000000000000000000000000000000000000090900000000000d0ddd0d0a0000a00a0000100011100010
0e0e00000000000000000000000000000000000000000000000000000000000000000000000000aaa000aaa000000000d000d000000a0000a000011000001100
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ddd0000000a00000000000011100000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d6d6d6666777777766666d6d6666666666666666666666666666666666666666666666666666666666666666666666666666666666d000000000000000000000
6d6d666776666666776666d6d666666666666666666666666666666666666666666666666666666666666666666666666666666666d000000000000000000000
d6d667766ddddddd6677666d666636666ddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd666666666666d000000000000077777700
6d66766dd0000000dd66766666633366d5555555555555555555555555555555555555555555555555555555555555766666666666d000000000007766666677
d66766d00000000000d6676666363636d5555555555555555555555555555555555555555555555555555555555555766666666666d00000000007666dddd666
66766d0000000000000d66d666663666d5555555555555555555555555555555555555555555555555555555555555766666666666d000000000076ddaaaadd6
6676d00077000000000076d66666366667777777777777777777777777777777777777777777777777777777777777666666666666d000000000766daaaaaad6
676d0007700000000000076d6666666666666666666666666666666666666666666666666666666666666666666666666666666666d00000000076daa1111aa7
676d0077000000000000076d66677766666666666666666666666666dddddddddd666666776776666666666666666666666666666d000000000076daa1aa1aa7
76d000700000000000000076d67fff46666666666666666666666d6d555555555576d66788daad666666666666666666666dddddd0000000000766d995995997
76d000000000000000000076d67fff466666666666666666666666dd5555555555766d6788daad66666666666666666666d0000000000007777666d995555997
76d007000000000000000076d67fff4666666666666666666666dddd55555555557ddd66dd6dd66666666666666666666d000000000007766666666d99999976
76d000000000000000000076d66444676666666666666666666666dd5555555555766d67ccdbbd6666666666666666666d000000000776667777777dd9999776
76d000000000000000000076d666667f466666666666666666666d6d555555555576d667ccdbbd6666666666666666666d000000007666776666666777777666
76d000000000000000000076d66666646666666666666666666666667777777777666666dd6dd66666666666666666666d00000007667766ddddddd667766666
76d000000000000000000076d66666666666666666666666666666666666666666666666666666666666666666666666d0000000766766dd6666666dd66d6666
676d0000000000000000076d66dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd0000000766766d66ddddddd66d66d666
676d0000000000000000076d6d0000000000000000000000000000000000000000000000000000000000000000000000000000076766d6ddddddddddd6d66d66
6676d00000000000000076d66d000000000000000000000000000000000000000000000000000000000000000000000000000076676d6ddddddddddddd676d66
66766d0000000000000766d6d000000000000000000000000000000000000000000000000000000000000000000000000000007676d6ddddddddddddddd676d6
d66766700000000000766d66d000000000000000000000000000000000000000000000000000000000000000000000000000076676d6ddddddddddddddd676d6
6d667667700000007766d66d000000000000000000000000000000000000000000000000000000000000000000000000000076676d6ddddddddddddddddd676d
d6d66dd66777777766dd66d0000000000000000000000000000000000000000000000000000000000000000000000000000766676d6ddddddddddddddddd676d
6d6d666dd6666666dd666d00000000000000000000000000000000000000000000000000000000000000000000000000077666676d6ddddddddddddddddd676d
d6d666666ddddddd666dd000000000000000000000000000000000000006d66666666d00000007777000000000777777766d66676d6ddddddddddddddddd676d
6d666666666666666dd0000000000000000000000000000000000000000d666dddd66d000007766667700000776666666666d6676d6ddddddddddddddddd676d
ddddddddddddddddd000000000000000000000000000000000000000000666d6666d66d000766dddd667700766dddd6666dddd676d6ddddddddddddddddd676d
0000000000000000000000000000000000000000000000000000000000066d6dddd676d00766d6666d6660766d6666d6dd66d6676d6ddddddddddddddddd676d
000000000000000000000000000000000000000000000000000000000006d6dddddd676d076d6dddd6766076d6dddd67666d666676d6ddddddddddddddd676d6
000000000000000000000000000000000000000000000000000000000006d6dddddd676d76d6dddddd67676d6dddddd67666ddd676d6ddddddddddddddd676d6
000000000000000000000000000000000000000000000000000000000006d6dddddd676d76d6dddddd67676d6dddddd6766d666d676d6ddddddddddddd676d66
000000000000000000000000000000000000000000000000000000000006d6dddddd676d76d6dddddd67676d6dddddd676d666667766d6ddddddddddd6766d66
0000000000000000000000000000000000000000000000000000000000066d6dddd676d076d6dddddd67676d6dddddd676d6666676d66766ddddddd66766d66d
0000000000000000000000000000000000000000000000000000000000066676666766d0766d6dddd6766766d6dddd6766d66666766d667766666667766d66d6
00000000000000000000000000000000000000000000000000000000000d666777766d00766676666766676667666676666d66676666dd66777777766dd66d6d
000000000000000000000000000000000000000000000000000000000006d666666dd0007d6667777666d7d6667777666d667776666666dd6666666dd666d6d6
00000000000000000000000000000000000000000000000000000000000dddddddd0000076d66666666d676d66666666d6d6666666666666ddddddd6666d6d6d
__label__
d6d6d6666777777766666d6d6666666666666666666666666666666666666666666666666666666666666666666666666666666666d000000000000000000000
6d6d666776666666776666d6d66666666666666666666666666666666666666666666666666666666666666666666666hhhhhhhh66d000h000h0000000000000
d6d667766ddddddd6677666d666636666ddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd66h777h77h66d000000000000000000000
6d66766ddhhhhhhhdd66766666633366dbbbbbbbhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh76h7h7hh7h66d0h0h0h000h000h0000000
d66766dhhhhhhhhhhhd6676666363636dbbbbbbbhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh76h7h7hh7h66d000000000000000000000
66766dhhhhhhhhhhhhhd66d666663666dbbbbbbbhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh76h7h7hh7hh6d0h0h000h000h000000000
6676dhhh77hhhhhhhhhh76d6666636666777777777777777777777777777777777777777777777777777777777777766h777h777h6d000000000000000000000
676dhhh77hhhhhhhhhhhh76d666666666666666666666666666666666666666666666666666666666666666666666666hhhhhhhhh6d0h0h0h0h0h000h000h000
676dhh77hhhhhhhhhhhhh76d6667776666hhhhhhhhhhhhhhhhh66666dddddddddd6666667767766hhhhhhhhhhhhhhhhh666666666d0000000000000000000000
76dhhh7hhhhhhhhhhhhhhh76d67fff4666h777h777h77hh777h66d6dffhhhhhhhh76d66788daad6h777h777h777h777h666dddddd0h0h0h0h0h000h000h00000
76dhhhhhhhhhhhhhhhhhhh76d67fff4666h7h7h7h7hh7hh7h7h666ddffhhhhhhhh766d6788daad6h7h7h7h7h7h7h7h7h66dh0h000h000h000000000000000000
76dhh7hhhhhhhhhhhhhhhh76d67fff4666h7h7h7h7hh7hh7h7h6ddddffhhhhhhhh7ddd66dd6dd66h7h7h7h7h7h7h7h7h6dh0h0h0h0h0h0h0h0h0h0h0h000h000
76dhhhhhhhhhhhhhhhhhhh76d664446766h7h7h7h7hh7hh7h7h666ddffhhhhhhhh766d67ccd6666h7h7h7h7h7h7h7h7h6d0h000h000h00000000000000000000
76dhhhhhhhhhhhhhhhhhhh76d666667f46h777h777h777h777h66d6dffhhhhhhhh76d667ccd6666h777h777h777h777h6dh0h0h0h0h0h0h0h0h0h0h000h000h0
76dhhhhhhhhhhhhhhhhhhh76d666666466hhhhhhhhhhhhhhhhh666667777777777666666dd66666hhhhhhhhhhhhhhhhh6d0h0h0h0h0h0h000h00000000000000
76dhhhhhhhhhhhhhhhhhhh76d66666666666666666666666666666666666666666666666666666666666666666666666dhh0h0h0h0h0h0h0h0h0h0h0h0h0h000
676dhhhhhhhhhhhhhhhhh76d66dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd0h0h0h0h0h0h000h0000000000000000
676d1313131313131313176d6dh0h0hhh0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h000h0
6676d33333333333333376d66d0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0hhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h000h0000000000
66766d3131313131313766d6dhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0
d66766731313131313766d66dh0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h000h000000000000
6d667667713131317766d66dh0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h0
d6d66dd66777777766dd66dh0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0hhhhhhhhhhhhhhhhhhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h0h000h000h000000
6d6d666dd6666666dd666dh0hhh0hhhhhhhhhhhhhhhhhhhhh777hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h0
d6d666666ddddddd666ddh0h0h0h0h0h0h0h0h0h0hhh0hhh7fff4hhh0hhh0hhh0hhh0hhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h0h0h000h000h00000000
6d666666666666666dd0h0hhh0hhh0hhhhhhhhhhhhhhhhhh7ff44hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h0h0
d666dddd66dddddddh0h0h0h0h0h0h0h0h0hhh0hhh0hhhhh7f444hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h000h000h00
666d6666d66dh0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhh444hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0
66d6dddd676d0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h000h00000000
6d6dddddd676d0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0
6d6dddddd676dh0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h000h00
6d6dddddd676dhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hhh1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0
6d6dddddd676dh0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h000h0000
66d6dddd676dh0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0
66676666766d0h0h0h0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h000h00
d666777766d0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0
6d66666666dh0h0h0h0h0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h000h0000
d666dddd66d0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1h1h1h1h1h1h1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0
666d6666d66d0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h00
66d6dddd676dhhh0hhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0
6d6dddddd676dh0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhh0h0h0h0h0h0h0h0h0h0h000h
6d6dddddd676d0hhh0hhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh777hhh0h0h0h0h0h0
6d6dddddd676dh0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h7ffffh0h0h0h0h0h00
6d6dddddd676dhhhhhhhhhhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhh7ffff44hhh0h0h0h0h0
66d6dddd676d0h0h0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h07ffff440h0h0h0h000h
66676666766dh0hhhhhhhhhhhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhh7fff444h0h0h0h0h0h0
d666777766dh0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0hhhf4444h0h0h0h0h0h0h
6d66666666d0hhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhh444hhhhh0hhh0h0h0
d666dddd66dh0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hhh2hhh1hhh12hhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h000h
666d6666d66dh0hhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0
66d6dddd676d0h0h0h0hhh0hhhhhh1hhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
6d6dddddd676dhhhhhhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
6d6dddddd676dh0h0h0h0hhh1hhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h1h1h1h1h2h1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
6d6dddddd676d0hhhhhhhhhhhhhhhhhhhh11hh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
6d6dddddd676dh0h0h0hhh0hh1hhhhhhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h12hh1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
66d6dddd676dhhhhhhhhhhhhhhhhhhhh13hh1h1h1h1h1h1h1h1h1h1h111h111h111h111h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
66676666766d0h0h0h0h0hhh0hhhhhhhh11h1h1hhhhh3hh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1hh21hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
d666777766dhhhhhhh1hhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h111h111h111h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
6d66666666dh0h0hhh0hhhhhhhhhhhhhhhh1hhhhh1h3h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
d666dddd66dhhhhhhhhhhhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h111h111h11111111111h111h1h121h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
666d6666d66d0h0hch0hchhh0hhhhhhhhhhh3hh3hhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h121hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
66d6dddd676dhhhhchhchhhhhhhhhhhhhh1h311h1h1h1h1h1h1h1h111h111h1111111h111h1h1h121h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
6d6dddddd676dh1hdhhdhhhhhhhhhhhhhhhhhhhhh1hhh131h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
6d6dddddd676dhhhcccchhhcchdh1hhh1h1h1h1h3h1h1h1h1h1h111h111111111111111h111h1h181h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
6d6dddddd676ddccddddccdhhhhhhhhhhhhhhhhhhhh1hhh3h1h1h1h1h1h1h1h1h1h1h1h1h1h1h181hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
6d6dddddd676dcdd1111ddchhhhhhhhhhh1h3h1b1h1h1h1h1h1h1h111h11111111111h111h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
66d6dddd676dhcd771c11dchhhhhhhhhhhhhhhhhh1hhh1h1hbh1hbh1h1h1h1h1h1h1h1h1h1h1h2h1h1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
66676666766dcd17711c11dcdcch1hhh1h1h1h1h1h1h3h1hhbhhbh1b111111111111111h181h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
d666777766dhcd11111111dchhhhhhhhhhhhhhhhhhh1hbh1h3hh3hh1hhh1h1h1h1h1h1h1h8h1h181hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
6d66666666dhcdhchhhcchdchhhhhhhhhh1hhh1h1h1hhbhhhbbbbhhhbbh11h111h111h1h181h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
d666dddd66ddc1hcchhcch1cdchhhhhhhhhhhhhbh1hbhh3bb3333bb3hhh1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
666d6666d66dhc1hchhhh1chhhchhhhh1hhh1h1h13hb1hb33111133bh11h111h111h111h1h8h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
66d6dddd676dhc11hhhh11ch0hhhhhhhhhhhhhhhhhbhhhb3771b113bhhhhh1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
6d6dddddd676ddcc1111ccdhhchhhhhhhh1hhh1h1hhb3b317711b113b3bbhh1h1h1heh1heh1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0
6d6dddddd676dhhhcccchhhchhhhhhhhhhhhhhhhhhhhhb3111111113bhhhh1hhhhh1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
6d6dddddd676ddhhdhhdhhhchhhhhhhh1hhh1h1h1hhhhb3hbhhhbbh3bhhh11hehehh1h1h1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
6d6dddddd676dh0hchhchhhh0hhhhhhhhhhhhhhhhhbb3b1hbbhhbbh1b3bhhhh8888eh1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h
66d6dddd676dh0hchhhchhhhhh1hhhhhhh1hhh1h1hhhhhb1hbhhhh1bhhhbhe877288hh1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0
66676666766d0h0h1h0hhhahhhhahhhhhhhhhhhhhbhhhhb11hhhh11bh1hhhh877228ehh1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h
d666777766d0hhhh1hhhhhhahhhhahhhhhhh1h1h1h1hhh3bb1111bb3hh1hhe8hhhh8hh1h1h1h1h1h1h1h1h1h1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0
6d66666666dh0h0h0hhh0hh9hhhh9hhhahhhhhhhhhhhbbhhhbbbbhhhbhh1hh88hh88ehh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h000h
d666dddd66dhh0hhhhaahhhaaaaaahhhahhhhh1hhh1hhh1hh3hh3h1hbh1h1he8888hhh1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0
666d6666d66d0h0h0hhh9aa999999aa9hhhhhhhhhhhhhhhhhbhhbhhhh1hhh1hhehehh1hhh1hhh1hhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h00
66d6dddd676dhhhhhhhha9994444999ahhhh1hhh1h1h1h1hbh1hbh1h1h1h1h1hhhhh1h1h1h1h1h1h1h1h1h1h1hhh1hhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0
6d6dddddd676dh0h0hhha9444477449ahhaahhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhhhhhhh1h1h1h1h1hhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h000h
6d6dddddd676d0hhhh9a9947744a4499a9hhhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h111111h111h11hhhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0
6d6dddddd676dh0haaha9447744aa449ahhhhhhhhhhhhhhhhhhhhhhhh1hhh1hhh1hhh1hh1h1h1h1h1h1h1h1h1hhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0h0h0h00
6d6dddddd676dhhhhhha94aaa444a449ahhhhhhh1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1111111111111111h111hhhhhhhhhhhhhhhhhhhhhhhhh0hhh0h0h0h0h0
76d6dddd676d0h0h0hha947422224449ahhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1hhhhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h000h
76676666766dh0h9h4ha94aa222a2249ahaahhhhhhhhhh1hhh1hhh1h1h1h1h1h1h1h11111111h111h111h1h1h1h1hhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0h0h0
0766777766dh0h0hhh9a422aa2aaa224a9hhhhhhhhhhhhhhhhhhhhhh1h1h1h1hhhhh1h1h1h1h1h1h1h1h1h1h1h1h1hhhhh0hhh0h0h0h0h0h0h0h0h0h0h0h0h00
h0dd6666ddh0hhhhaahha42222aa224ahhhhhhhhhhhh1hhh1hhh1h11111111111h111111111111h111h111h1h1h1h1hhhhhhhhhhhhhhhhh0hhh0h0h0h0h0h0hh
000hdddd0h0h0h0hhh0ha4442222444ahhhh0hhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0hhh0h0h0h0h0h0h0h0h0h0h000hh0h0
h0h0h0h0h0h0h0hhh0hh9aa444444aa9hhhhhhhhhhhhhhhhhh1hh111h111h111h111h111h111h111h1h1h1h1h1h1h1h1hhhhhhhhhhhhh0hhh0h0h0h0777777hh
0h000h0h0h0h0h0h0hhahhhaaaaaahhhaahhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh0hhh0h0h0h0h0h0h0h0h7766666677
h0h0h0h0h0h0hhh0hhhahhh9hhhh9hhhhhhhhhhhhhhhhhhh1hh111h111h111h111h111h111h111h111h1h1h1h1h1h1h1hhhhhhhhhhhhhhh0hhh0h7666dddd666
000h000h000h0h0h0h0h0hhahh0hah0h0hhh0hhh0hhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h0h0h0h0h0h0h076ddaaaadd6
h0h0h0h0h040h0h0h0hh409hah9hhahhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhhhhhh0hhh0h0h0h0766daaaaaad6
0h000h000h0h0h0h0h0h9h0hhh0h0h0hhh0hhh0hhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h0h0h0h0h0h0h76daa1111aa7
h0h0h0h0h0h0h0h4hh40hhhhhhhhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h111h111h111h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhhhhhhhh0hhh0h0h076daa1aa1aa7
0000000h000h0h0h0h4h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h0h0h0h0h0h0766d99h99h997
h0h0h0h0h0h0h0h090h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh0hhh0h0h0h7777666d99hhhh997
00000h000h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h0h0h07766666666d99999976
h0h0h0h0h0h0h0h0h0h0hhh0hhhhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhhhh0hhh776667777777dd9999776
00000000000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h0h7666776666666777777666
00h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh0h0h7667766ddddddd667766666
000000000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h766766dd1111111dd66d6666
h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1hhh0hhh766766d11111111111d66d666
00000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h076766d1111111111111d66d66
00h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h076676d11177111111111176d66
000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0h1h1h1h1hhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h7676d11177119aa111ccc176d6
h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h1h1h0hhh0h76676d117711119aaccccc176d6
000000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h1h1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h76676d11179aa11c9aaccccc176d
00h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhhhhhhhhhhhhhhhhhh1h1h1h1h1h1h1h1h1h1h1h1h0h0h0h766676d111119aacc9aaacccc176d
0000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h1h1h1h1h1h1h1h1h1h1h1h0h0h077666676d1171119aacc9aaaccc176d
h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhhhhhhhhhhhhhhhhhhhhhhhhhh1h1h1h1h77771h1h1h1777777766d66676d111111c9aacc9aaacc176d
0000000000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h1h1h177666677h1h776666666666d6676d1111119aacc9aaaccc176d
000000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0hhh0hhh0hhh0h1766dddd6677766dddd6666dddd676d111119aacc9aaacccc176d
00000000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0766d1111d66666d1111d6dd66d6676d11119aaccc9aaccccc176d
0000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0hhh0hhh0hhh0hhh0hhh76d119a117666d119a117666d666676d1111cccc9aaccccc176d6
000000000000000000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h76d11a1191176d11a119117666ddd676d111cccc9aacccccc176d6
0000000000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h076d1919a1a176d1919a1a1766d999d676d11cccccccccccc176d66
0000000000000000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h76d1aha9h9176d1aha9h9176d919197766d1ccccccccccc1766d66
00000000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hhh0hhh0hhh0h076dhh9hhahh76dhh9hhahh76d9919976d66711ccccccc11766d66d
0000000000000000000000000000000h000h000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h766dhha9hh7666dhha9hh766d4h9h4766d667711111117766d66d6
00000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h076667hhhh7666667hhhh76666d44476666dd66777777766dd66d6d
00000000000000000000000000000h000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h7d6667777666d6667777666d667776666666dd6666666dd666d6d6
000000000000h000h000h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0hhh0hbh0hhh076d66666666d6d66666666d6d6666666666666ddddddd6666d6d6d

__sfx__
001180003ea340cb1518b7526b7636b67060211a0133605338033320722c06112050040303cb673ab3730b7628b261eb250cb443ea6336a032aa6230a233ca1406b4408b440ab4408b3404b1400b733ca5338a53
d00f80000eb0510b05101050c154061143c0532a0521e0003cb272eb161ab150630210323340143c0233001308b77280341e3552435224b152885520b262a3442e3740e942382633c243243611c83628b4628b56
060e8000167021d702207022070225702277021a7001b7022370200702247022570225702277022770222702227022270220702227022370223702197021a7022370200702000020000225702000022370200002
000e00000210500105091050010517005051051d00505105001050510503105031050510503105021050310502105001050910500105001050510500105051050010505105001050310505105001050210500105
000e00000710400204071041d20417104172041e10406504081040e104081041a10417104172041e104032040810403204081040320417104032041e104032040810403204081040420417104052041e10405204
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000100001a7501c7501d7501f7502275024750267502975028750247501d7501a7501e7501f75028750287501c750291002710023100201001c1001910015100121000f1000d1000b10009100081000710006100
0000000025050220501d0501905014050130501105010050100501105013050170501a0501e05020050250502c050230001600024000250002700017000170001700017000170001800000000000000000000000
4901000015020160201602014020110200e0200d0200d0200f02011020170201b0201e02021020240202402000000000000000000000000000000000000000000000000000000000000000000000000000000000
080000001634014340143401334013340123401234011340103300d3300c3300b33009300143001430009300093000d30011300113002b3002c3002c3002a300253001f3001b3001930015300133000030000300
a901000016015120150f0150d01509015090150701507015070150601506015060150501505015040150401503015030150000500005000050000500005000050000500005000050000500005000050000500005
a8030000000000501016230222400f650156401d64018640186401763011030196300803020630036200262004020016200162001020016200462001610016100060000600006000060000600006000060000600
000100001c05018050160501705019050200502c0503305033050300502d05026050240501f0501c0501a050180401a0401b030170300e0300802001020000200000000000000000000000000000000000000000
000100001b05018050180501a05022050260502f0503405034050320502f0502a05027050200501c05033040150402a0401803021020120100901014010010100101003000010000000000000000000000000000
000300003805036050350503405034050300502a550295402c5402f540325402d04027040240402a0402d040240301c0301403009020050101f0001200015000160000e500075000550003500025000250001500
012000200673006730067300673006730067300673006730027300273002730027300273002730027300473009730097300973009730097300973009730097300b7300b7300b7300b7300b7300b7300b73008730
d10e00001173511735117351173511735117151171511715117151171511735117351173511735117351171511715117151171511715117351173511735117351173511715117151171511715117151173511735
210e002008002080021406208002080020700208002080021706205002080020400219062270021b06222002080022200214062220022300223002190021a0021706200002000020000219062000021706200002
010e00000213500105091350010517005051351d00505135001050513503105031350513503105021350310502135001050913500105001050513500105051350010505135001050313505135001050213500105
a90e000003335073050f3350c305033351130503335113050f3350e305043351a3050f335173050f3350330504335033050f3350430504335033050433504305063350330504335043050f335053050f33505305
0006000024050270502a0502f05032050340502155024540295402d540315401e0402104024040280402b04016530195301b5301e5302053010030110300e5300c5300a530085300653005530045300452004510
00020000110200f02008020070200202000020040201203020030270301f0300f03015030220302a03022030110401d040270402d040340402904017040120401504019040200402c04032050340503603036020
00060000280602a0601d0601d0602105028050220501b04021040230401c0401b0401f04018040150401104013030120300b03009030070300703006030050300503005030040300203001020010200102000010
180e002008502085020352208502055020750208532085020a502055020b532045020c502275020d542225020e502225020e542225020e542235020f5421a5021155213552145521755219562005021756200502
080e002008500085001456608500085000750008500085001756605500085000450019566275001b56622500085002250014566225002350023500195001a5001756600500005000050019566005001756600500
00020000070200d02011020120200d0200d0201b0202503019030190301703013030100302e030230301a03016040160402e040270401f040180401a040230402304025040290402b0402c0502e0502e0302e020
00010000071400514003140061400b1400c1400d1400c1400a1400814006140051400414004140041400314003140021400010000100001000010000100001000010000100001000010000100001000010000100
00020000087300c7301073015730197301a7301a73017730117300b73006720027200472003720057200372003720037200070000700007000070000700007000070000700007000070000700007000070000700
180400001175021750167501b75011750037501075008750117501c750147500c750057500a750187500e75018750147500c750077400b740057400a740037400374009730037300873001730017200072000710
1802000003730077401074009740087401374002750027501c75003750137500b75018750237501f75024750277503175025750227501e750257500f7500c7500975019750077501075006740047401073004720
010500000352208502075320b5020f54211502155521450215552195521a55220552225522755225552255522555225552255522555225542255422554225532255121d5021a502225021b502215022150221502
000a00002b050220501b05015050100500e050290502105017050110500e050260501d05014050120500f0501b05015050100500c050080500504005040050400304002030020300203002020020200201002010
900300000c3100c3100b3100a31009310083100831008310000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
01 52531455
01 12531455
01 12531415
01 12191415
03 12131a15

