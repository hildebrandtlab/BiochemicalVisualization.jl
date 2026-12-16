# Solvent-Accessible Surface (SAS) — triangulated mesh from
# BiochemicalAlgorithms' triangulate_sas, wrapped in our Representation
# wire format.

"""
    prepare_sas_model(ac; probe_radius=1.5, density=1.0, coloring="element",
        solid_color="#cccccc") -> Representation

Create the model for [`sas`](@ref), i.e., the triangulated solvent-accessible surface of `ac`.
In contrast to [`sas`](@ref), `density` has to be a number and is used as given.

Atoms without a radius are assigned one in the process, which modifies `ac`.
"""
function prepare_sas_model(
        ac::AbstractAtomContainer{T};
        probe_radius=T(1.5),
        density=T(1.0),
        coloring::AbstractString="element",
        solid_color::AbstractString="#cccccc") where {T<:Real}
    _prepare_surface_model(ac;
        triangulate = (a; pr, d) -> triangulate_sas(a; probe_radius=pr, density=d),
        probe_radius, density, coloring, solid_color)
end
