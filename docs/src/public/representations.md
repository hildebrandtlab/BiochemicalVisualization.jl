# Representation
```@meta
CurrentModule = BiochemicalVisualization
```

```@docs
BiochemicalVisualization
```

```@index
Pages = ["representations.md"]
```

## Available representations
```@docs
ball_and_stick
sas
ses
stick
van_der_waals
```

## Scenes
```@docs
Scene
ball_and_stick!
sas!
ses!
stick!
van_der_waals!
set_active!
set_visible!
Base.delete!(::Scene, ::Integer)
Base.empty!(::Scene)
```

## Surface coloring
```@docs
SURFACE_COLOR_METHODS
surface_vertex_colors
```

## Internals
```@docs
atom_colors
DENSITY_LEVELS
display_model
DisplayedRepresentation
dist_path
element_color
element_color_qutemol
ELEMENT_COLORS
ELEMENT_COLORS_QUTEMOL
prepare_ball_and_stick_model
prepare_model
prepare_sas_model
prepare_ses_model
prepare_stick_model
prepare_van_der_waals_model
Representation
TriangleMesh
VALID_MODEL_TYPES
VALID_RENDER_STYLES
VISUALIZE
```
