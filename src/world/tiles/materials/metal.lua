-- Metal (0.6.65): ningún tile lo usa todavía; es de lo que están hechos el Pincho suelto, el Casco o la Llave cuando se
-- rompen (`debris.material` del tipo de entidad: src/fx/DebrisArt.lua)
return { name = 'metal', label = 'Metal', breakSound = 'breakMetal', shatter = { crumbs = 0.5, dust = 0.3, glint = true },
         color = { 0.6, 0.63, 0.7 }, debris = { { 0.6, 0.63, 0.7 }, { 0.4, 0.43, 0.5 }, { 0.85, 0.88, 0.94 } } }
