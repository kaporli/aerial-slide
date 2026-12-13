module AerialSlide

// Ground slide sound per physics material, from the game's audio metadata
// (physical_material_to_audio_metadata_matrix -> footsteps metadata -> slideEvent).
// Materials without a slide sound are not listed: the game plays none there either.
public func AerialSlideSurfaceSound(material: CName) -> CName {
  switch material {
    case n"asphalt.physmat": return n"lcm_fs_additional_tarmac_slide";
    case n"brick.physmat": return n"lcm_fs_additional_concrete_slide";
    case n"cardboard.physmat": return n"lcm_fs_additional_paper_slide";
    case n"carpet.physmat": return n"lcm_fs_additional_carpet_slide";
    case n"concrete.physmat": return n"lcm_fs_additional_concrete_slide";
    case n"default_material.physmat": return n"lcm_fs_additional_dirt_slide";
    case n"dirt.physmat": return n"lcm_fs_additional_gravel_light_slide";
    case n"fabrics.physmat": return n"lcm_fs_additional_carpet_slide";
    case n"forklift_car": return n"lcm_fs_additional_metal_hollow_slide";
    case n"forklift_car_hydraulics": return n"lcm_fs_additional_metal_hollow_slide";
    case n"furniture_leather.physmat": return n"lcm_fs_additional_carpet_slide";
    case n"furniture_upholstery.physmat": return n"lcm_fs_additional_carpet_slide";
    case n"glass.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"glass_bulletproof.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"glass_car.physmat ": return n"lcm_fs_additional_linoleum_slide";
    case n"glass_electronics.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"glass_opaque.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"glass_semitransparent.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"grass.physmat": return n"lcm_fs_additional_dirt_slide";
    case n"leather.physmat": return n"lcm_fs_additional_carpet_slide";
    case n"leaves.physmat ": return n"lcm_fs_additional_dirt_slide";
    case n"leaves_semitransparent.physmat ": return n"lcm_fs_additional_dirt_slide";
    case n"linoleum.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"metal.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_catwalk.physmat": return n"lcm_fs_additional_metal_grating_slide";
    case n"metal_heavypiercable.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_hollow.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_painted.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_pipe_steam.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_pipe_water.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_plate": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_ricochet.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_road.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_semitransparent.physmat": return n"lcm_fs_additional_metal_grating_slide";
    case n"metal_techpiercable.physmat": return n"lcm_fs_additional_metal_hollow_slide";
    case n"metal_transparent.physmat": return n"lcm_fs_additional_metal_grating_slide";
    case n"metal_weak_fence": return n"lcm_fs_additional_metal_hollow_slide";
    case n"paper": return n"lcm_fs_additional_paper_slide";
    case n"paper.physmat": return n"lcm_fs_additional_paper_slide";
    case n"plaster.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"plastic.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"plastic_road.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"plastic_tray": return n"lcm_fs_additional_linoleum_slide";
    case n"plexiglass.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"rubber.physmat": return n"lcm_fs_additional_linoleum_slide";
    case n"sand.physmat": return n"lcm_fs_additional_sand_slide";
    case n"stone.physmat": return n"lcm_fs_additional_dirt_slide";
    case n"tarmac.physmat": return n"lcm_fs_additional_tarmac_slide";
    case n"tiles.physmat": return n"lcm_fs_additional_tiles_slide";
    case n"trash_bag.physmat": return n"lcm_fs_additional_tarp_slide";
    case n"v_tek": return n"lcm_fs_additional_metal_hollow_slide";
    case n"water.physmat": return n"lcm_fs_global_water_slide";
    case n"wireFence": return n"lcm_fs_additional_metal_hollow_slide";
    case n"wood.physmat": return n"lcm_fs_additional_wood_hollow_slide";
    case n"wood_bamboo_poles.physmat": return n"lcm_fs_additional_wood_hollow_slide";
    case n"wood_crown.physmat": return n"lcm_fs_additional_wood_hollow_slide";
    case n"wood_hedge.physmat": return n"lcm_fs_additional_dirt_slide";
    case n"wood_tree.physmat": return n"lcm_fs_additional_wood_hollow_slide";
  }
  return n"";
}
