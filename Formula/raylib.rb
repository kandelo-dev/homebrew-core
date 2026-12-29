class Raylib < Formula
  desc "Simple and easy-to-use library to learn videogames programming"
  homepage "https://www.raylib.com/"
  url "https://github.com/raysan5/raylib/archive/refs/tags/6.2.tar.gz"
  sha256 "df7a13129b1bec9e73a6962efff170beba310ee6eab8f94cd000b7316b4db5ee"
  license "Zlib"
  compatibility_version 1
  head "https://github.com/raysan5/raylib.git", branch: "master"

  depends_on "cmake" => :build

  on_linux do
    # Kandelo's display server is Wayland or none, and its GL driver offers
    # OpenGL ES only, so raylib uses SDL there instead of X11 and Mesa.
    depends_on "kandelo-gl"
    depends_on "sdl3"
  end

  # Don't freeze when a program opens its window a second time with SDL.
  patch do
    url "https://github.com/raysan5/raylib/commit/c757c7435ae8d72d2d7875921b66727fc38941cd.patch?full_index=1"
    sha256 "ea00fd5c2616c7e390991ab14aa2a6f2fdd1158bca3e03b6657e3ecbd93e8260"
    type :backport
  end

  deny_network_access!

  def install
    args = %w[
      -DMACOS_FATLIB=OFF
      -DBUILD_EXAMPLES=OFF
      -DBUILD_GAMES=OFF
    ]
    unless OS.mac?
      # raylib calls OpenGL ES directly but doesn't link it.
      args += ["-DPLATFORM=SDL", "-DOPENGL_VERSION=ES 3.0", "-DCMAKE_C_STANDARD_LIBRARIES=-lGLESv2"]
    end

    system "cmake", "-S", ".", "-B", "build", "-DBUILD_SHARED_LIBS=ON", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    system "cmake", "-S", ".", "-B", "build-static", "-DBUILD_SHARED_LIBS=OFF", *args, *std_cmake_args
    system "cmake", "--build", "build-static"
    lib.install "build-static/raylib/libraylib.a"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdlib.h>
      #include <raylib.h>
      int main(void)
      {
          int num = GetRandomValue(42, 1337);
          return 42 <= num && num <= 1337 ? EXIT_SUCCESS : EXIT_FAILURE;
      }
    C
    flags = if OS.mac?
      %w[
        -framework Cocoa
        -framework IOKit
        -framework OpenGL
      ]
    else
      %w[
        -lSDL3
        -lGLESv2
        -lm
      ]
    end
    system ENV.cc, "test.c", "-o", "test", "-L#{lib}", "-lraylib", *flags
    system "./test"
  end
end
