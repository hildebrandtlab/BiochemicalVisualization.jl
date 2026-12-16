"""
    prepare_van_der_waals_model(ac) -> Representation

Create the model for [`van_der_waals`](@ref): one sphere per atom. Its radius is taken from
the `radius` field of the atom, or from the van der Waals radius of its element if that
field is zero.
"""
function prepare_van_der_waals_model(
        ac::AbstractAtomContainer{T}) where {T<:Real}

    radius_for = a -> iszero(a.radius) ? vdw_radius(T, a.element) : a.radius

    spheres = map(a -> _sphere(a.r, radius_for(a)), atoms(ac))
    sphere_colors         = [element_color(e)         for e in atoms(ac).element]
    sphere_colors_qutemol = [element_color_qutemol(e) for e in atoms(ac).element]
    meta_data = [_atom_metadata(at) for at in atoms(ac)]

    Representation{T}(
        primitives=Dict("spheres" => spheres),
        meta_data=meta_data,
        colors=Dict(
            "sphere_colors"         => sphere_colors,
            "sphere_colors_qutemol" => sphere_colors_qutemol,
        )
    )
end
