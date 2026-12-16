@testitem "model builders" begin
    using BiochemicalAlgorithms
    using GeometryBasics
    using MsgPack

    # Build a tiny diatomic system: C-O with a single bond.
    function _make_diatomic(T)
        sys = System{T}()
        mol = Molecule(sys)
        chain = Chain(mol; name = "A")
        frag = Fragment(chain, 1)
        a1 = Atom(frag, 1, Elements.C; name = "C", r = zero(Vector3{T}))
        a2 = Atom(frag, 2, Elements.O; name = "O", r = ones(Vector3{T}))
        # Atom-based constructor — the (sys, idx, idx, order) variant was
        # dropped from BCA after v0.7.3; this one exists in all versions.
        Bond(a1, a2, BondOrder.Single)
        sys
    end

    for T in (Float32, Float64)
        sys = _make_diatomic(T)

        @testset "ball_and_stick (T=$T)" begin
            r = BiochemicalVisualization.prepare_ball_and_stick_model(sys)
            @test length(r.primitives["spheres"])   == 2
            # one bond is split at the midpoint into two cylinders.
            @test length(r.primitives["cylinders"]) == 2
            @test length(r.colors["sphere_colors"]) == 2
            @test length(r.colors["cylinder_colors"]) == 2
            @test length(r.meta_data) == 2
            @test all(c -> startswith(c, "#"), r.colors["sphere_colors"])
        end

        @testset "stick (T=$T)" begin
            r = BiochemicalVisualization.prepare_stick_model(sys)
            # stick = ball-and-stick with sphere_radius == stick_radius
            @test length(r.primitives["spheres"]) == 2
            @test length(r.primitives["cylinders"]) == 2
        end

        @testset "van_der_waals (T=$T)" begin
            r = BiochemicalVisualization.prepare_van_der_waals_model(sys)
            @test length(r.primitives["spheres"]) == 2
            @test !haskey(r.primitives, "cylinders")
            # Bondi VdW radii: C = 1.70 Å, O = 1.52 Å — neither is the bogus 1.0 fallback.
            radii = [s.r for s in r.primitives["spheres"]]
            @test radii[1] ≈ T(1.70)
            @test radii[2] ≈ T(1.52)
        end

        @testset "van_der_waals atom radius (T=$T)" begin
            # A radius set on the atom takes precedence over the one of its element.
            atoms(sys).radius[1] = T(2.5)
            r = BiochemicalVisualization.prepare_van_der_waals_model(sys)
            radii = [s.r for s in r.primitives["spheres"]]
            @test radii ≈ T[2.5, 1.52]
            # Preparing the model must not modify the system.
            @test atoms(sys).radius == T[2.5, 0]
            atoms(sys).radius[1] = zero(T)
        end

        @testset "MsgPack round-trip (T=$T)" begin
            r = BiochemicalVisualization.prepare_ball_and_stick_model(sys)
            bytes = pack(r)
            @test bytes isa Vector{UInt8}
            @test length(bytes) > 0
        end
    end
end

@testitem "element_color" begin
    using BiochemicalAlgorithms
    # Hydrogen (atomic number 1) is white.
    @test BiochemicalVisualization.element_color(Elements.H) == "#ffffff"
    # Carbon (atomic number 6) is grey (144,144,144).
    @test BiochemicalVisualization.element_color(Elements.C) == "#909090"
    # Out-of-range index returns the UNKNOWN entry (white) and warns once.
    @test BiochemicalVisualization.element_color(999) == "#ffffff"
end

@testitem "empty system display_model returns nothing" begin
    using BiochemicalAlgorithms
    sys = System{Float32}()
    # No atoms, no bonds → prepare_ball_and_stick_model produces a Representation
    # whose primitives are empty; display_model must return early without throwing.
    @test BiochemicalVisualization.display_model(sys) === nothing
end

@testitem "observable containers" begin
    using BiochemicalAlgorithms
    using Bonito: Observable

    for T in (Float32, Float64)
        sys = load_pdb(ball_data_path("../test/data/AlaAla.pdb"), T)
        obs = Observable(sys)
        for type in ("BALL_AND_STICK", "STICK", "VAN_DER_WAALS", "SAS", "SES")
            @test BiochemicalVisualization.display_model(obs; type) !== nothing
        end

        r = BiochemicalVisualization.prepare_model(obs)
        @test length(r.primitives["spheres"]) == natoms(sys)

        # the current value of the observable is used
        obs[] = System{T}()
        @test isempty(BiochemicalVisualization.prepare_model(obs).primitives["spheres"])
        @test BiochemicalVisualization.display_model(obs) === nothing
    end
end

@testitem "observable containers in scenes" begin
    using BiochemicalAlgorithms
    using Bonito: Observable

    for T in (Float32, Float64)
        sys = load_pdb(ball_data_path("../test/data/AlaAla.pdb"), T)
        obs = Observable(sys)

        scene = BiochemicalVisualization.Scene()
        ball_and_stick!(scene, obs)
        van_der_waals!(scene, sys)
        @test length(scene.representations) == 2
        @test scene.representations[1].source === obs

        # changes made before the scene is shown are picked up
        x = scene.representations[1].repr.primitives["spheres"][1].center[1]
        atoms(sys).r .= [r .+ one(T) for r in atoms(sys).r]
        BiochemicalVisualization._build_scene_app(scene)
        @test scene.representations[1].repr.primitives["spheres"][1].center[1] ≈ x + one(T)
        @test scene.representations[2].repr.primitives["spheres"][1].center[1] ≈ x
    end
end

@testitem "empty containers in scenes" begin
    using BiochemicalAlgorithms
    using Bonito: Observable

    for T in (Float32, Float64)
        empty_sys = System{T}()
        sys = load_pdb(ball_data_path("../test/data/AlaAla.pdb"), T)

        for (f, f!) in ((ball_and_stick, ball_and_stick!), (stick, stick!),
                        (van_der_waals, van_der_waals!), (sas, sas!), (ses, ses!))
            @test f(empty_sys) === nothing
            @test f(Observable(empty_sys)) === nothing

            scene = Scene()
            @test f!(scene, empty_sys) === scene
            @test isempty(scene.representations)
            @test scene.active == 0
        end

        # empty containers do not affect the other representations
        scene = stick(sys)
        ball_and_stick!(scene, empty_sys)
        @test length(scene.representations) == 1
        @test scene.active == 1

        # observables are kept, as they may be filled later
        obs = Observable(empty_sys)
        ball_and_stick!(scene, obs)
        @test length(scene.representations) == 2
        obs[] = sys
        BiochemicalVisualization._build_scene_app(scene)
        @test length(scene.representations[2].repr.primitives["spheres"]) == natoms(sys)
    end
end

@testitem "deleting representations" begin
    using BiochemicalAlgorithms

    for T in (Float32, Float64)
        sys = load_pdb(ball_data_path("../test/data/AlaAla.pdb"), T)

        for active in 1:3, i in 1:3
            scene = Scene()
            ball_and_stick!(scene, sys)
            stick!(scene, sys)
            van_der_waals!(scene, sys)
            set_active!(scene, active)
            reps = copy(scene.representations)

            @test delete!(scene, i) === scene
            @test scene.representations == reps[setdiff(1:3, i)]
            # the active representation stays active, unless it has been deleted
            expected = active == i ? (i == 1 ? reps[2] : reps[i - 1]) : reps[active]
            @test scene.representations[scene.active] === expected
        end

        scene = stick(sys)
        delete!(scene, 1)
        @test scene.active == 0
        @test_throws ArgumentError delete!(scene, 1)
    end
end

@testitem "display methods" begin
    using Bonito.HTTPServer: BrowserDisplay, ElectronDisplay

    for D in (BrowserDisplay, ElectronDisplay)
        @test which(display, (D, Scene)).module === BiochemicalVisualization
    end
end
