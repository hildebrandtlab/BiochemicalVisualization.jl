"""
    prepare_stick_model(ac; stick_radius=0.2) -> Representation

Create the model for [`stick`](@ref). This is a ball-and-stick model whose spheres have
the same radius (in Å) as the sticks.
"""
function prepare_stick_model(
        ac::AbstractAtomContainer{T};
        stick_radius=T(0.2)) where {T<:Real}

    prepare_ball_and_stick_model(ac; sphere_radius=stick_radius, stick_radius=stick_radius)
end
