{ pkgs, ... }:

let
  # The Android SDK requires license acceptance — needs its own pkgs instance.
  androidPkgs = import pkgs.path {
    inherit (pkgs) system;
    config = {
      allowUnfree              = true;
      android_sdk.accept_license = true;
    };
  };

  buildToolsVersion = "35.0.0";

  androidComposition = androidPkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ buildToolsVersion "30.0.3" ];
    platformVersions   = [ "36" "35" "34" "33" ];
    abiVersions        = [ "armeabi-v7a" "arm64-v8a" ];
    includeNDK         = true;
    ndkVersions        = [ "28.2.13676358" ];
    cmakeVersions      = [ "3.22.1" ];
  };

  androidSdk = androidComposition.androidsdk;

  # Shiron builds a Capacitor APK, which contains no native code: no NDK, no
  # cmake, one platform and one build-tools. Separate from the composition above
  # so the Flutter projects' needs and this one's can move independently;
  # androidenv composes from per-component derivations, so the pieces both
  # compositions use are fetched once and shared.
  shironAndroidSdk = (androidPkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ buildToolsVersion ];
    platformVersions   = [ "35" ];
    includeNDK         = false;
    cmakeVersions      = [ ];   # androidenv pulls one in unless told otherwise
  }).androidsdk;

  # Mosaic is a plain Kotlin/Compose app with no native code, so no NDK and no
  # cmake, and one platform and one build-tools version. compileSdk 36 means
  # platform 36, and AGP expects the matching 36.0.0 build-tools -- which is why
  # this is a separate composition from the 35.0.0 the Flutter projects pin.
  # androidenv composes from per-component derivations, so anything two
  # compositions share is still fetched once.
  #
  # This must agree with Sdk.BUILD_TOOLS in mosaic's build-logic: the project
  # hardcodes the version it asks AGP for, so the shell has to be the one that
  # provides it. Only the aapt2 path below is derived from it here.
  mosaicBuildTools = "36.0.0";
  mosaicAndroidSdk = (androidPkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ mosaicBuildTools ];
    platformVersions   = [ "36" ];
    includeNDK         = false;
    cmakeVersions      = [ ];

    # An emulator, and one system image to run on it. Mosaic's design system is
    # built out of RenderEffect -- a chained blur and alpha threshold that fuses
    # separate shapes into one liquid form -- and that is GPU work. A JVM
    # screenshot test renders the layout but skips the effect entirely, so it
    # reports the one thing most likely to be wrong as correct. The emulator is
    # the only way to see what the phone will show without asking for the phone.
    #
    # "default" rather than "google_apis": the app declares no internet
    # permission and talks to no Google service, so Play services would be a
    # gigabyte of image for nothing. x86_64 because this host has KVM.
    includeEmulator     = true;
    includeSystemImages = true;
    systemImageTypes    = [ "default" ];
    abiVersions         = [ "x86_64" ];
  }).androidsdk;

  # Book Smarts is the second plain Kotlin/Compose app here -- an offline
  # audiobook player -- so again no NDK and no cmake, and one platform and one
  # build-tools version. It gets its own composition even though it wants the
  # same 36 as mosaic: androidenv composes from per-component derivations, so the
  # platform and build-tools are fetched once and shared either way, and keeping
  # the compositions apart is what lets one project's SDK move without moving
  # the other's.
  #
  # What it deliberately does not inherit from mosaic's is the emulator and
  # system image. The hard parts of this app are audio processing and bluetooth
  # media buttons, neither of which an emulator can judge, so it is tested on
  # the phone and that image would be a gigabyte for nothing.
  #
  # This must agree with the buildToolsVersion in book-smarts's Gradle build:
  # the project names the version it asks AGP for, and this shell is what has to
  # provide it.
  bookSmartsBuildTools = "36.0.0";
  bookSmartsAndroidSdk = (androidPkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ bookSmartsBuildTools ];
    platformVersions   = [ "36" ];
    includeNDK         = false;
    cmakeVersions      = [ ];
  }).androidsdk;

  # Formwork is the third Kotlin/Compose app here and the first that is Kotlin
  # *Multiplatform* (its docs/decisions/0001-stack.md). No native code, so no
  # NDK and no cmake. It gets its own composition for the reason book-smarts
  # does -- androidenv composes from per-component derivations, so the shared
  # pieces are fetched once either way, and keeping the compositions apart is
  # what lets one project's SDK move without moving the other's.
  #
  # That last clause is now load-bearing: this is the one project here on
  # platform 37, and the other two stay on 36. Compose Multiplatform is pinned
  # to the androidx Compose of the same version, and androidx Compose 1.12 and
  # 1.13 declare minCompileSdk=37 in their AAR metadata -- 1.13 with
  # minCompileMinorSdk=1. AGP reads that and *refuses* the build, so compiling
  # against 36 would have frozen formwork on Compose Multiplatform 1.11.1, the
  # last release of a closed line. It would also have meant pairing 1.11.1
  # (1 Jun 2026) with Kotlin 2.4.21 (8 Oct 2026), which JetBrains never tested;
  # CMP 1.13.0 requires Kotlin >= 2.4.20, so the newer pin is the supported one.
  #
  # Note the shape of the platform version. Android grew minor API levels, so
  # androidenv's attribute is `platforms/android-37.1`, not `android-37` -- the
  # string here is a directory name in nixpkgs' repo.json, not a number.
  # compileSdk is only a compile-time ceiling: formwork's minSdk stays 26 and
  # its targetSdk stays 36, so nothing about which phones it runs on, or which
  # runtime behaviour it opts into, follows from this.
  #
  # No emulator and no system image, unlike mosaic. That composition carries one
  # because mosaic's design system is a chained RenderEffect, which is GPU work
  # a JVM renderer silently skips. Formwork's design system is flat ink and type
  # (docs/design/brand-book.md), so Robolectric renders it faithfully on the JVM
  # and an image would be a gigabyte for nothing. What the JVM cannot judge --
  # TTS voices and real drag gestures -- needs the phone, not an emulator.
  #
  # These two must agree with formwork's Gradle build: the project names the
  # buildToolsVersion and compileSdk it asks AGP for, and this shell has to
  # provide them. They are the values duplicated between Nix and Gradle, and
  # they drift silently -- formwork's docs/platform/build.md §1 says so too.
  formworkBuildTools = "37.0.0";
  formworkPlatform   = "37.1";
  formworkAndroidSdk = (androidPkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ formworkBuildTools ];
    platformVersions   = [ formworkPlatform ];
    includeNDK         = false;
    cmakeVersions      = [ ];
  }).androidsdk;

  # Formwork's content pipeline (its product-spec §5 and §10) is Python and runs
  # entirely offline: it ingests Wiktionary and UniMorph dumps, calls OpenRouter
  # to generate and judge sentences, and writes the content database the app
  # ships. None of it reaches a phone, which is why it is a separate toolchain
  # rather than more Kotlin.
  #
  # withPackages rather than a venv: the dependency set is fixed and declarable,
  # so there is no reason for the saddle-point pattern here. Embeddings for the
  # near-duplicate filter come from an API rather than a local model, and that
  # choice is what keeps torch -- two gigabytes of it -- out of this shell.
  formworkPython = pkgs.python3.withPackages (ps: with ps; [
    httpx        # OpenRouter calls, generation and judging
    pydantic     # pack and sentence schemas, validated at the pipeline boundary
    numpy        # embedding arithmetic for the near-duplicate filter
    lxml         # Wiktionary's XML dumps
    zstandard    # ...as they are actually distributed
    pytest       # the pipeline's own tests
  ]);

  # Signing secrets reach a shell as PATHS, never as values. A string in a
  # mkShell attribute is written into /nix/store, which is world-readable, so
  # interpolating a password here would undo the encryption it came from. These
  # are paths into tmpfs; the hooks below read the value at shell entry, where
  # it stays in the process env.
  #
  # ../../secrets is home/secrets here, not the repo-root secrets/. It is a
  # plain file rather than config.sops.secrets.<name>.path because this module
  # is imported twice -- as a home-manager module, and into flake-parts'
  # perSystem by flake.nix to build the devShells direnv actually loads. Only
  # the first of those has a config with sops in it, so reading it off config
  # builds fine and then fails on `cd`. See that file's header.
  sopsPath = (import ../../secrets/paths.nix).secretPath;

  # Flutter 3.41.x gradle plugin unconditionally calls .readText() on
  # bin/cache/engine.realm, but the Nix store is read-only so flutter precache
  # can't create it.  Patch the package to include the empty file that a stable
  # release would normally have.
  flutter = androidPkgs.symlinkJoin {
    name    = "flutter-with-engine-realm";
    paths   = [
      androidPkgs.flutter
      (androidPkgs.writeTextFile {
        name        = "engine.realm";
        text        = "";
        destination = "/bin/cache/engine.realm";
      })
    ];
    nativeBuildInputs = [ androidPkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/flutter" --set FLUTTER_ROOT "$out"
    '';
  };
in

{
  prolix = {
    enable          = true;
    baseDir         = "~/dev";
    systemFlakePath = "~/.dotfiles";

    projects = {
      game_logic = {
        url = "git@github.com:EyalLitvin/game_logic.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell {
          packages = with pkgs; [ rustc cargo rust-analyzer ];
        };
      };

      sokobantron = {
        url = "git@github.com:EyalLitvin/sokobantron.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell {
          packages = with pkgs; [ rustc cargo rust-analyzer ];
        };
      };

      Thesis = {
        url = "git@github.com:EyalLitvin/Thesis.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell {
          packages = with pkgs; [ typst tinymist nodejs gap ];

          # Typst bundles New Computer Modern and its Math companion, but not the
          # Mono family -- which the unequivocal-ams template asks for when it
          # styles links. Adding the font to `packages` would do nothing: a font
          # package ships no binaries, and fonts are found by path, not by PATH.
          # Both typst and tinymist read TYPST_FONT_PATHS, so this one variable
          # covers the CLI build and the editor's live preview alike.
          TYPST_FONT_PATHS = "${pkgs.newcomputermodern}/share/fonts";
        };
      };

      "personal-site" = {
        url = "git@github.com:EyalLitvin/personal-site.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell {
          packages = with pkgs; [ bun nodejs ];
        };
      };

      chronicles = {
        url = "git@github.com:EyalLitvin/chronicles.git";
        shell.autoAllow = true;
        shell.enable = true;
        # nodejs ships npm, so this is all a plain web project needs to start.
        shell.drv = pkgs.mkShell {
          packages = [ pkgs.nodejs ];
        };
      };

      "opti-do" = {
        url = "git@github.com:EyalLitvin/opti-do.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = androidPkgs.mkShell {
          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          buildInputs  = [ flutter androidSdk androidPkgs.jdk17 ];
          shellHook    = ''
            aapt2="${androidSdk}/libexec/android-sdk/build-tools/${buildToolsVersion}/aapt2"
            gradle_props="android/gradle.properties"
            if [ -f "$gradle_props" ]; then
              sed -i '/^android.aapt2FromMavenOverride=/d' "$gradle_props"
            fi
            echo "android.aapt2FromMavenOverride=$aapt2" >> "$gradle_props"
          '';
        };
      };

      "saddle-point" = {
        url = "git@github.com:EyalLitvin/saddle-point.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell {
          packages = [ pkgs.python3 pkgs.stdenv.cc.cc.lib ];
          shellHook = ''
            export LD_LIBRARY_PATH="${pkgs.stdenv.cc.cc.lib}/lib:$LD_LIBRARY_PATH"
            if [ ! -d .venv ]; then
              python3 -m venv .venv
            fi
            source .venv/bin/activate
          '';
        };
      };

      "prolix" = {
        url = "git@github.com:EyalLitvin/prolix.git";
        shell.autoAllow = true;
        shell.enable = false;
      };

      hoopoe = {
        url = "git@github.com:EyalLitvin/hoopoe.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = pkgs.mkShell rec {
          nativeBuildInputs = [ pkgs.pkg-config ];
          buildInputs = with pkgs; [
            rustc cargo rust-analyzer
            udev alsa-lib vulkan-loader
            libxkbcommon wayland
            xorg.libX11 xorg.libXcursor xorg.libXi xorg.libXrandr
            python312 uv stdenv.cc.cc.lib
          ];
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath buildInputs;
        };
      };

      taskman = {
        url = "git@github.com:EyalLitvin/taskman.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = androidPkgs.mkShell {
          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          buildInputs  = [ flutter androidSdk androidPkgs.jdk17 ];
          shellHook    = ''
            aapt2="${androidSdk}/libexec/android-sdk/build-tools/${buildToolsVersion}/aapt2"
            gradle_props="opti_do/android/gradle.properties"
            if [ -f "$gradle_props" ]; then
              sed -i '/^android.aapt2FromMavenOverride=/d' "$gradle_props"
            fi
            echo "android.aapt2FromMavenOverride=$aapt2" >> "$gradle_props"
          '';
        };
      };

      shiron = {
        url = "git@github.com:EyalLitvin/shiron.git";
        shell.autoAllow = true;
        shell.enable = true;
        # androidPkgs.mkShell, not pkgs.mkShell: the Android SDK is unfree and
        # needs the licence flag, so it only exists in that pkgs instance.
        shell.drv = androidPkgs.mkShell {
          packages = [
            # tools/build.py is pure stdlib; numpy + ffmpeg are only needed by
            # tools/process_samples.py, which regenerates assets/samples.
            (pkgs.python3.withPackages (ps: [ ps.numpy ]))
            pkgs.ffmpeg
            pkgs.nodejs
            # rsvg-convert, for tools/icons.py: bakes the launcher icon PNGs
            # out of assets/icon/shiron.svg.
            pkgs.librsvg
            # Ships lib/node_modules/{playwright,playwright-core}, so the browser
            # tests resolve require('playwright') with no npm install at all.
            pkgs.playwright-test
            # The Capacitor shell in mobile/ wraps dist/index.html into an APK.
            shironAndroidSdk
            # Capacitor 7's android library compiles with --source 21, so this is
            # 21 and not the 17 the Flutter projects above pin.
            androidPkgs.jdk21
          ];
          # Playwright normally downloads its own Chromium, which cannot run on
          # NixOS. Point it at the Nix-built browsers instead; the npm package
          # and the browser revision must come from the same version, which is
          # why both of these are taken from the same nixpkgs.
          NODE_PATH                              = "${pkgs.playwright-test}/lib/node_modules";
          PLAYWRIGHT_BROWSERS_PATH               = "${pkgs.playwright-driver.browsers}";
          PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD       = "1";
          PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";

          ANDROID_HOME = "${shironAndroidSdk}/libexec/android-sdk";
          # The Android Gradle plugin pulls a prebuilt aapt2 from Maven, and that
          # binary is dynamically linked against paths NixOS does not have. Point
          # Gradle at the Nix-built one instead. The path is only exported;
          # tools/release.py passes it as -P, so unlike the Flutter projects
          # above nothing rewrites a tracked gradle.properties on shell entry.
          AAPT2 = "${shironAndroidSdk}/libexec/android-sdk/build-tools/${buildToolsVersion}/aapt2";
          # The Android Gradle plugin defaults to whatever build-tools version it
          # shipped against and tries to auto-install it, which fails against a
          # read-only store. tools/release.py forwards this so Gradle asks for the
          # one version this shell actually provides.
          ANDROID_BUILD_TOOLS = buildToolsVersion;

          # Release signing. mobile/android/app/build.gradle reads these four,
          # so no keystore.properties is written into the worktree any more.
          KEYSTORE_FILE = sopsPath "shiron_release_keystore";
          # Not a secret: the alias is readable in any signed APK's signature
          # block, so it is a plain string rather than a sixth encrypted file.
          KEY_ALIAS = "shiron";
          shellHook = ''
            export KEYSTORE_PASSWORD="$(cat ${sopsPath "shiron_keystore_password"})"
            # One password for both store and key, as the keystore was made.
            export KEY_PASSWORD="$KEYSTORE_PASSWORD"
            # tools/scan_bench.py prefers $OPENROUTER_KEY over its .secrets file.
            export OPENROUTER_KEY="$(cat ${sopsPath "shiron_openrouter_key"})"
          '';
        };
      };

      mosaic = {
        url = "git@github.com:EyalLitvin/mosaic.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = androidPkgs.mkShell {
          # JDK 21: what the project's Java toolchain declares, and what current
          # AGP and Kotlin build on. The Flutter projects above are still on 17.
          packages = [ mosaicAndroidSdk androidPkgs.jdk21 ];

          ANDROID_HOME = "${mosaicAndroidSdk}/libexec/android-sdk";
          # AGP pulls a prebuilt aapt2 from Maven which is dynamically linked
          # against paths NixOS does not have. The repo's ./gw forwards this as
          # -Pandroid.aapt2FromMavenOverride, so -- unlike the Flutter projects
          # above -- nothing rewrites a tracked gradle.properties on shell entry.
          AAPT2 = "${mosaicAndroidSdk}/libexec/android-sdk/build-tools/${mosaicBuildTools}/aapt2";

          # The emulator writes its AVDs here. That directory is user state --
          # created on demand with avdmanager, the same way a checkout is created
          # by cloning -- rather than config, which is why there is nothing here
          # declaring one. Deleting it costs a recreate and nothing else.
          ANDROID_AVD_HOME = "/home/eyal/.android/avd";

          # Release signing. app/build.gradle.kts already read these four from
          # the environment for CI's sake, so this shell needs no repo change:
          # it just becomes a third caller of a contract that was already there.
          KEYSTORE_FILE = sopsPath "mosaic_release_keystore";
          KEY_ALIAS = "mosaic";
          shellHook = ''
            export KEYSTORE_PASSWORD="$(cat ${sopsPath "mosaic_keystore_password"})"
            export KEY_PASSWORD="$KEYSTORE_PASSWORD"
          '';
        };
      };

      # A stock Flutter app -- Dart UI, sqflite for storage, no native code of
      # its own -- so it reuses the shared Flutter toolchain above rather than
      # composing its own SDK. That composition already carries platform 36 and
      # NDK 28.2.13676358, which is exactly what Flutter 3.47's gradle plugin
      # defaults to, and jdk17 is what app/build.gradle.kts declares as its
      # source and target compatibility.
      "avicash-flow" = {
        url = "git@github.com:EyalLitvin/avicash-flow.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = androidPkgs.mkShell {
          packages = [ flutter androidSdk androidPkgs.jdk17 ];

          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          # The same aapt2 problem every Android project here has: AGP pulls a
          # prebuilt aapt2 from Maven, dynamically linked against paths NixOS
          # does not have. Unlike opti-do and taskman above, this passes the
          # override as a Gradle *system* property rather than appending a line
          # to android/gradle.properties -- that file is tracked in this repo,
          # so the shellHook pattern would dirty the worktree on every cd.
          # Gradle turns -Dorg.gradle.project.<name> into project property
          # <name>, the same thing -P does, and GRADLE_OPTS reaches the wrapper
          # that `flutter build` launches.
          GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/libexec/android-sdk/build-tools/${buildToolsVersion}/aapt2";
        };
      };

      # An offline audiobook player: Kotlin, Compose, Media3, Room. One Gradle
      # module and no flavors, so this is the whole toolchain.
      "book-smarts" = {
        url = "git@github.com:EyalLitvin/book-smarts.git";
        shell.autoAllow = true;
        shell.enable = true;
        shell.drv = androidPkgs.mkShell {
          # JDK 21, as mosaic -- what the project's Java toolchain declares and
          # what current AGP and Kotlin build on.
          packages = [ bookSmartsAndroidSdk androidPkgs.jdk21 ];

          ANDROID_HOME = "${bookSmartsAndroidSdk}/libexec/android-sdk";
          # The same aapt2 problem every Android project here has. The repo's
          # ./gw forwards this as -Pandroid.aapt2FromMavenOverride, so -- as in
          # mosaic -- nothing rewrites a tracked gradle.properties on cd.
          AAPT2 = "${bookSmartsAndroidSdk}/libexec/android-sdk/build-tools/${bookSmartsBuildTools}/aapt2";

          # Release signing. app/build.gradle.kts reads these four from the
          # environment, so outside this shell a release build simply comes out
          # unsigned rather than failing. There is no CI, so the only signed
          # APK anyone ever makes is made here.
          KEYSTORE_FILE = sopsPath "book_smarts_release_keystore";
          # Not a secret: an alias is readable in any signed APK's signature
          # block, so it is a plain string rather than a third encrypted file.
          KEY_ALIAS = "book-smarts";
          shellHook = ''
            export KEYSTORE_PASSWORD="$(cat ${sopsPath "book_smarts_keystore_password"})"
            # One password for both store and key, as the keystore was made.
            export KEY_PASSWORD="$KEYSTORE_PASSWORD"
          '';
        };
      };

      # An app for learning languages, by building sentences in them. Kotlin
      # Multiplatform with Compose Multiplatform, Android first, plus an offline
      # Python content pipeline -- see its docs/decisions/0001-stack.md, which is
      # where the reasoning for all of this lives.
      #
      # One piece is deliberately absent until it exists, because a shellHook
      # that cats a missing secret fails on every `cd`: OPENROUTER_KEY, for the
      # pipeline's generation and judge calls. It needs a formwork_openrouter_key
      # secret under secrets/ and a name in home/secrets/default.nix first, and
      # nothing runs the pipeline before formwork's M5. It is in INBOX.md.
      formwork = {
        url = "git@github.com:EyalLitvin/formwork.git";
        shell.autoAllow = true;
        shell.enable = true;
        # androidPkgs.mkShell, not pkgs.mkShell: the Android SDK is unfree and
        # only exists in the pkgs instance that accepts its licence.
        shell.drv = androidPkgs.mkShell {
          # JDK 21, as mosaic and book-smarts: what the project's Java toolchain
          # declares and what current AGP and Kotlin build on.
          packages = [
            formworkAndroidSdk
            androidPkgs.jdk21
            formworkPython
            # The sqlite CLI, for reading the content and learner databases by
            # hand. The pipeline writes them through Python's own sqlite3 and the
            # app through SQLDelight; this is for looking.
            pkgs.sqlite
          ];

          ANDROID_HOME = "${formworkAndroidSdk}/libexec/android-sdk";
          # The same aapt2 problem every Android project here has: AGP pulls a
          # prebuilt aapt2 from Maven, dynamically linked against paths NixOS
          # does not have. The repo's ./gw forwards this as
          # -Pandroid.aapt2FromMavenOverride, so -- as in mosaic and book-smarts
          # -- nothing rewrites a tracked gradle.properties on cd.
          AAPT2 = "${formworkAndroidSdk}/libexec/android-sdk/build-tools/${formworkBuildTools}/aapt2";

          # Release signing, the same four variables mosaic and book-smarts use,
          # so formwork's Gradle build reads the environment and nothing writes a
          # keystore.properties into the worktree. Outside this shell they are
          # absent, the release APK comes out unsigned, and debug builds sign
          # themselves with Gradle's own debug keystore.
          #
          # As mosaic, formwork has CI that signs, so these two secrets are also
          # held as GitHub Actions secrets on the repository -- which makes them
          # the one keystore here with a copy somewhere other than sops and the
          # password manager.
          KEYSTORE_FILE = sopsPath "formwork_release_keystore";
          # Not a secret: an alias is readable in any signed APK's signature
          # block. As a GitHub secret it would also redact the string "formwork"
          # from every path and task name in the logs, which is why mosaic's is a
          # repository *variable*.
          KEY_ALIAS = "formwork";
          shellHook = ''
            export KEYSTORE_PASSWORD="$(cat ${sopsPath "formwork_keystore_password"})"
            # One password for both store and key, as the keystore was made.
            export KEY_PASSWORD="$KEYSTORE_PASSWORD"
          '';
        };
      };
    };
  };
}
