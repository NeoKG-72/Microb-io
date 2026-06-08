--microb-io: gene and mutation functions
--by neo_kg

function make_gene()
 ngene = {
  name,
  
 }
end

function make_mutation(name,active,genes,lsx,lsy,ssx,ssy,c_table)
 nmutation = {
  name=name,
  active=active, --boolean, if false, is passive
  genes=genes, --genes required to equip
  lsx=lsx,lsy=lsy,ssx=ssx,ssy=ssy, --sprite coordinates, both big and small sprites
  c_table=c_table --color table
 }
 return nmutation
end