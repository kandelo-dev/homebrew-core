class RaylibGallery < Formula
  desc "Launcher for raylib's examples"
  homepage "https://www.raylib.com/examples.html"
  url "https://github.com/raysan5/raylib/archive/refs/tags/6.2.tar.gz"
  sha256 "df7a13129b1bec9e73a6962efff170beba310ee6eab8f94cd000b7316b4db5ee"
  # raylib-gallery.c is Kandelo's. The examples' models and images are CC0.
  license all_of: ["Zlib", "CC0-1.0", "GPL-2.0-or-later"]

  livecheck do
    formula "raylib"
  end

  depends_on "raylib"

  # The launcher is Kandelo's own program.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  deny_network_access!

  def install
    cflags = %w[-std=gnu99 -D_DEFAULT_SOURCE]
    ldflags = %W[-L#{formula_opt_lib("raylib")} -lraylib -lm]

    # Left out are examples that
    # - use models or images without a free license: models_loading has a
    #   CC-BY-NC model, and the license of models_skybox_rendering's image is
    #   not known;
    # - load only a fragment shader, because raylib's default vertex shader is
    #   in another version of the language when raylib uses OpenGL ES 3.0;
    # - play sound, because raylib has no driver for Kandelo's sound device.
    examples = {
      "core"     => {
        "2d_camera_platformer"   => [],
        "3d_camera_first_person" => [],
        "3d_picking"             => [],
      },
      "shapes"   => {
        "basic_shapes"     => [],
        "bouncing_ball"    => [],
        "logo_raylib_anim" => [],
      },
      "textures" => {
        "bunnymark"          => %w[raybunny.png],
        "particles_blending" => %w[spark_flame.png],
      },
      "text"     => {
        "rectangle_bounds" => [],
      },
      "models"   => {
        "animation_gpu_skinning" => %w[models/gltf/greenman.glb shaders/glsl100/skinning.vs
                                       shaders/glsl100/skinning.fs],
        "first_person_maze"      => %w[cubicmap.png cubicmap_atlas.png],
        "heightmap_rendering"    => %w[heightmap.png],
        "loading_gltf"           => %w[models/gltf/robot.glb],
        "mesh_generation"        => [],
        "waving_cubes"           => [],
      },
      "shaders"  => {
        "basic_lighting"      => %w[shaders/glsl100/lighting.vs shaders/glsl100/lighting.fs],
        "fog_rendering"       => %w[texel_checker.png shaders/glsl100/lighting.vs shaders/glsl100/fog.fs],
        "mesh_instancing"     => %w[shaders/glsl100/lighting_instancing.vs shaders/glsl100/lighting.fs],
        "rounded_rectangle"   => %w[shaders/glsl100/base.vs shaders/glsl100/rounded_rectangle.fs],
        "shadowmap_rendering" => %w[models/robot.glb shaders/glsl100/shadowmap.vs
                                    shaders/glsl100/shadowmap.fs],
        "vertex_displacement" => %w[shaders/glsl100/vertex_displacement.vs
                                    shaders/glsl100/vertex_displacement.fs],
      },
    }
    examples.each do |category, programs|
      cd "examples/#{category}" do
        programs.each_key do |name|
          program = "#{category}_#{name}"
          system ENV.cc, *cflags, "#{program}.c", "-o", program, *ldflags
          (libexec/"examples").install program
        end
        programs.values.flatten.uniq.each do |file|
          (pkgshare/"examples/#{category}/resources/#{file}").dirname.install "resources/#{file}"
        end
        next unless File.exist?("resources/LICENSE.md")

        (pkgshare/"examples/#{category}/resources").install "resources/LICENSE.md"
      end
    end

    resource("kandelo").stage do
      cd "packages/registry/raylib" do
        inreplace "raylib-gallery.c" do |s|
          s.gsub! "/usr/libexec/raylib/examples", opt_libexec/"examples"
          s.gsub! "/usr/share/raylib/examples", opt_pkgshare/"examples"
        end
        system ENV.cc, *cflags, "raylib-gallery.c", "-o", "raylib-gallery", *ldflags
        bin.install "raylib-gallery"
      end
    end
  end

  test do
    assert_match "raylib #{version}", shell_output("#{bin}/raylib-gallery --version")

    examples = shell_output("#{bin}/raylib-gallery --list").lines(chomp: true)
    assert_includes examples, "core_3d_picking"
    assert_equal examples, libexec.glob("examples/*").map { |f| f.basename.to_s }.sort

    output = shell_output("#{bin}/raylib-gallery no_such_example 2>&1", 2)
    assert_match "no example named no_such_example", output
  end
end
