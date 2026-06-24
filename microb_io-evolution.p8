pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--microb-io: evolution screen
--by neo_kg

ui_btn={
	name="",
	selected=false,
	btype=0
}

--[[
example of cycling between buttons

up and down: change row
left and right: change column
when changing row, use map range to get the closest button to the last selected button

for row in matrix
	for column in row
		
	end
end
]]

function _init()
	poke(0x5f2e,1) --needed to be able to use custom palettes
 cartdata("microb_io") --cartdata id to store saved data
end

function load_game()
end

function save_game()
end

function title_init()
end

function title_update()
end

function title_draw()
end

function evolution_init()
	btn_matrix={}

	genes={}
	mutations={}

	chromossome={ --conection between 4 gene slots, stores a mutation
		activated=false,
		gene_slots={},
		genes="",
		mutation={}
	}

	gene_slot={
		used=false,
		gene={},
		chromossome={}
	}
end

function evolution_update()
end

function evolution_draw()
end

function evaluate_chromosssome()
end

__gfx__
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00700700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00700700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
