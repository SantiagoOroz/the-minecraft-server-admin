# PowerShell script to update biome .tres files with images from Sprites\biomes folder

# Define mapping between .tres filenames and image filenames
$biomeMapping = @{
    "Badlands.tres" = "badlands.png"
    "BadlandsPlateau.tres" = "badlands_plateau.png"
    "BambooJungle.tres" = "bamboo_jungle.png"
    "BasaltDeltas.tres" = "basalt_deltas.png"
    "Beach.tres" = "beach.png"
    "BirchForest.tres" = "birch_forest.png"
    "CherryGrove.tres" = "cherry_grove.png"
    "ColdOcean.tres" = "cold_ocean.png"
    "CrimsonForest.tres" = "crimson_forest.png"
    "DarkForest.tres" = "dark_forest.png"
    "DeepDark.tres" = "deep_dark.png"
    "DeepWarmOcean.tres" = "deep_warm_ocean.png"
    "Desert.tres" = "desert.png"
    "DripstoneCaves.tres" = "dripstone_caves.png"
    "EndBarrens.tres" = "end_barrens.png"
    "EndHighlands.tres" = "end_highlands.png"
    "EndMidlands.tres" = "end_midlands.png"
    "ErodedBadlands.tres" = "eroded_badlands.png"
    "FlowerForest.tres" = "flower_forest.png"
    "Forest.tres" = "forest.png"
    "FrozenOcean.tres" = "frozen_ocean.png"
    "FrozenPeaks.tres" = "frozen_peaks.png"
    "FrozenRiver.tres" = "frozen_river.png"
    "Grove.tres" = "grove.png"
    "IceSpikes.tres" = "ice_spikes.png"
    "JaggedPeaks.tres" = "jagged_peaks.png"
    "Jungle.tres" = "jungle.png"
    "LukewarmOcean.tres" = "lukewarm_ocean.png"
    "LushCaves.tres" = "lush_caves.png"
    "MangroveSwamp.tres" = "mangrove_swamp.png"
    "Meadow.tres" = "meadow.png"
    "Mountains.tres" = "mountains.png"
    "MushroomFields.tres" = "mushroom_fields.png"
    "NetherWastes.tres" = "nether_wastes.png"
    "Ocean.tres" = "ocean.png"
    "OldGrowthBirchForest.tres" = "old_growth_birch_forest.png"
    "OldGrowthPineTaiga.tres" = "old_growth_pine_taiga.png"
    "OldGrowthSpruceTaiga.tres" = "old_growth_spruce_taiga.png"
    "OldGrowthTaiga.tres" = "old_growth_pine_taiga.png"
    "Plains.tres" = "plains.png"
    "River.tres" = "river.png"
    "Savanna.tres" = "savanna.png"
    "SavannaPlateau.tres" = "savanna_plateau.png"
    "ShatteredSavannaPlateau.tres" = "shattered_savanna_plateau.png"
    "SmallEndIslands.tres" = "small_end_islands.png"
    "SnowyBeach.tres" = "snowy_beach.png"
    "SnowyPlains.tres" = "snowy_plains.png"
    "SnowySlopes.tres" = "snowy_slopes.png"
    "SnowyTaiga.tres" = "snowy_taiga.png"
    "SoulSandValley.tres" = "soul_sand_valley.png"
    "SparseJungle.tres" = "sparse_jungle.png"
    "StonyPeaks.tres" = "stony_peaks.png"
    "StonyShore.tres" = "stony_shore.png"
    "SunflowerPlains.tres" = "sunflower_plains.png"
    "Swamp.tres" = "swamp.png"
    "Taiga.tres" = "taiga.png"
    "TheEndBiome.tres" = "the_end_biome.png"
    "TheVoid.tres" = "the_end_biome.png"
    "WarmOcean.tres" = "deep_warm_ocean.png"
    "WindsweptHills.tres" = "mountains.png"
    "WindsweptSavanna.tres" = "shattered_savanna_plateau.png"
    "WoodedBadlands.tres" = "badlands.png"
}

$biomesDir = "Data\Biomes"
$spritesDir = "Sprites/biomes"

# Get all .tres files in the Biomes directory
$tresFiles = Get-ChildItem -Path $biomesDir -Filter "*.tres"

Write-Host "Found $($tresFiles.Count) biome .tres files to update"

foreach ($file in $tresFiles) {
    $fileName = $file.Name
    
    # Check if we have a mapping for this file
    if ($biomeMapping.ContainsKey($fileName)) {
        $imageName = $biomeMapping[$fileName]
        $imagePath = "res://$spritesDir/$imageName"
        
        # Read the file content
        $content = Get-Content -Path $file.FullName -Raw
        
        # Check if the file has the old path pattern
        if ($content -match 'path="res://Sprites/ImgStructures/') {
            # Replace the old path with the new one
            $newPath = 'path="' + $imagePath + '"'
            $newContent = $content -replace 'path="res://Sprites/ImgStructures/[^"]*"', $newPath
            
            # Write the updated content back to the file
            Set-Content -Path $file.FullName -Value $newContent -NoNewline
            
            Write-Host "Updated $fileName -> $imageName"
        }
        elseif ($content -notmatch 'id="2_icon"') {
            # File does not have the biome_image ext_resource yet
            Write-Host "Warning: $fileName does not have biome_image ext_resource line"
        }
        else {
            Write-Host "Skipped $fileName (already has correct format or unexpected format)"
        }
    }
    else {
        Write-Host "Warning: No mapping found for $fileName"
    }
}

Write-Host ""
Write-Host "Biome image update complete!"
